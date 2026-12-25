# INSO Forge

Bilingual INSO preparation monorepo. The PostgreSQL schema starts empty: no lessons, problems, tickets, analytics, or other sample records are installed.

## Database setup

Prerequisites: an active Node.js LTS release (22 or newer), npm, and PostgreSQL 16 (or Docker Compose to run it locally).

```sh
npm ci
cp .env.example .env
# Replace SESSION_SECRET with a locally generated random value.
docker compose up -d postgres
npm run db:migrate
npm run db:seed:admin
```

If using an existing PostgreSQL server, create a dedicated database and set `DATABASE_URL` instead of starting the Compose service. The Compose database is for local development only. The seed command provisions only the configured `SUPER_ADMIN` account. With no `ADMIN_PASSWORD` in development, it prints the generated password once; run it in a private terminal. Rerunning it resets the matching admin's password and revokes prior sessions. It refuses to promote an existing non-admin account and requires an explicit password in production.

See `.env.example` for required deployment settings and optional storage, email, billing, and AI integration settings.
