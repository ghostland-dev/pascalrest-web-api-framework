program PascalREST;

{ PascalREST: a minimal REST API starter for Free Pascal.

  It exposes CRUD endpoints for a "users" resource stored in MySQL 8,
  using only the Free Pascal standard library: fpWeb (fphttpapp, httproute),
  SQLdb (mysql80conn) and fpjson. }

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  SysUtils, Classes, DB, fphttpapp, HTTPDefs, httproute, SQLDB, mysql80conn,
  fpjson, jsonparser;

const
  API_PREFIX = '/api/v1';
  PUBLIC_COLUMNS = 'id, last_name, first_name, email, phone, role, profile_url, created_at';

type
  EHttpError = class(Exception)
  public
    Status: Integer;
    constructor Create(AStatus: Integer; const AMessage: string);
  end;

constructor EHttpError.Create(AStatus: Integer; const AMessage: string);
begin
  inherited Create(AMessage);
  Status := AStatus;
end;

{ ---------- Configuration ---------- }

function Env(const Name, Default: string): string;
begin
  Result := GetEnvironmentVariable(Name);
  if Result = '' then
    Result := Default;
end;

{ ---------- Database ---------- }

type
  TDb = record
    Conn: TMySQL80Connection;
    Tx: TSQLTransaction;
    Query: TSQLQuery;
  end;

function OpenDb: TDb;
begin
  Result.Conn := TMySQL80Connection.Create(nil);
  Result.Conn.HostName := Env('DB_HOST', '127.0.0.1');
  Result.Conn.Port := StrToIntDef(Env('DB_PORT', '3306'), 3306);
  Result.Conn.UserName := Env('DB_USER', 'pascalrest');
  Result.Conn.Password := Env('DB_PASSWORD', '');
  Result.Conn.DatabaseName := Env('DB_NAME', 'pascalrest');
  Result.Conn.CharSet := 'utf8mb4';
  Result.Tx := TSQLTransaction.Create(Result.Conn);
  Result.Conn.Transaction := Result.Tx;
  Result.Query := TSQLQuery.Create(nil);
  Result.Query.DataBase := Result.Conn;
  Result.Query.Transaction := Result.Tx;
  Result.Conn.Open;
end;

procedure CloseDb(var Db: TDb);
begin
  FreeAndNil(Db.Query);
  if Assigned(Db.Conn) then
    Db.Conn.Close;
  FreeAndNil(Db.Tx);
  FreeAndNil(Db.Conn);
end;

{ ---------- HTTP helpers ---------- }

procedure SendJSON(AResponse: TResponse; Status: Integer; Data: TJSONData);
begin
  try
    AResponse.Code := Status;
    AResponse.ContentType := 'application/json; charset=utf-8';
    AResponse.Content := Data.AsJSON;
    AResponse.ContentLength := Length(AResponse.Content);
    AResponse.SendContent;
  finally
    Data.Free;
  end;
end;

procedure SendError(AResponse: TResponse; Status: Integer; const Msg: string);
begin
  SendJSON(AResponse, Status, TJSONObject.Create(['error', Msg]));
end;

{ Reads the numeric :id route parameter. }
function RouteId(ARequest: TRequest): Integer;
begin
  Result := StrToIntDef(ARequest.RouteParams['id'], -1);
  if Result <= 0 then
    raise EHttpError.Create(400, 'id must be a positive integer');
end;

{ Parses the request body. JSON bodies and form-encoded bodies are both accepted. }
function ReadBody(ARequest: TRequest): TJSONObject;
var
  Parsed: TJSONData;
  I: Integer;
begin
  if Pos('application/json', LowerCase(ARequest.ContentType)) = 1 then
  begin
    try
      Parsed := GetJSON(ARequest.Content);
    except
      raise EHttpError.Create(400, 'request body is not valid JSON');
    end;
    if not (Parsed is TJSONObject) then
    begin
      Parsed.Free;
      raise EHttpError.Create(400, 'request body must be a JSON object');
    end;
    Exit(TJSONObject(Parsed));
  end;
  Result := TJSONObject.Create;
  for I := 0 to ARequest.ContentFields.Count - 1 do
    Result.Add(ARequest.ContentFields.Names[I], ARequest.ContentFields.ValueFromIndex[I]);
end;

function RequireField(Body: TJSONObject; const Name: string): string;
begin
  Result := Trim(Body.Get(Name, ''));
  if Result = '' then
    raise EHttpError.Create(422, Format('field "%s" is required', [Name]));
end;

function RowToJSON(Q: TSQLQuery): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('id', Q.FieldByName('id').AsInteger);
  Result.Add('last_name', Q.FieldByName('last_name').AsString);
  Result.Add('first_name', Q.FieldByName('first_name').AsString);
  Result.Add('email', Q.FieldByName('email').AsString);
  Result.Add('phone', Q.FieldByName('phone').AsString);
  Result.Add('role', Q.FieldByName('role').AsString);
  Result.Add('profile_url', Q.FieldByName('profile_url').AsString);
  Result.Add('created_at', FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Q.FieldByName('created_at').AsDateTime));
end;

{ Binds a body field, or NULL when it is absent so COALESCE keeps the old value. }
procedure SetOptional(P: TParam; Body: TJSONObject; const Name: string);
begin
  P.DataType := ftString;
  if Body.IndexOfName(Name) >= 0 then
    P.AsString := Body.Get(Name, '')
  else
    P.Clear;
end;

function NewSalt: string;
var
  G: TGUID;
begin
  CreateGUID(G);
  Result := LowerCase(StringReplace(Copy(GUIDToString(G), 2, 36), '-', '', [rfReplaceAll]));
end;

{ Wraps a handler so every failure becomes a JSON error response. }
type
  THandler = procedure(ARequest: TRequest; AResponse: TResponse);

procedure Guarded(Handler: THandler; ARequest: TRequest; AResponse: TResponse);
begin
  try
    Handler(ARequest, AResponse);
  except
    on E: EHttpError do
      SendError(AResponse, E.Status, E.Message);
    on E: Exception do
      if Pos('Duplicate entry', E.Message) > 0 then
        SendError(AResponse, 409, 'a user with this email already exists')
      else
      begin
        WriteLn(StdErr, Format('[error] %s %s: %s', [ARequest.Method, ARequest.PathInfo, E.Message]));
        SendError(AResponse, 500, 'internal server error');
      end;
  end;
end;

{ ---------- Handlers ---------- }

procedure DoHealth(ARequest: TRequest; AResponse: TResponse);
begin
  SendJSON(AResponse, 200, TJSONObject.Create(['status', 'ok']));
end;

procedure DoList(ARequest: TRequest; AResponse: TResponse);
var
  Db: TDb;
  Items: TJSONArray;
begin
  Db := OpenDb;
  try
    Db.Query.SQL.Text := 'SELECT ' + PUBLIC_COLUMNS + ' FROM users ORDER BY id';
    Db.Query.Open;
    Items := TJSONArray.Create;
    while not Db.Query.EOF do
    begin
      Items.Add(RowToJSON(Db.Query));
      Db.Query.Next;
    end;
    SendJSON(AResponse, 200, TJSONObject.Create(['data', Items]));
  finally
    CloseDb(Db);
  end;
end;

procedure DoShow(ARequest: TRequest; AResponse: TResponse);
var
  Db: TDb;
  Id: Integer;
begin
  Id := RouteId(ARequest);
  Db := OpenDb;
  try
    Db.Query.SQL.Text := 'SELECT ' + PUBLIC_COLUMNS + ' FROM users WHERE id = :id';
    Db.Query.Params.ParamByName('id').AsInteger := Id;
    Db.Query.Open;
    if Db.Query.EOF then
      raise EHttpError.Create(404, 'user not found');
    SendJSON(AResponse, 200, RowToJSON(Db.Query));
  finally
    CloseDb(Db);
  end;
end;

procedure DoCreate(ARequest: TRequest; AResponse: TResponse);
var
  Db: TDb;
  Body: TJSONObject;
  NewId: Integer;
begin
  Body := ReadBody(ARequest);
  try
    Db := OpenDb;
    try
      Db.Query.SQL.Text :=
        'INSERT INTO users (last_name, first_name, email, phone, password_salt, password_hash, role, profile_url) ' +
        'VALUES (:last_name, :first_name, :email, :phone, :salt, SHA2(CONCAT(:salt2, :password), 256), :role, :profile_url)';
      with Db.Query.Params do
      begin
        ParamByName('last_name').AsString := RequireField(Body, 'last_name');
        ParamByName('first_name').AsString := RequireField(Body, 'first_name');
        ParamByName('email').AsString := RequireField(Body, 'email');
        ParamByName('phone').AsString := Body.Get('phone', '');
        ParamByName('salt').AsString := NewSalt;
        ParamByName('salt2').AsString := ParamByName('salt').AsString;
        ParamByName('password').AsString := RequireField(Body, 'password');
        ParamByName('role').AsString := Body.Get('role', 'user');
        ParamByName('profile_url').AsString := Body.Get('profile_url', '');
      end;
      Db.Query.ExecSQL;
      Db.Query.SQL.Text := 'SELECT LAST_INSERT_ID() AS id';
      Db.Query.Open;
      NewId := Db.Query.FieldByName('id').AsInteger;
      Db.Query.Close;
      Db.Tx.Commit;

      Db.Query.SQL.Text := 'SELECT ' + PUBLIC_COLUMNS + ' FROM users WHERE id = :id';
      Db.Query.Params.ParamByName('id').AsInteger := NewId;
      Db.Query.Open;
      AResponse.SetCustomHeader('Location', Format('%s/users/%d', [API_PREFIX, NewId]));
      SendJSON(AResponse, 201, RowToJSON(Db.Query));
    finally
      CloseDb(Db);
    end;
  finally
    Body.Free;
  end;
end;

procedure DoUpdate(ARequest: TRequest; AResponse: TResponse);
var
  Db: TDb;
  Body: TJSONObject;
  Id: Integer;
begin
  Id := RouteId(ARequest);
  Body := ReadBody(ARequest);
  try
    Db := OpenDb;
    try
      { Only the fields present in the body are changed. }
      Db.Query.SQL.Text :=
        'UPDATE users SET ' +
        'last_name = COALESCE(:last_name, last_name), ' +
        'first_name = COALESCE(:first_name, first_name), ' +
        'email = COALESCE(:email, email), ' +
        'phone = COALESCE(:phone, phone), ' +
        'role = COALESCE(:role, role), ' +
        'profile_url = COALESCE(:profile_url, profile_url) ' +
        'WHERE id = :id';
      with Db.Query.Params do
      begin
        SetOptional(ParamByName('last_name'), Body, 'last_name');
        SetOptional(ParamByName('first_name'), Body, 'first_name');
        SetOptional(ParamByName('email'), Body, 'email');
        SetOptional(ParamByName('phone'), Body, 'phone');
        SetOptional(ParamByName('role'), Body, 'role');
        SetOptional(ParamByName('profile_url'), Body, 'profile_url');
        ParamByName('id').AsInteger := Id;
      end;
      Db.Query.ExecSQL;
      Db.Tx.Commit;

      Db.Query.SQL.Text := 'SELECT ' + PUBLIC_COLUMNS + ' FROM users WHERE id = :id';
      Db.Query.Params.ParamByName('id').AsInteger := Id;
      Db.Query.Open;
      if Db.Query.EOF then
        raise EHttpError.Create(404, 'user not found');
      SendJSON(AResponse, 200, RowToJSON(Db.Query));
    finally
      CloseDb(Db);
    end;
  finally
    Body.Free;
  end;
end;

procedure DoDelete(ARequest: TRequest; AResponse: TResponse);
var
  Db: TDb;
  Id: Integer;
begin
  Id := RouteId(ARequest);
  Db := OpenDb;
  try
    Db.Query.SQL.Text := 'DELETE FROM users WHERE id = :id';
    Db.Query.Params.ParamByName('id').AsInteger := Id;
    Db.Query.ExecSQL;
    if Db.Query.RowsAffected = 0 then
      raise EHttpError.Create(404, 'user not found');
    Db.Tx.Commit;
    AResponse.Code := 204;
    AResponse.Content := '';
    AResponse.SendContent;
  finally
    CloseDb(Db);
  end;
end;

procedure DoNotFound(ARequest: TRequest; AResponse: TResponse);
begin
  SendError(AResponse, 404, 'route not found');
end;

{ fpWeb expects plain procedures; each one runs its handler through Guarded. }
procedure HealthRoute(ARequest: TRequest; AResponse: TResponse); begin Guarded(@DoHealth, ARequest, AResponse); end;
procedure ListRoute(ARequest: TRequest; AResponse: TResponse);   begin Guarded(@DoList, ARequest, AResponse); end;
procedure ShowRoute(ARequest: TRequest; AResponse: TResponse);   begin Guarded(@DoShow, ARequest, AResponse); end;
procedure CreateRoute(ARequest: TRequest; AResponse: TResponse); begin Guarded(@DoCreate, ARequest, AResponse); end;
procedure UpdateRoute(ARequest: TRequest; AResponse: TResponse); begin Guarded(@DoUpdate, ARequest, AResponse); end;
procedure DeleteRoute(ARequest: TRequest; AResponse: TResponse); begin Guarded(@DoDelete, ARequest, AResponse); end;
procedure NotFoundRoute(ARequest: TRequest; AResponse: TResponse); begin Guarded(@DoNotFound, ARequest, AResponse); end;

{ ---------- Routes ---------- }

procedure RegisterResource(const Name: string);
var
  Base: string;
begin
  Base := API_PREFIX + '/' + Name;
  HTTPRouter.RegisterRoute(Base, rmGet, @ListRoute);
  HTTPRouter.RegisterRoute(Base, rmPost, @CreateRoute);
  HTTPRouter.RegisterRoute(Base + '/:id', rmGet, @ShowRoute);
  HTTPRouter.RegisterRoute(Base + '/:id', rmPut, @UpdateRoute);
  HTTPRouter.RegisterRoute(Base + '/:id', rmDelete, @DeleteRoute);

  WriteLn('  GET    ', Base);
  WriteLn('  POST   ', Base);
  WriteLn('  GET    ', Base, '/:id');
  WriteLn('  PUT    ', Base, '/:id');
  WriteLn('  DELETE ', Base, '/:id');
end;

var
  Port: Integer;
begin
  Port := StrToIntDef(Env('PORT', '3000'), 3000);
  WriteLn(Format('PascalREST listening on http://0.0.0.0:%d', [Port]));
  WriteLn('  GET    /health');
  HTTPRouter.RegisterRoute('/health', rmGet, @HealthRoute);
  RegisterResource('users');
  HTTPRouter.RegisterRoute('/*', rmAll, @NotFoundRoute, True);

  Application.Port := Port;
  Application.Threaded := True;
  Application.Initialize;
  Application.Run;
end.
