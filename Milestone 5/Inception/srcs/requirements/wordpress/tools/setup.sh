#!/bin/bash
# Wait for MariaDB, install/configure WordPress on first boot with wp-cli,
# then `exec php-fpm -F` so php-fpm is PID 1. No background process.
set -e

DB_PASSWORD=$(cat "${MYSQL_PASSWORD_FILE}")
WP_ADMIN_PASSWORD=$(cat "${WP_ADMIN_PASSWORD_FILE}")
WP_USER_PASSWORD=$(cat "${WP_USER_PASSWORD_FILE}")

sed -i "s/^listen = .*/listen = ${WP_FPM_PORT}/" /etc/php/8.2/fpm/pool.d/www.conf

# Bounded wait for the database (about 2 minutes). If it never answers the
# container exits and Docker restarts it.
echo "[wordpress] Waiting for MariaDB at ${MYSQL_HOST}:${MYSQL_PORT}..."
ready=0
for i in $(seq 1 60); do
    if mysqladmin ping -h"${MYSQL_HOST}" -P"${MYSQL_PORT}" -u"${MYSQL_USER}" -p"${DB_PASSWORD}" --silent 2>/dev/null; then
        ready=1
        break
    fi
    sleep 2
done
if [ "${ready}" -ne 1 ]; then
    echo "[wordpress] MariaDB did not become ready in time." >&2
    exit 1
fi
echo "[wordpress] MariaDB is up."

# First start: the volume is empty, copy WordPress into it
if [ ! -f /var/www/html/wp-settings.php ]; then
    echo "[wordpress] Copying WordPress files into the volume..."
    cp -a /usr/src/wordpress/. /var/www/html/
fi

cd /var/www/html

if [ ! -f wp-config.php ]; then
    echo "[wordpress] First run: installing WordPress..."

    wp config create \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${DB_PASSWORD}" \
        --dbhost="${MYSQL_HOST}:${MYSQL_PORT}" \
        --path="/var/www/html" \
        --allow-root

    wp core install \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --path="/var/www/html" \
        --skip-email \
        --allow-root

    wp user create "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}" \
        --path="/var/www/html" \
        --allow-root

    echo "[wordpress] Installation complete."
else
    echo "[wordpress] Existing installation found, skipping install."
fi

# Re-apply DB host and site URL on every boot (covers later port changes)
if [ "${NGINX_PORT}" = "443" ]; then
    SITE_URL="https://${DOMAIN_NAME}"
else
    SITE_URL="https://${DOMAIN_NAME}:${NGINX_PORT}"
fi
wp config set DB_HOST "${MYSQL_HOST}:${MYSQL_PORT}" --path="/var/www/html" --allow-root
wp option update siteurl "${SITE_URL}" --path="/var/www/html" --allow-root
wp option update home "${SITE_URL}" --path="/var/www/html" --allow-root

chown -R www-data:www-data /var/www/html

echo "[wordpress] Starting php-fpm as PID 1..."
exec php-fpm8.2 -F
