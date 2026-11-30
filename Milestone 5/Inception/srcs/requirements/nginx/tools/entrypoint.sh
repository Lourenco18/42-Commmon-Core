#!/bin/bash
# Render nginx.conf from template (only our 3 variables are substituted, the
# nginx $variables are untouched), make a self-signed cert, exec nginx (PID 1).
set -e

envsubst '${DOMAIN_NAME} ${NGINX_PORT} ${WP_FPM_PORT}' \
    < /etc/nginx/conf.d/nginx.conf.template \
    > /etc/nginx/nginx.conf

mkdir -p /etc/nginx/ssl

if [ ! -f "/etc/nginx/ssl/${DOMAIN_NAME}.crt" ]; then
    echo "[nginx] Generating self-signed TLS certificate for ${DOMAIN_NAME}..."
    openssl req -x509 -nodes -days 365 \
        -newkey rsa:2048 \
        -keyout "/etc/nginx/ssl/${DOMAIN_NAME}.key" \
        -out    "/etc/nginx/ssl/${DOMAIN_NAME}.crt" \
        -subj "/C=PT/ST=Porto/L=Porto/O=42/OU=Inception/CN=${DOMAIN_NAME}"
fi

echo "[nginx] Starting nginx as PID 1..."
exec nginx -g "daemon off;"
