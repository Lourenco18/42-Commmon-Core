# Developer Documentation

## Prerequisites
- A Linux virtual machine with Docker Engine, the Docker Compose plugin, `make`, `openssl`.
- `sudo` rights (creation of `/home/dasantos/data`, `make fclean`).

## Setup from scratch
1. Clone the repository.
2. Replace `dasantos` with your login in `Makefile` (`LOGIN`) and `srcs/.env` (`LOGIN`, `DOMAIN_NAME`, emails).
3. Secrets: `make secrets` (run automatically by `make`) creates `secrets/*.txt` with random passwords if missing. To choose your own, write them into those files before the first `make`.
4. Add `127.0.0.1  dasantos.42.fr` to `/etc/hosts`.
5. `WP_ADMIN_USER` must never contain `admin`/`administrator` (any case).

## Build and launch
```bash
make            # prepare data dirs + secrets, build images, start (detached)
make build      # build only
make down       # remove containers (data kept)
make stop / start / restart
make logs / ps
make clean      # remove this project's containers and network (data kept)
make fclean     # remove this project's containers, volumes and persisted data
make re         # fclean + all
```

`make fclean` deletes this project's database and website files under
`/home/dasantos/data`. Back them up before running it. Cleanup is scoped to this
Compose project and does not prune Docker resources belonging to other projects.
The Makefile wraps `docker compose -f srcs/docker-compose.yml --env-file srcs/.env`.

## Useful commands
```bash
docker compose -f srcs/docker-compose.yml --env-file srcs/.env ps
docker compose -f srcs/docker-compose.yml --env-file srcs/.env exec wordpress bash
docker compose -f srcs/docker-compose.yml --env-file srcs/.env exec mariadb mysql -h127.0.0.1 -u wp_user -p
docker volume ls && docker volume inspect srcs_db_data
docker network ls
```

## Data storage and persistence
- `db_data` -> `/home/dasantos/data/db` -> `/var/lib/mysql` (mariadb)
- `wp_data` -> `/home/dasantos/data/wordpress` -> `/var/www/html` (wordpress and nginx)

Both are Docker named volumes (`driver: local`, `driver_opts: type none, o bind,
device: <path>`), so storage lands in `/home/dasantos/data`. Data survives
`down`, `stop`, `restart` and reboots; `make fclean` and `make re` delete it.
On the first start the entrypoints initialise MariaDB and install WordPress;
later starts detect existing data and skip that.

## Changing a service's port
Ports are variables in `srcs/.env`:

| Variable | Used by | Default |
|----------|---------|---------|
| `NGINX_PORT` | nginx `listen` + published port | 443 |
| `WP_FPM_PORT` | php-fpm `listen` + nginx `fastcgi_pass` | 9000 |
| `DB_PORT` | `mysqld --port` + WordPress `DB_HOST` | 3306 |

Edit the value, run `make restart`. This recreates the services and rebuilds
their images without deleting the persisted website or database data.

## Process model (PID 1)
No `tail -f`, `sleep infinity` or `while true`. Each entrypoint does its setup then `exec`s the daemon:
`exec mysqld`, `exec php-fpm8.2 -F`, `exec nginx -g "daemon off;"`.
