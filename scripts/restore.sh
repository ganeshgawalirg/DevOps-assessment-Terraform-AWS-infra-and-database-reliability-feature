#!/usr/bin/env bash
# restores a backup into a fresh database (hotels_restore) so the original is untouched
# usage: ./scripts/restore.sh [backup-file]   defaults to the newest backup
set -euo pipefail

cd "$(dirname "$0")/.."

DB_USER=hotel
RESTORE_DB=hotels_restore

FILE="${1:-$(ls -t backups/*.sql.gz 2>/dev/null | head -1 || true)}"

if [ -z "$FILE" ] || [ ! -f "$FILE" ]; then
    echo "no backup file found, run ./scripts/backup.sh first" >&2
    exit 1
fi

echo "restoring $FILE into $RESTORE_DB"

docker compose exec -T db psql -U "$DB_USER" -d postgres -q \
    -c "DROP DATABASE IF EXISTS $RESTORE_DB;" \
    -c "CREATE DATABASE $RESTORE_DB;"

gunzip -c "$FILE" | docker compose exec -T db psql -U "$DB_USER" -d "$RESTORE_DB" -q > /dev/null

# row counts as a quick sanity check
docker compose exec -T db psql -U "$DB_USER" -d "$RESTORE_DB" -c \
    "SELECT (SELECT count(*) FROM hotel_bookings) AS bookings,
            (SELECT count(*) FROM booking_events) AS events;"

echo "restore done"
