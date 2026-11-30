# Developer Documentation

## Prerequisites
- A Linux virtual machine with Docker Engine, the Docker Compose plugin, `make`, `openssl`.
- `sudo` rights (creation of `/home/<login>/data`, `make fclean`).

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
make clean      # down + docker system prune
make fclean     # clean + delete /home/<login>/data
make re         # fclean + all
```
The Makefile wraps `docker compose -f srcs/docker-compose.yml --env-file srcs/.env`.

## Useful commands
```bash
docker compose -f srcs/docker-compose.yml ps
docker compose -f srcs/docker-compose.yml exec wordpress bash
docker compose -f srcs/docker-compose.yml exec mariadb mysql -u wp_user -p
docker volume ls && docker volume inspect srcs_db_data
docker network ls
```

## Data storage and persistence
- `db_data` -> `/home/<login>/data/db` -> `/var/lib/mysql` (mariadb)
- `wp_data` -> `/home/<login>/data/wordpress` -> `/var/www/html` (wordpress and nginx)

Both are Docker named volumes (`driver: local`, `driver_opts: type none, o bind,
device: <path>`), so storage lands in `/home/<login>/data`. Data survives
`down`, `stop`, `restart` and reboots; only `make fclean` deletes it.
On the first start the entrypoints initialise MariaDB and install WordPress;
later starts detect existing data and skip that.

## Changing a service's port
Ports are variables in `srcs/.env`:

| Variable | Used by | Default |
|----------|---------|---------|
| `NGINX_PORT` | nginx `listen` + published port | 443 |
| `WP_FPM_PORT` | php-fpm `listen` + nginx `fastcgi_pass` | 9000 |
| `DB_PORT` | `mysqld --port` + WordPress `DB_HOST` | 3306 |

Edit the value, run `make re`. Everything re-reads it at container start.

## Process model (PID 1)
No `tail -f`, `sleep infinity` or `while true`. Each entrypoint does its setup then `exec`s the daemon:
`exec mysqld`, `exec php-fpm8.2 -F`, `exec nginx -g "daemon off;"`.
