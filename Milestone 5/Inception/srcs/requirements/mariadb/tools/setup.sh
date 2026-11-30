#!/bin/bash
# First boot: init DB + create user/password. Always ends with `exec mysqld`
# so mysqld is PID 1 (no tail -f, no infinite loop).
set -e

DB_PASSWORD=$(cat "${MYSQL_PASSWORD_FILE}")
DB_ROOT_PASSWORD=$(cat "${MYSQL_ROOT_PASSWORD_FILE}")

if [ ! -d "/var/lib/mysql/mysql" ]; then
    echo "[mariadb] First run: initialising data directory..."
    mysql_install_db --user=mysql --datadir=/var/lib/mysql > /dev/null

    # Temporary local-only server (no network) used only for the bootstrap SQL
    mysqld --user=mysql --skip-networking --datadir=/var/lib/mysql &
    tmp_pid="$!"

    for i in $(seq 1 30); do
        mysqladmin --silent ping && break
        sleep 1
    done

    mysql -u root <<-EOSQL
        CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
        CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
        GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
        ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
        FLUSH PRIVILEGES;
EOSQL

    mysqladmin -u root -p"${DB_ROOT_PASSWORD}" shutdown
    wait "${tmp_pid}" 2>/dev/null || true
    echo "[mariadb] Initialisation complete."
fi

echo "[mariadb] Starting mysqld as PID 1 on port ${MYSQL_PORT}..."
exec mysqld --user=mysql --port="${MYSQL_PORT}"
