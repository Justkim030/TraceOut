# StayNest Rentals

StayNest is a responsive rental web application for desktop and mobile browsers, installable as a Progressive Web App (PWA). The backend is Django REST/Channels; the web UI is React, TypeScript, and Vite. **There are no APK or native app builds.**

## Local development (Windows PowerShell)

Start the backend in one terminal:

```powershell
Set-Location backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
Copy-Item .env.example .env
# Edit backend\.env: set DJANGO_DEBUG=True, FRONTEND_BASE_URL=http://localhost:5173,
# and a unique local DJANGO_SECRET_KEY.
# Comment out DATABASE_URL to use the local SQLite database.
pip install -r requirements.txt
python manage.py migrate
python manage.py seed_counties
python manage.py create_demo_users
python manage.py seed_demo_data
daphne -b 127.0.0.1 -p 8000 config.asgi:application
```

`create_demo_users` prints newly generated renter, landlord, and admin test credentials once. These passwords are random, local-only, and are not committed. Demo users can only be created with `DJANGO_DEBUG=True`. Demo properties are fake and labelled `DEMO`; they are not real listings.

In another terminal:

```powershell
Set-Location webapp
npm ci
npm run dev
```

Open the Vite URL (usually `http://localhost:5173`). The dev server proxies API calls and WebSockets to Django. Use the generated renter account to test browsing, favorites, bookings, profile, and messages; the landlord account to test listing CRUD; use admin to publish listings and approve bookings. You can also sign into Django Admin at `/admin/` after running `python manage.py createsuperuser`.

The local Vite server and `localhost` support browser PWA testing; production installation requires HTTPS. Browser alerts are opt-in and require an open session (background push delivery is not configured).

To run checks:

```powershell
Set-Location backend
python manage.py test apartments.tests apartments.tests_bookings apartments.tests_user_features accounts.tests --no-input
python manage.py makemigrations --check --dry-run

Set-Location ..\webapp
npm test
npm run build
npm audit --audit-level=moderate
```

## Production

Copy `.env.example` to the repository-root `.env`, set a unique URL-safe `POSTGRES_PASSWORD`, and set `DATABASE_URL` to `postgres://<user>:<same-password>@db:5432/<database>` (for example, generate the password with `python -c "import secrets; print(secrets.token_urlsafe(32))"`). Copy `backend/.env.example` to `backend/.env` and set a separate `DJANGO_SECRET_KEY`, real hostnames, and any production integrations. Do not commit either `.env`. Configure `VITE_API_BASE_URL` at build time only if the API is not same-origin. See `docs/SYSTEM_ARCHITECTURE.md` and `docs/Technical_Requirements.md`. Production Compose builds/serves the PWA alongside PostgreSQL, Redis, Django, and Celery. Put HTTPS/TLS termination and production security settings in front of the deployment.

## Data safety

Real listings must be verified and used with consent. Demo records are fictional and must never be treated as available rentals. Never commit database files, secrets, generated user passwords, media uploads, or build artifacts.
