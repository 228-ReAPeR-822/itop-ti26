#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p backups
TS=$(date +%F-%H%M%S)

echo "Делаем дамп базы данных..."
docker compose exec -T db sh -c \
  'exec mariadb-dump -uroot -p"$MARIADB_ROOT_PASSWORD" --single-transaction "$MARIADB_DATABASE"' \
  | gzip > "backups/itop-db-$TS.sql.gz"

echo "Архивируем файлы iTop..."
docker compose exec -T itop tar -czf - -C /var/www/html . \
  > "backups/itop-files-$TS.tar.gz"

echo "Готово:"
ls -lh backups/itop-*$TS*
