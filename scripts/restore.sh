#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

BACKUP_FILE="${1:-$(ls -t backups/itop-db-*.sql.gz | head -n 1)}"
if [ ! -f "$BACKUP_FILE" ]; then
  echo "Файл бэкапа не найден: $BACKUP_FILE"
  exit 1
fi

echo "Восстанавливаем БД из: $BACKUP_FILE"
docker compose stop itop

docker compose exec -T db sh -c \
  'mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" -e "DROP DATABASE IF EXISTS $MARIADB_DATABASE; CREATE DATABASE $MARIADB_DATABASE;"'

gunzip -c "$BACKUP_FILE" | docker compose exec -T db sh -c \
  'mariadb -uroot -p"$MARIADB_ROOT_PASSWORD" "$MARIADB_DATABASE"'

docker compose start itop
echo "Восстановление завершено."
