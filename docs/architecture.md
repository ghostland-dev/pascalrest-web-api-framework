# Architecture

## Request lifecycle

```mermaid
flowchart LR
    C[Client] -->|HTTP| S[fphttpapp server<br/>one thread per request]
    S --> R[httproute router]
    R --> G[Guarded wrapper]
    G --> H[Handler]
    H -->|parameterized SQL| D[(MySQL 8)]
    H -->|SendJSON| C
    G -->|EHttpError or Exception| E[JSON error response]
```

1. `fphttpapp` accepts the connection. With `Application.Threaded := True`, each request runs on its own thread.
2. `httproute` matches the method and path (for example `GET /api/v1/users/:id`) and calls the route procedure.
3. Each route procedure passes its handler to `Guarded`, which catches exceptions and turns them into JSON errors.
4. The handler opens its own database connection, runs parameterized queries and writes the response with `SendJSON`.
5. The connection is closed in a `finally` block, so a failure cannot leak it.

## Building blocks

| Unit | Role |
|------|------|
| `fphttpapp`, `HTTPDefs` | Embedded HTTP server, `TRequest` and `TResponse` |
| `httproute` | Routing with path parameters (`:id`) |
| `SQLDB`, `mysql80conn` | MySQL 8 connection, transactions and parameterized queries |
| `fpjson`, `jsonparser` | Building and parsing JSON |

## Design choices

- **One connection per request.** Simple and thread-safe, because no state is shared between threads. A connection pool would be faster under load.
- **Explicit columns.** Queries list the public columns, so password data cannot leak by accident.
- **Partial updates.** `PUT` binds missing fields as `NULL` and `COALESCE` keeps the stored value.

## Known limitations

!!! warning "Not production-ready as is"
    - **No authentication or authorization.** Anyone who can reach the port can change data.
    - **Fast password hashing.** Salted SHA-256 is computed in MySQL. Use bcrypt or Argon2 for real passwords.
    - **No pagination.** `GET /api/v1/users` returns every row.
    - **No connection pooling.** Each request opens a new MySQL connection.
    - **No PATCH method.** Free Pascal 3.2.2's router has no `rmPatch`, so `PUT` accepts partial bodies instead.

## History

The first version (2022) was a Windows-only Lazarus project. In 2026 it was rewritten: parameterized queries, real route parameters, JSON errors, environment configuration, MySQL 8, Docker and CI.
