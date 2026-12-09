# shay-docker

Deployment repository for **Shay**, a modern RSS reader. It bundles the Angular [frontend](https://github.com/chemel/shay-frontend) and the Symfony [backend](https://github.com/chemel/shay-backend) into a single Docker image based on [FrankenPHP](https://frankenphp.dev/).

*Lire en français : [README.fr.md](README.fr.md)*

## Architecture

The stack, defined in [compose.yml](compose.yml), runs three services:

| Service       | Role                                                                                     |
|---------------|------------------------------------------------------------------------------------------|
| `app`         | FrankenPHP (Caddy) serving the Angular app and the Symfony API under `/api`              |
| `feed-worker` | Same image, runs `app:feed:fetch --daemon` to fetch RSS feeds in the background          |
| `db`          | PostgreSQL 16                                                                            |

Two volumes hold persistent data: `db_data` (database) and `caddy_data` (TLS certificates).

On startup, the `app` container ([docker/entrypoint.sh](docker/entrypoint.sh)) warms up the cache, updates the database schema, generates the JWT key pair if missing, and initializes the application (first user, default categories and feeds).

## Requirements

- Docker and Docker Compose v2
- For HTTPS: a domain name pointing to the server, with ports **80** and **443** open

## Installation

### 1. Clone the project with its submodules

```sh
git clone --recurse-submodules https://github.com/chemel/shay-docker.git shay-docker
cd shay-docker
```

### 2. Create the `.env` file

```sh
cp .env.example .env
```

Then edit `.env`:

```sh
# Site address
#   :80              → plain HTTP on port 80 (testing, local)
#   app.example.com  → automatic HTTPS via Let's Encrypt
# Never leave this value empty.
SERVER_NAME=:80

# Host ports mapped to the container's HTTP and HTTPS ports
HOST_HTTP_PORT=80
HOST_HTTPS_PORT=443

# Symfony
APP_ENV=prod
APP_SECRET=<random string>
DATABASE_URL=postgresql://shay:<password>@db/shay?serverVersion=16&charset=utf8

# PostgreSQL
POSTGRES_DB=shay
POSTGRES_USER=shay
POSTGRES_PASSWORD=<password>
```

The password in `DATABASE_URL` must match `POSTGRES_PASSWORD`. To generate random values:

```sh
openssl rand -hex 16
```

### 3. Build and start

```sh
docker compose up -d --build
```

The application is available at http://localhost (or `https://<SERVER_NAME>` if a domain is configured). If you changed `HOST_HTTP_PORT`, use `http://localhost:<HOST_HTTP_PORT>`.

Follow the logs:

```sh
docker compose logs -f app
```

### 4. First login

On first startup, a default user is created with the credentials **`admin` / `admin`**.

> [!WARNING]
> Change this password right away, especially if the instance is publicly reachable.

To create additional users:

```sh
docker compose exec app php bin/console app:user-create
```

## Automatic HTTPS

Set the domain in `.env`:

```sh
SERVER_NAME=app.example.com
```

then restart (`docker compose up -d`). Caddy obtains and renews the certificate on its own. Certificates are stored in the `caddy_data` volume.

Automatic HTTPS requires the host ports to be `80` and `443` (the defaults) so that Let's Encrypt can validate the domain.

## Updating

```sh
git pull
git submodule update --init --recursive
docker compose up -d --build
```

To track the latest commit of the submodule branches:

```sh
git submodule update --remote
```

## Backup and restore

Back up the database:

```sh
docker compose exec db pg_dump -U shay shay > backup.sql
```

Restore:

```sh
docker compose exec -T db psql -U shay shay < backup.sql
```

## Useful commands

```sh
docker compose ps                                   # service status
docker compose logs -f feed-worker                  # feed fetcher logs
docker compose exec app php bin/console <command>   # Symfony console
docker compose exec db psql -U shay shay            # PostgreSQL shell
docker compose down                                 # stop (volumes are kept)
```

## License

MIT, see [LICENSE](LICENSE).
