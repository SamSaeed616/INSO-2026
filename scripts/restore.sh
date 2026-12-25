#!/usr/bin/env bash
# Restore a trusted backup into a fresh database and empty uploads directory.
set +x
set -euo pipefail
umask 077

if [[ $# != 2 || $2 != --yes || ! -f $1 ]]; then
  printf 'Usage: %s BACKUP.tar.gz --yes (fresh database, empty uploads, API stopped)\n' "$0" >&2
  exit 2
fi
archive=$(realpath -- "$1")
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
mode=${BACKUP_UPLOADS:-compose}
case "$mode" in compose|host) ;; *) printf 'BACKUP_UPLOADS must be compose or host.\n' >&2; exit 2;; esac
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

# Stage and validate before touching either destination. Reject links, special
# files, absolute paths and traversal, even in the nested uploads archive.
python3 -I - "$archive" "$work" <<'PY'
import sys, tarfile
from pathlib import Path, PurePosixPath

archive, work = sys.argv[1], Path(sys.argv[2])
with tarfile.open(archive, 'r:gz') as outer:
    members = outer.getmembers()
    if len(members) != 2 or {m.name for m in members} != {'database.dump', 'uploads.tar'} or not all(m.isfile() for m in members):
        raise SystemExit('Invalid backup members')
    outer.extractall(work, filter='data')
with tarfile.open(work / 'uploads.tar', 'r:') as uploads:
    members = uploads.getmembers()
    for m in members:
        p = PurePosixPath(m.name)
        if p.is_absolute() or '..' in p.parts or not (m.isfile() or m.isdir()):
            raise SystemExit('Unsafe uploads archive member')
    uploads.extractall(work / 'uploads', filter='data')
PY

compose_uploads() {
  docker compose --profile prod run --rm -T --no-deps --entrypoint sh api -eu -c "$1"
}
if [[ $mode == host ]]; then
  mkdir -p storage/uploads && [[ ! -L storage/uploads ]] &&
    first=$(find storage/uploads -mindepth 1 -print -quit) && [[ -z $first ]]
else
  compose_uploads 'test -d /app/storage/uploads && first=$(find /app/storage/uploads -mindepth 1 -print -quit) && test -z "$first"'
fi || { printf 'Uploads destination must be empty and accessible.\n' >&2; exit 1; }

# Use a single transaction and never drop existing objects.
if ! (
  if [[ -n ${DATABASE_URL:-} ]]; then
    pg_restore --single-transaction --no-owner --no-privileges --dbname="$DATABASE_URL"
  else
    docker compose exec -T postgres sh -eu -c \
      'pg_restore --single-transaction --no-owner --no-privileges --username="$POSTGRES_USER" --dbname="$POSTGRES_DB"'
  fi
) < "$work/database.dump" 2>/dev/null; then
  printf 'Database restore failed; uploads were not restored. Check the target database and client version.\n' >&2
  exit 1
fi

if ! tar -C "$work/uploads" -cf - . | (
  if [[ $mode == host ]]; then
    tar -C storage/uploads --no-same-owner --no-same-permissions -xf -
  else
    compose_uploads 'tar -C /app/storage/uploads --no-same-owner --no-same-permissions -xf -'
  fi
); then
  printf 'Database restored, but uploads failed. Keep the API stopped and see docs/DEPLOY.md.\n' >&2
  exit 1
fi
printf 'Database and uploads restored. Verify both before restarting the API.\n'
