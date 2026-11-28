# 1. Build Angular
FROM node:26 AS front
WORKDIR /app
COPY frontend/package*.json ./
RUN npm ci
COPY frontend/ .
RUN npm run build -- --configuration production

# 2. Image finale FrankenPHP
FROM dunglas/frankenphp:1-php8.6

# Nom du projet Angular (dossier généré dans dist/)
ARG APP_NAME=shay-frontend

RUN install-php-extensions pdo_pgsql opcache intl zip
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

ENV APP_ENV=prod
WORKDIR /app
COPY backend/ .
RUN composer install --no-dev --optimize-autoloader --no-scripts

COPY --from=front /app/dist/${APP_NAME}/browser /srv/front
COPY docker/Caddyfile /etc/frankenphp/Caddyfile
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["entrypoint.sh"]
CMD ["frankenphp", "run", "--config", "/etc/frankenphp/Caddyfile"]
