#!/bin/sh
set -e
php bin/console cache:warmup
if [ "${RUN_MIGRATIONS:-1}" = "1" ]; then
  php bin/console doctrine:schema:update --force
  php bin/console lexik:jwt:generate-keypair --skip-if-exists --no-interaction
  php bin/console app:app-init
fi
exec "$@"
