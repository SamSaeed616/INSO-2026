#!/usr/bin/env bash
set +x
set -euo pipefail
umask 077
export LC_ALL=C
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

mode=${BACKUP_UPLOADS:-compose}
case "$mode" in compose|host) ;; *) printf 'BACKUP_UPLOADS must be compose or host.\n' >&2; exit 2;; esac
mkdir -p backups
# Keep database and upload data out of git, even if the repo has no ignore rule.
if [[ ! -e backups/.gitignore ]]; then
  (set -o noclobber; printf '*\n' > backups/.gitignore) || exit 1
fi
work=$(mktemp -d backups/.backup.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
stamp=$(date -u +%Y%m%dT%H%M%SZ)
archive=backups/backup-$stamp.tar.gz

if ! (
  if [[ -n ${DATABASE_URL:-} ]]; then
    pg_dump --format=custom --dbname="$DATABASE_URL"
  else
    docker compose exec -T postgres sh -eu -c \
      'pg_dump --format=custom --username="$POSTGRES_USER" --dbname="$POSTGRES_DB"'
  fi
) > "$work/database.dump" 2>/dev/null; then
  printf 'Database dump failed. Check connectivity and PostgreSQL client configuration.\n' >&2
  exit 1
fi

if ! (
  if [[ $mode == host ]]; then
    tar -C storage/uploads -cf - .
  else
    docker compose --profile prod run --rm -T --no-deps --entrypoint tar api \
      -C /app/storage/uploads -cf - .
  fi
) > "$work/uploads.tar" 2>/dev/null; then
  printf 'Uploads archive failed. Check storage and Compose configuration.\n' >&2
  exit 1
fi

tar -C "$work" -czf "$work/backup.tar.gz" database.dump uploads.tar
ln -- "$work/backup.tar.gz" "$archive"
shopt -s nullglob
archives=(backups/backup-[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]T[0-9][0-9][0-9][0-9][0-9][0-9]Z.tar.gz)
for ((i=0; i<${#archives[@]}-14; i++)); do
  rm -- "${archives[i]}"
done
printf 'Created %s\n' "$archive"
