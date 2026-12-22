# NOVA API — production image (stage 21). One image, four roles (see infra/deploy/docker-compose.prod.yml):
#   app (php-fpm), worker (queue:work), scheduler (schedule:work); nginx serves /public and proxies to app.
# Build: docker build -t nova-api:$(git rev-parse --short HEAD) backend

FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-interaction --no-progress --no-scripts --prefer-dist --ignore-platform-reqs
COPY . .
RUN composer dump-autoload --no-dev --optimize --classmap-authoritative

FROM php:8.4-fpm-alpine AS runtime
RUN apk add --no-cache icu-libs libpq libzip \
 && apk add --no-cache --virtual .build $PHPIZE_DEPS icu-dev postgresql-dev libzip-dev \
 && docker-php-ext-install -j"$(nproc)" pdo_pgsql intl bcmath zip opcache pcntl \
 && apk del .build
COPY infra/php.ini /usr/local/etc/php/conf.d/zz-nova.ini
WORKDIR /var/www/html
COPY --from=vendor --chown=www-data:www-data /app /var/www/html
RUN rm -rf tests .env .env.* phpunit.xml \
 && mkdir -p storage/framework/{cache,sessions,views} storage/logs bootstrap/cache \
 && chown -R www-data:www-data storage bootstrap/cache
COPY infra/entrypoint.sh /usr/local/bin/nova-entrypoint
RUN chmod +x /usr/local/bin/nova-entrypoint
USER www-data
ENTRYPOINT ["nova-entrypoint"]
CMD ["php-fpm"]
