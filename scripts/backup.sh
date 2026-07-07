#!/usr/bin/env bash
# dumps the hotels db from the compose container into backups/ with a timestamp
set -euo pipefail

cd "$(dirname "$0")/.."

DB_USER=hotel
DB_NAME=hotels
BACKUP_DIR=backups

mkdir -p "$BACKUP_DIR"

STAMP=$(date +%Y%m%d_%H%M%S)
FILE="$BACKUP_DIR/${DB_NAME}_${STAMP}.sql.gz"

docker compose exec -T db pg_dump -U "$DB_USER" "$DB_NAME" | gzip > "$FILE"

echo "backup written: $FILE ($(du -h "$FILE" | cut -f1))"
