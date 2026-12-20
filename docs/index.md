# PascalREST

A minimal REST API starter for [Free Pascal](https://www.freepascal.org/). It receives an HTTP request, routes it to a handler and returns JSON. Nothing more.

<div class="grid cards" markdown>

- **Standard library only**

    fpWeb for HTTP and routing, SQLdb for MySQL 8, fpjson for JSON. No third-party packages.

- **Safe by default**

    Every query is parameterized and every failure becomes a clean JSON error.

- **One file to read**

    The whole application fits in `src/pascalrest.lpr`, about 400 lines.

- **Runs anywhere Docker runs**

    `docker compose up` starts the API and a MySQL 8.4 database with sample data.

</div>

## Why

Frameworks like Express or Laravel are great, but often more than an API needs. Free Pascal compiles to a small native binary, starts instantly and ships an HTTP server, a router, database drivers and a JSON library in its standard library. PascalREST wires them together so you can start from working code.

## Thirty-second tour

```bash
docker compose up --build
```

```bash
$ curl http://localhost:3000/api/v1/users/1
{ "id" : 1, "last_name" : "Lovelace", "first_name" : "Ada", "email" : "ada@example.com",
  "phone" : "+33100000001", "role" : "admin", "profile_url" : "https://example.com/ada",
  "created_at" : "2026-12-20T20:35:23" }
```

## Next steps

- [Getting started](getting-started.md): run it with Docker, or compile it yourself.
- [API reference](api-reference.md): endpoints, bodies, responses and errors.
- [Extending](extending.md): add your own resource in a few minutes.
- [Architecture](architecture.md): how a request is handled, and known limitations.
