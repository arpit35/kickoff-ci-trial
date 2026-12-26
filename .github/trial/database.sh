# The database's roles, then backup and restore, each promise and each refusal.
. .github/trial/lib.sh
node infra/docker/init-env.mjs
expect 0 "core, auth and backup get healthy" - docker compose --profile core --profile auth --profile backup up -d --wait --wait-timeout 600
expect 0 "the migrator makes tables" - sql -U migrator -d app -c "
  create table alembic_version (version_num text not null); insert into alembic_version values ('0001');
  create table notes (id int generated always as identity primary key, owner int not null, body text not null);
  insert into notes (owner, body) select n % 7, repeat(md5(n::text), 40) from generate_series(1, 60000) n;
  alter table notes enable row level security; alter table notes force row level security;
  create policy mine on notes using (owner = 1);"
expect 0 "the app reads and writes rows, its own only" 8572 sql -U app -d app -c "insert into notes (owner, body) values (1, 'x')" -c "delete from notes where body = 'x'" -c "select count(*) from notes"
expect 1 "the app cannot change a table" "must be owner" sql -U app -d app -c "alter table notes add column more int"
expect 0 "backup sees every row behind row-level security" 60000 sql -U backup -d app -c "select count(*) from notes"
expect 1 "backup cannot write" "read-only" sql -U backup -d app -c "insert into notes (owner, body) values (1, 'x')"
expect 1 "backup cannot write when it asks for it" "permission denied" sql -U backup -d app -c "set default_transaction_read_only = off" -c "begin read write; insert into notes (owner, body) values (1, 'x')"
expect 0 "monitor sees the costs of statements" - sql -U monitor -d app -c "select count(*) from pg_stat_statements"
expect 1 "monitor sees no row" "permission denied" sql -U monitor -d app -c "select * from notes"
sql -U app -d app -c "select pg_sleep(0.6)" > /dev/null
expect 0 "a slow statement is in the log" "pg_sleep" compose logs --tail 200 postgres

B=infra/docker/backup
expect 1 "without a bucket the backup says how to make one" "--make-bucket" node $B/backup.mjs
expect 0 "a backup of both databases" "is whole" node $B/backup.mjs --make-bucket
expect 0 "the check is content" "good, 1 whole copies" node $B/backup.mjs --check
no_key() { sed 's/^BACKUP_ENCRYPTION_KEY=.*/BACKUP_ENCRYPTION_KEY=/' .env > "$TEMP/env"; mv .env "$TEMP/env.away"; cp "$TEMP/env" .env; "$@"; local got=$?; mv "$TEMP/env.away" .env; return $got; }
expect 0 "the check needs no key to the copies" "good, 1 whole copies" no_key node $B/backup.mjs --check
expect 1 "a backup without a key is refused" "BACKUP_ENCRYPTION_KEY" no_key node $B/backup.mjs
expect 0 "the copy comes back into a throwaway database" "everything came back" node $B/restore.mjs --test
expect 0 "nothing of the throwaway is left" - bash -c '[ -z "$(docker ps -aq --filter name=restore-test-)$(docker volume ls -q --filter name=restore-test-)" ]'
expect 1 "nothing is restored over data" "is not empty" node $B/restore.mjs --into-new-server
expect 1 "another key reads nothing" - env BACKUP_ENCRYPTION_KEY="$(printf 'ab%.0s' {1..32})" node $B/restore.mjs --test
expect 1 "the product's own key is refused" "the key of the product's own storage" env BACKUP_STORAGE_ACCESS_KEY_ID="$(value STORAGE_ACCESS_KEY_ID)" node $B/backup.mjs --check
printf '%s' "$(value BACKUP_ENCRYPTION_KEY)" > "$TEMP/key.txt"
expect 0 "a key from a file opens a copy (runbook, \"The key\")" "everything came back" no_key env BACKUP_ENCRYPTION_KEY_FILE="$TEMP/key.txt" node $B/restore.mjs --test
# What a scheduler ends in the middle leaves nothing behind.
node $B/restore.mjs --test > "$TEMP/stopped.txt" 2>&1 & pid=$!
until [ -n "$(docker ps -q --filter name=restore-test-)" ] || ! kill -0 $pid 2> /dev/null; do sleep 0.3; done
kill -TERM $pid; wait $pid; got=$?
cat "$TEMP/stopped.txt"
note "INFO a restore test ended by SIGTERM: exit $got"
holds "and it clears up behind itself" bash -c '[ -z "$(docker ps -aq --filter name=restore-test-)$(docker volume ls -q --filter name=restore-test-)" ]'
end
