# User Documentation

## Services
| Service | Role |
|---------|------|
| nginx | HTTPS entrypoint of the website (port 443) |
| wordpress | WordPress + php-fpm, generates the pages |
| mariadb | Database with all posts, users and settings |

## Start / stop
Run from the repository root:

| Action | Command |
|--------|---------|
| Build and start | `make` |
| Stop (keep containers) | `make stop` |
| Start again | `make start` |
| Remove containers (keep data) | `make down` |
| Full reset (deletes data) | `make re` |

Containers restart automatically if they crash.

## Access
1. Make sure `/etc/hosts` contains `127.0.0.1  dasantos.42.fr`.
2. Website: `https://dasantos.42.fr` (accept the self-signed certificate warning).
3. Admin panel: `https://dasantos.42.fr/wp-admin`.

## Credentials
Passwords are in `secrets/` (never committed to git):

| File | Content |
|------|---------|
| `secrets/credentials.txt` | WordPress administrator password |
| `secrets/wp_user_password.txt` | Second WordPress user's password |
| `secrets/db_password.txt` | MariaDB application user's password |
| `secrets/db_root_password.txt` | MariaDB root password |

Usernames are in `srcs/.env` (`WP_ADMIN_USER`, `WP_USER`, `MYSQL_USER`).
Missing secret files are generated automatically by `make`. To change a
password on an installed site, use the WordPress admin "Users" page.

## Check that everything works
```bash
make ps        # nginx, wordpress, mariadb must be "Up"
make logs      # live logs of all services
```
If the site does not load: check `make ps`, check `/etc/hosts`, then read the
`wordpress` logs ("MariaDB is up", no install error) and the `nginx` logs.
