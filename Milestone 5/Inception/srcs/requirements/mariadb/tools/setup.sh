#!/bin/bash
# First boot: create the system tables if missing, then create the WordPress
# database and user with `mysqld --bootstrap` (foreground, no background
# process). The script always ends with `exec mysqld`, so mysqld is PID 1.
set -e

DB_PASSWORD=$(cat "${MYSQL_PASSWORD_FILE}")
DB_ROOT_PASSWORD=$(cat "${MYSQL_ROOT_PASSWORD_FILE}")

# The data directory comes from the host volume: give it to the mysql user
mkdir -p /var/lib/mysql /run/mysqld
chown -R mysql:mysql /var/lib/mysql /run/mysqld

# 1) System tables (the Debian package may already have created them)
if [ ! -d "/var/lib/mysql/mysql" ]; then
    echo "[mariadb] Initialising system tables..."
    mysql_install_db --user=mysql --datadir=/var/lib/mysql > /dev/null
fi

# 2) Application database and user: done once, detected by the database folder
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then
    echo "[mariadb] Creating database ${MYSQL_DATABASE} and user ${MYSQL_USER}..."
    mysqld --user=mysql --datadir=/var/lib/mysql --bootstrap << EOSQL
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
ALTER USER '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOSQL
    echo "[mariadb] Initialisation complete."
fi

echo "[mariadb] Starting mysqld as PID 1 on port ${MYSQL_PORT}..."
exec mysqld --user=mysql --port="${MYSQL_PORT}"
