#!/bin/sh
set -e

# Load env (if python-dotenv is available it will be loaded by settings)

# Run migrations and collectstatic if enabled
if [ "$RUN_MIGRATIONS" = "True" ] ; then
  echo "Running migrations"
  python manage.py migrate --noinput
fi

if [ "$COLLECT_STATIC" = "True" ] ; then
  echo "Collecting static files"
  python manage.py collectstatic --noinput
fi

# Start the server (default: daphne). Allow overriding CMD in docker run
echo "Starting server: $@"
exec "$@"
