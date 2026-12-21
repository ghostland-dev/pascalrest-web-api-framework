# PascalREST

[![CI](https://github.com/ghostland-dev/pascalrest-web-api-framework/actions/workflows/ci.yml/badge.svg)](https://github.com/ghostland-dev/pascalrest-web-api-framework/actions/workflows/ci.yml)
[![Docs](https://github.com/ghostland-dev/pascalrest-web-api-framework/actions/workflows/pages.yml/badge.svg)](https://ghostland-dev.github.io/pascalrest-web-api-framework/)
[![Free Pascal](https://img.shields.io/badge/Free%20Pascal-3.2.2-5b4bb7)](https://www.freepascal.org/)
[![License: BSD-2-Clause](https://img.shields.io/badge/License-BSD_2--Clause-orange.svg)](LICENSE)

A minimal REST API starter for [Free Pascal](https://www.freepascal.org/). It receives an HTTP request, routes it to a handler and returns JSON. It uses only the standard library: fpWeb for HTTP and routing, SQLdb for MySQL 8, and fpjson for JSON.

You don't always need a framework the size of Express or Laravel. PascalREST shows how far the Free Pascal standard library goes on its own, and gives you a small, readable base to build on.

**Documentation:** https://ghostland-dev.github.io/pascalrest-web-api-framework/

## Features

- CRUD endpoints for an example `users` resource under `/api/v1`
- Parameterized SQL queries (no string concatenation, no SQL injection)
- JSON and form-encoded request bodies
- Consistent JSON errors with proper status codes (`400`, `404`, `409`, `422`, `500`)
- Configuration through environment variables
- Multi-threaded HTTP server
- Docker image and a Compose stack with MySQL 8.4
- CI that compiles the code and runs a smoke test against a real database

## Quick start

```bash
git clone https://github.com/ghostland-dev/pascalrest-web-api-framework.git
cd pascalrest-web-api-framework
docker compose up --build
```

```bash
curl http://localhost:3000/api/v1/users
curl -X POST http://localhost:3000/api/v1/users \
  -H 'Content-Type: application/json' \
  -d '{"last_name":"Hopper","first_name":"Grace","email":"grace@example.com","password":"s3cret"}'
```

## Endpoints

| Method   | Path                 | Description |
|----------|----------------------|-------------|
| `GET`    | `/health`            | Liveness check |
| `GET`    | `/api/v1/users`      | List users |
| `POST`   | `/api/v1/users`      | Create a user |
| `GET`    | `/api/v1/users/:id`  | Get one user |
| `PUT`    | `/api/v1/users/:id`  | Update the fields sent in the body |
| `DELETE` | `/api/v1/users/:id`  | Delete a user |

See the [API reference](https://ghostland-dev.github.io/pascalrest-web-api-framework/api-reference/) for request and response examples.

## Build without Docker

Install Free Pascal 3.2.2 and the MySQL 8 client library (`libmysqlclient21` on Ubuntu 22.04), then:

```bash
cd src
fpc -O2 pascalrest.lpr
DB_HOST=127.0.0.1 DB_USER=pascalrest DB_PASSWORD=pascalrest DB_NAME=pascalrest ./pascalrest
```

Create the database with [`db/schema.sql`](db/schema.sql). On Windows, put `libmysql.dll` from MySQL 8 next to the executable. In Lazarus, open `src/pascalrest.lpr` with **Project > Open Project**.

## Configuration

| Variable      | Default       |
|---------------|---------------|
| `PORT`        | `3000`        |
| `DB_HOST`     | `127.0.0.1`   |
| `DB_PORT`     | `3306`        |
| `DB_NAME`     | `pascalrest`  |
| `DB_USER`     | `pascalrest`  |
| `DB_PASSWORD` | *(empty)*     |

## Project structure

```text
src/pascalrest.lpr   the whole application: config, database, helpers, handlers, routes
db/schema.sql        MySQL 8 schema and sample data
Dockerfile           two-stage build (Free Pascal compiler, then a slim runtime)
docker-compose.yml   API + MySQL 8.4
docs/                documentation site (MkDocs Material)
```

## Status

PascalREST is a learning project and a starting point, not a hardened framework. Before production use, add authentication, and replace the salted SHA-256 password hash with a slow algorithm such as bcrypt or Argon2. The [architecture page](https://ghostland-dev.github.io/pascalrest-web-api-framework/architecture/) lists the known limitations.

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[BSD 2-Clause](LICENSE) © 2022 Ismail Mouyahada

## Author

**Ismail Mouyahada**, Software Engineer and DevSecOps
- [GitHub](https://github.com/ghostland-dev)
- [LinkedIn](https://www.linkedin.com/in/ismail-mouyahada/)
- [Website](https://www.ismail-mouyahada.com)
