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

## Run the current implementation

Start the API from the repo root:

```sh
npm run api:dev
curl --fail http://localhost:8787/api/health
```

In a second terminal, start the Flutter shell using Flutter stable with Dart 3.11.4 or newer:

```sh
cd apps/inso_app
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 8080
```

The Flutter UI currently provides the bilingual shell and landing page, not a login form or student/admin workspace. The authentication and content import workflows are available through the API and CLI. To change the Flutter API origin, pass `--dart-define=API_BASE_URL=https://your-api.example` at build time.

| Configuration | Variables |
| --- | --- |
| Required API settings | `DATABASE_URL`, `SESSION_SECRET`, `APP_BASE_URL`, `API_BASE_URL`, `ALLOWED_ORIGINS`, `NODE_ENV`, `PORT` |
| Admin bootstrap | `ADMIN_EMAIL`, `ADMIN_NAME`; `ADMIN_PASSWORD` is required in production |
| Optional integrations | AI, storage, email, and billing variables are documented in `.env.example`. A configured adapter does not imply its full product workflow is implemented. |

## Content packs

```sh
npm run content:new-pack -- your-pack
npm run content:validate -- content/packages/your-pack
npm run content:sync -- content/packages/your-pack
```

Follow [the authoring guide](content/AI_CONTENT_GUIDE.md) before importing. Use `--publish` only after review. Validation reads the database for reference and diff checks but does not write import records or content.

## Verification and static hosting

```sh
npm run typecheck
npm run lint
npm test
npm run api:build
npm run flutter:analyze
npm run flutter:test
npm run flutter:build:web
```

The Flutter release build goes to `apps/inso_app/build/web`. Use `nginx/default.conf.example` as a reference for SPA fallback and `/api/` proxying. For a same-origin build, pass an empty `API_BASE_URL` at build time so Dio uses relative request URLs. Serve the app at the domain root, preserve the packaged CanvasKit and Drift Web assets, and terminate TLS in front of the example HTTP listener. The optional Compose production profile is not a verified deployment.
