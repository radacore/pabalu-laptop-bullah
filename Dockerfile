FROM node:22-bookworm-slim AS node

FROM serversideup/php:8.4-cli AS build
USER root
RUN install-php-extensions gd intl exif bcmath
COPY --from=node /usr/local /usr/local
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --no-interaction
COPY package.json package-lock.json .npmrc ./
RUN npm ci
COPY . .
RUN composer dump-autoload --optimize --no-dev \
    && php artisan package:discover --ansi \
    && npm run build \
    && rm -rf node_modules

FROM serversideup/php:8.4-fpm-nginx
USER root
RUN install-php-extensions gd intl exif bcmath
ENV PHP_OPCACHE_ENABLE=1 \
    PHP_UPLOAD_MAX_FILE_SIZE=32M \
    PHP_POST_MAX_SIZE=64M \
    AUTORUN_ENABLED=true \
    AUTORUN_LARAVEL_MIGRATION_ISOLATION=false \
    SSL_MODE=off \
    TZ=Asia/Makassar
COPY docker/nginx/fastcgi-buffers.conf /etc/nginx/server-opts.d/fastcgi-buffers.conf
COPY --from=build --chown=www-data:www-data /app /var/www/html
USER www-data
