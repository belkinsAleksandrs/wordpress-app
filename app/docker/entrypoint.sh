#!/usr/bin/env bash
set -euo pipefail

DB_HOST_VALUE="${WORDPRESS_DB_HOST:-db:3306}"
DB_HOST_ONLY="${DB_HOST_VALUE%%:*}"
DB_PORT_ONLY="${DB_HOST_VALUE##*:}"

if [ "$DB_HOST_ONLY" = "$DB_PORT_ONLY" ]; then
  DB_PORT_ONLY="3306"
fi

echo "Waiting for database at ${DB_HOST_ONLY}:${DB_PORT_ONLY}..."

until nc -z "$DB_HOST_ONLY" "$DB_PORT_ONLY"; do
  sleep 2
done

echo "Database is reachable."

if [ ! -f /var/www/html/wp-config.php ] && [ -f /usr/src/wordpress/wp-config-custom.php ]; then
  cp /usr/src/wordpress/wp-config-custom.php /var/www/html/wp-config.php
  chown www-data:www-data /var/www/html/wp-config.php
fi

exec docker-entrypoint.sh "$@"
