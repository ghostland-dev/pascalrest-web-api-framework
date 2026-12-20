# Getting started

## Option 1: Docker (recommended)

Requirements: Docker with Compose v2.

```bash
git clone https://github.com/ghostland-dev/pascalrest-web-api-framework.git
cd pascalrest-web-api-framework
docker compose up --build
```

Compose starts two containers:

- `db`: MySQL 8.4, initialized from `db/schema.sql` with two sample users,
- `api`: PascalREST on port `3000`, started once the database is healthy.

Set `DB_PASSWORD` in your shell or in a `.env` file to change the default database password.

## Option 2: compile it yourself

### Linux (Ubuntu 22.04)

```bash
sudo apt-get install fpc libmysqlclient21
cd src
fpc -O2 pascalrest.lpr
```

### Windows

1. Install [Lazarus](https://www.lazarus-ide.org/), which bundles Free Pascal 3.2.2.
2. Open `src/pascalrest.lpr` with **Project > Open Project** and build it.
3. Copy `libmysql.dll` from a MySQL 8 installation next to `pascalrest.exe`.

### Create the database

```bash
mysql -u root -p -e "CREATE DATABASE pascalrest; CREATE USER 'pascalrest'@'%' IDENTIFIED BY 'pascalrest'; GRANT ALL ON pascalrest.* TO 'pascalrest'@'%';"
mysql -u pascalrest -p pascalrest < db/schema.sql
```

### Run

```bash
DB_HOST=127.0.0.1 DB_USER=pascalrest DB_PASSWORD=pascalrest DB_NAME=pascalrest ./pascalrest
```

```text
PascalREST listening on http://0.0.0.0:3000
  GET    /health
  GET    /api/v1/users
  POST   /api/v1/users
  GET    /api/v1/users/:id
  PUT    /api/v1/users/:id
  DELETE /api/v1/users/:id
```

## Configuration

| Variable      | Default      | Description |
|---------------|--------------|-------------|
| `PORT`        | `3000`       | HTTP port |
| `DB_HOST`     | `127.0.0.1`  | MySQL host |
| `DB_PORT`     | `3306`       | MySQL port |
| `DB_NAME`     | `pascalrest` | Database name |
| `DB_USER`     | `pascalrest` | Database user |
| `DB_PASSWORD` | *(empty)*    | Database password |
