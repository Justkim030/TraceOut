FROM python:3.12-slim

# Set workdir
WORKDIR /app

# Install build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt requirements-prod.txt ./
RUN python -m pip install --upgrade pip
RUN pip install -r requirements-prod.txt

# Copy app
COPY . /app

# Collect static
ENV PYTHONUNBUFFERED=1

# Create an unprivileged user
RUN useradd -m appuser && chown -R appuser:appuser /app
USER appuser
RUN chmod +x /app/entrypoint.sh

# Entrypoint: run entrypoint.sh and default to daphne server
ENTRYPOINT ["/app/entrypoint.sh", "daphne", "-b", "0.0.0.0", "-p", "8000", "config.asgi:application"]
