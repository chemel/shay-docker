#!/bin/sh
set -e
php bin/console doctrine:schema:update --force
php bin/console lexik:jwt:generate-keypair --skip-if-exists --no-interaction
php bin/console cache:warmup
exec "$@"
