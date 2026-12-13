# Commands for development

## Backend (Django)
cd backend
python manage.py test apartments.tests apartments.tests_bookings accounts.tests --no-input

## Web app (React + TypeScript)
cd webapp
npm ci
npm test
npm run build