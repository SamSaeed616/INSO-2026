# Production deployment

## Prepare the host

1. Use Node 22, PostgreSQL 16 client tools, and Docker Compose 2.24.4+. Put
   nginx behind an HTTPS reverse proxy and use a fresh Compose project/DB volume.
2. Copy `.env.example` to an untracked `.env` and restrict it to mode `0600`.
   Set `NODE_ENV=production`, `PORT=8787`, and `APP_BASE_URL`, `API_BASE_URL`,
   and `ALLOWED_ORIGINS` to your public HTTPS origin (no trailing slash).
   Set `SESSION_SECRET` to an independently generated random secret (32+ chars).
   Set `POSTGRES_PASSWORD` to a strong random URL-safe password and `DATABASE_URL`
   to `postgres://inso:<that-password>@postgres:5432/inso`. Set `ADMIN_EMAIL`,
   `ADMIN_NAME`, and a unique strong `ADMIN_PASSWORD`. Set `STORAGE_DRIVER=local`
   and `STORAGE_LOCAL_DIR=/app/storage/uploads`. Configure optional adapters only
   as needed; this backup procedure does not cover S3.
3. The checked-in Compose file has development credentials and publishes ports.
   Create this **untracked** `compose.override.yaml` on the deployment host (or
   apply equivalent managed overrides). Do not expose the base file as-is:

   ```yaml
   services:
     postgres:
       environment:
         POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?set POSTGRES_PASSWORD}
       ports: !override ["127.0.0.1:5432:5432"]
     api:
       build:
         context: .
         dockerfile: services/api/Dockerfile
       environment:
         DATABASE_URL: ${DATABASE_URL:?set DATABASE_URL}
       ports: !reset []
     web:
       ports: !override ["127.0.0.1:8080:80"]
   ```

   Point the HTTPS proxy to `127.0.0.1:8080`, allowing 51 MiB request bodies.
   Changing `POSTGRES_PASSWORD` does not rotate passwords in existing volumes.
4. Place the release web artifact at `apps/inso_app/build/web`, built with
   `--dart-define=API_BASE_URL=https://your-public-host`; Compose does not build it.
5. From the repo root, run `docker compose --profile prod up -d --build`. Keep
   public traffic disabled until migration and health checks pass.
6. In a trusted host shell, export a secret-managed `DATABASE_URL` with
   `127.0.0.1` instead of `postgres` for the host CLI. Run `npm ci`, then
   `npm run db:migrate` and `npm run db:seed:admin` from the repo root. These
   commands need dev dependencies, intentionally absent from the runtime image.
   Unset the exported URL afterward and remove the bootstrap password from the
   deployment environment when no longer needed. Check `/api/health` over HTTPS.

## Publish content

1. Run `npm run content:new-pack -- <slug>`. Author real material under
   `content/packages/<slug>/` using the schemas in `content/_schema/`.
2. With a migrated authoring DB and writable local storage configured, run
   `npm run content:validate -- content/packages/<slug>` and fix all errors.
3. ZIP the pack contents with `manifest.json` at the archive root (max 50 MiB).
   Sign in to `/admin/import`, upload for dry-run validation, review the report,
   then import as draft or publish with an account authorized to do so.

## Backup and restore

- Stop API writes for a consistent DB/uploads pair. Run `scripts/backup.sh`;
  it keeps the newest 14 archives under `backups/`. Copy them to protected
  off-host storage and periodically test restore to an isolated environment.
- By default scripts use Compose Postgres and the API uploads volume. An
  exported `DATABASE_URL` selects host `pg_dump`/`pg_restore` instead; unset it
  for the Compose database. Set `BACKUP_UPLOADS=host` only for repo-relative
  `storage/uploads` instead of the Compose volume. Use the same mode on restore.
- With the API stopped, Postgres running, a fresh **unmigrated** target database,
  and empty uploads storage, run `scripts/restore.sh backups/<archive>.tar.gz
  --yes` (on one line). Restore needs Python 3.12+ and a trusted archive.
- Verify restored data before reopening traffic. If uploads fail after database
  restore, keep the API stopped and retry into fresh targets from the same archive.
