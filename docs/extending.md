# Extending

PascalREST is meant to be copied and changed. This page adds a `products` resource as an example.

## 1. Create the table

```sql
CREATE TABLE products (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  name       VARCHAR(120) NOT NULL,
  price      DECIMAL(10,2) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
```

## 2. Write a handler

Handlers receive the request and response. Open a connection with `OpenDb`, always close it in a `finally` block, and answer with `SendJSON`. Raise `EHttpError` for expected failures: `Guarded` turns it into a JSON error.

```pascal
procedure DoListProducts(ARequest: TRequest; AResponse: TResponse);
var
  Db: TDb;
  Items: TJSONArray;
begin
  Db := OpenDb;
  try
    Db.Query.SQL.Text := 'SELECT id, name, price FROM products ORDER BY id';
    Db.Query.Open;
    Items := TJSONArray.Create;
    while not Db.Query.EOF do
    begin
      Items.Add(TJSONObject.Create([
        'id', Db.Query.FieldByName('id').AsInteger,
        'name', Db.Query.FieldByName('name').AsString,
        'price', Db.Query.FieldByName('price').AsFloat]));
      Db.Query.Next;
    end;
    SendJSON(AResponse, 200, TJSONObject.Create(['data', Items]));
  finally
    CloseDb(Db);
  end;
end;

procedure ListProductsRoute(ARequest: TRequest; AResponse: TResponse);
begin
  Guarded(@DoListProducts, ARequest, AResponse);
end;
```

## 3. Register the route

In the main block, before `Application.Run`:

```pascal
HTTPRouter.RegisterRoute('/api/v1/products', rmGet, @ListProductsRoute);
```

## Rules to keep

- **Always use parameters** (`:name` and `Params.ParamByName`) for values that come from the request. Never concatenate them into SQL.
- **Read path parameters** with `ARequest.RouteParams['id']`, and the body with `ReadBody`.
- **Never return secrets** such as password hashes. List columns explicitly instead of `SELECT *`.
