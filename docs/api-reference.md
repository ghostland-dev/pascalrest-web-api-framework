# API reference

Base URL: `http://localhost:3000`. Responses are JSON encoded in UTF-8.

## Users

A user as returned by the API. The password salt and hash are never returned.

```json
{
  "id": 1,
  "last_name": "Lovelace",
  "first_name": "Ada",
  "email": "ada@example.com",
  "phone": "+33100000001",
  "role": "admin",
  "profile_url": "https://example.com/ada",
  "created_at": "2026-12-20T20:35:23"
}
```

### List users

`GET /api/v1/users`

```bash
curl http://localhost:3000/api/v1/users
```

```json
{ "data": [ { "id": 1, "last_name": "Lovelace", "...": "..." }, { "id": 2, "...": "..." } ] }
```

### Get a user

`GET /api/v1/users/:id`, returns `200` with the user, or `404`.

### Create a user

`POST /api/v1/users`

| Field         | Required | Default |
|---------------|----------|---------|
| `last_name`   | yes      |         |
| `first_name`  | yes      |         |
| `email`       | yes      | must be unique |
| `password`    | yes      | stored as a salted SHA-256 hash |
| `phone`       | no       | `""`    |
| `role`        | no       | `user`  |
| `profile_url` | no       | `""`    |

The body can be JSON or form-encoded:

=== "JSON"

    ```bash
    curl -X POST http://localhost:3000/api/v1/users \
      -H 'Content-Type: application/json' \
      -d '{"last_name":"Hopper","first_name":"Grace","email":"grace@example.com","password":"s3cret"}'
    ```

=== "Form"

    ```bash
    curl -X POST http://localhost:3000/api/v1/users \
      -d last_name=Hopper -d first_name=Grace -d email=grace@example.com -d password=s3cret
    ```

Returns `201 Created` with the new user and a `Location: /api/v1/users/3` header.

### Update a user

`PUT /api/v1/users/:id`

Send only the fields to change. Accepted fields: `last_name`, `first_name`, `email`, `phone`, `role`, `profile_url`.

```bash
curl -X PUT http://localhost:3000/api/v1/users/3 \
  -H 'Content-Type: application/json' -d '{"role":"admin"}'
```

Returns `200` with the updated user, or `404`.

### Delete a user

`DELETE /api/v1/users/:id` returns `204 No Content`, or `404`.

## Health

`GET /health` returns `{"status":"ok"}`. It does not touch the database.

## Errors

```json
{ "error": "field \"first_name\" is required" }
```

| Status | Meaning |
|--------|---------|
| `400` | The id is not a positive integer, or the body is not a valid JSON object. |
| `404` | No such user, or no such route. |
| `409` | The email is already used. |
| `422` | A required field is missing. |
| `500` | Unexpected failure, for example the database is down. Details go to the server log only. |
