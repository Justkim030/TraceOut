#!/bin/sh
set -e

# Simple Postgres backup script using docker-compose
# Requires docker-compose.prod.yml to be used and a running 'db' service
# Usage: ./backup_db.sh /path/to/output/file.sql

OUTFILE="$1"
if [ -z "$OUTFILE" ]; then
  echo "Usage: $0 /path/to/output.sql"
  exit 1
fi

TIMESTAMP=$(date +"%Y%m%d%H%M")
OUT="${OUTFILE%.sql}_$TIMESTAMP.sql"

echo "Dumping database to $OUT"
docker-compose -f ../docker-compose.prod.yml exec -T db pg_dump -U postgres rentals > "$OUT"

echo "Backup saved to $OUT"
