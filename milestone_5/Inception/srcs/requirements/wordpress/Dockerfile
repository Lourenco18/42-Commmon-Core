FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
        php8.2-fpm php8.2-cli php8.2-mysqli php8.2-gd php8.2-curl \
        php8.2-xml php8.2-mbstring php8.2-zip php8.2-intl \
        mariadb-client curl ca-certificates less \
    && rm -rf /var/lib/apt/lists/*

# wp-cli: installs and configures WordPress without the web wizard
RUN curl -sS -o /usr/local/bin/wp \
        https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x /usr/local/bin/wp

# WordPress core kept in the image; copied into the volume on first start
RUN curl -sS https://wordpress.org/latest.tar.gz -o /tmp/wordpress.tar.gz \
    && mkdir -p /usr/src/wordpress \
    && tar -xzf /tmp/wordpress.tar.gz -C /usr/src/wordpress --strip-components=1 \
    && rm -f /tmp/wordpress.tar.gz

# php-fpm listens on TCP (nginx side); the port is applied at start
RUN sed -i "s/;listen.owner = www-data/listen.owner = www-data/" /etc/php/8.2/fpm/pool.d/www.conf \
    && sed -i "s/;listen.group = www-data/listen.group = www-data/" /etc/php/8.2/fpm/pool.d/www.conf \
    && sed -i "s/^;clear_env = no/clear_env = no/" /etc/php/8.2/fpm/pool.d/www.conf \
    && mkdir -p /run/php /var/www/html

COPY tools/setup.sh /usr/local/bin/setup.sh
RUN chmod +x /usr/local/bin/setup.sh

WORKDIR /var/www/html
EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/setup.sh"]
