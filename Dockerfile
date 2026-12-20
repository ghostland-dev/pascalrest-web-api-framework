# syntax=docker/dockerfile:1

# Build stage: compile with Free Pascal 3.2.2.
FROM ubuntu:22.04 AS build
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends fpc \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY src/ .
RUN fpc -O2 -XX -CX pascalrest.lpr

# Runtime stage: only the binary and the MySQL 8 client library.
FROM ubuntu:22.04
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends libmysqlclient21 \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10001 pascalrest
COPY --from=build /src/pascalrest /usr/local/bin/pascalrest
USER pascalrest
ENV PORT=3000
EXPOSE 3000
ENTRYPOINT ["/usr/local/bin/pascalrest"]
