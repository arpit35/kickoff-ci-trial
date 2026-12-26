# Every command of database.md and secrets-and-keys.md once, while somebody asks the API five times a second.
. .github/trial/lib.sh
node infra/docker/init-env.mjs
expect 0 "the whole stack, with the collector" - docker compose --profile core --profile auth --profile app --profile observability up -d --build --wait --wait-timeout 900
monitor() { sql -U monitor -d app "$@"; }
# ---- Every SQL block of database.md that needs nothing filled in, as the role that can change nothing.
node -e "
const text = require('node:fs').readFileSync('docs/runbooks/database.md', 'utf8')
const blocks = [...text.matchAll(/^ *\x60\x60\x60sql\n([^]*?)\x60\x60\x60/gm)].map(([, sql]) => sql.trim())
console.log(blocks.length + ' blocks')
blocks.filter((sql) => !sql.includes('<')).forEach((sql, i) => require('node:fs').writeFileSync(process.argv[1] + '/block-' + i + '.sql', sql))
" "$TEMP"
for file in "$TEMP"/block-*.sql; do
  expect 0 "database.md: $(head -c 60 "$file" | tr '\n' ' ')" - compose exec -T postgres psql -v ON_ERROR_STOP=1 -U monitor -d app -c "$(cat "$file")"
done
# ---- A statement blocks the others.
compose exec -T postgres psql -U migrator -d app > /dev/null 2>&1 <<< "begin; lock table habits; select 1; \! sleep 60" &
sleep 2
compose exec -T postgres psql -U postgres -d app -c "select count(*) from habits" > "$TEMP/waits.txt" 2>&1 &
sleep 2
waits=$(monitor -c "select pid, pg_blocking_pids(pid) as waits_for, now() - query_start as since, left(query, 100) as query
   from pg_stat_activity where cardinality(pg_blocking_pids(pid)) > 0 order by since desc;")
echo "$waits"
pid=$(sed -n 's/.*{\([0-9]*\)}.*/\1/p' <<<"$waits" | head -1)
holds "it names who waits and for whom" test -n "$pid"
expect 0 "who is at the end does nothing at all" "idle in transaction" monitor -c "select pid, usename, application_name, state, now() - xact_start as open_for, left(query, 100) as query from pg_stat_activity where pid = $pid;"
expect 0 "the gentle end" t sql -U postgres -d app -c "select pg_cancel_backend($pid);"
sleep 1; note "INFO after pg_cancel_backend the other one $(grep -q '^ *count' "$TEMP/waits.txt" && echo 'goes on' || echo 'still waits')"
expect 0 "the end of the connection" t sql -U postgres -d app -c "select pg_terminate_backend($pid);"
sleep 1; holds "then the other one goes on" grep -q 'count' "$TEMP/waits.txt"
expect 1 "monitor may not end anybody" "permission denied" monitor -c "select pg_cancel_backend((select pid from pg_stat_activity where usename = 'app' limit 1))"
expect 0 "slow statements: explain" "Execution Time" sql -U postgres -d app -c "explain (analyze, buffers) select * from habits"
expect 0 "an index without waiting" - sql -U migrator -d app -c "create index concurrently habits_title on habits (title)"
expect 0 "the disk" - docker compose exec -T postgres df -h /var/lib/postgresql
expect 0 "Docker's own share" - docker system df
expect 0 "the images by digest" DIGEST docker image ls --digests
expect 0 "the cache: its keys" "Keyspace" docker compose exec -T valkey valkey-cli info keyspace
expect 0 "the cache: the largest ones" - docker compose exec -T valkey valkey-cli --bigkeys

# ---- Somebody uses the product: ten times a second through the page's address, database included.
node -e "
setInterval(() => fetch('http://localhost:8000/v1/habits', { signal: AbortSignal.timeout(2000) })
  .then((r) => console.log(Date.now(), r.status), (e) => console.log(Date.now(), e.cause?.code ?? e.name)), 100)
" > "$TEMP/asked.txt" & ASKS=$!
gap() { # <what> : how long nobody got an answer since the last call
  awk -v from="${mark:-0}" -v what="$1" '$1 >= from { n++; if ($2 != 200) { bad++; if (!first) first = $1; last = $1 } } END { printf "INFO %s: %d asked, %d without an answer, over %.1f s\n", what, n, bad, (last - first) / 1000 }' "$TEMP/asked.txt" | tee -a "$RESULTS"
  mark=$(date +%s%3N)
}
word() { openssl rand -hex 24; }
store() { sed -i "s#^$1=.*#$1=$2#" .env; }
api_id() { docker inspect --format '{{.Image}}' "$(docker compose ps --quiet api)"; }
again() { node infra/docker/release.mjs release --again --local --image "api=$(api_id)"; }
ready() { curl -fsS http://localhost:8000/readyz; }
sleep 5; gap "before"
# ---- A database role
new=$(word)
printf 'alter role app password '"'%s'"';\n' "$new" | compose exec -T postgres psql -v ON_ERROR_STOP=1 -U postgres -d app
sleep 3; gap "the role has another password, the release has not come"
store APP_DB_PASSWORD "$new"
expect 0 "a database role: release at once" "released" again
expect 0 "the API is ready with the new password" '"ready"' ready
gap "the release with the new password of the role"
# ---- Without the gap: a second role
second=$(word)
printf 'create role app_b login password '"'%s'"' in role app;\n' "$second" | compose exec -T postgres psql -v ON_ERROR_STOP=1 -U postgres -d app
expect 0 "a second role reads and writes what the first one may" - compose exec -T -e PGPASSWORD="$second" postgres psql -v ON_ERROR_STOP=1 -h 127.0.0.1 -U app_b -d app -c "insert into habits (title) values ('by app_b')" -c "select count(*) from habits"
expect 1 "and cannot change a table either" "must be owner" compose exec -T -e PGPASSWORD="$second" postgres psql -v ON_ERROR_STOP=1 -h 127.0.0.1 -U app_b -d app -c "alter table habits add column x int"
echo "limits of app_b before they are set again: $(compose exec -T -e PGPASSWORD="$second" postgres psql -At -h 127.0.0.1 -U app_b -d app -c 'show statement_timeout')"
# ---- The cache
new=$(word); old=$(value VALKEY_PASSWORD)
gap "the second role"
expect 0 "the cache: a second password, typed into valkey-cli" OK bash -c "echo 'acl setuser default >$new' | docker compose exec -T valkey valkey-cli"
expect 0 "the old one still opens it" PONG docker compose exec -T -e REDISCLI_AUTH="$old" valkey valkey-cli ping
expect 0 "the new one too" PONG docker compose exec -T -e REDISCLI_AUTH="$new" valkey valkey-cli ping
docker compose exec -T valkey valkey-cli set keeps "this job" > /dev/null
store VALKEY_PASSWORD "$new"
expect 0 "the cache: release" "released" again
expect 0 "the API is ready, not degraded" '"ready"' ready
gap "the release with the new password of the cache"
expect 0 "the cache starts again, and the collector with it" - docker compose --profile observability up -d --wait valkey alloy
sleep 3
holds "the cache is healthy" bash -c 'docker compose ps valkey | grep -q "(healthy)"'
expect 1 "the old password is worth nothing now" "" docker compose exec -T -e REDISCLI_AUTH="$old" valkey valkey-cli -e ping
expect 0 "its jobs are still there" "this job" docker compose exec -T valkey valkey-cli get keeps
expect 0 "the API is ready, not degraded" '"ready"' ready
gap "the restart of the cache"
# ---- Signing keys
expect 0 "sign-in before" "signs in" node infra/docker/keycloak/sign-in-check.mjs
cat > "$TEMP/keys.mjs" <<'J'
// What the console does under Realm settings, Keys: a new pair with a higher priority, then the old one off.
const at = 'http://localhost:8180'
const ask = async (path, options = {}) => {
  const answer = await fetch(at + path, options)
  if (!answer.ok) throw new Error(`${path}: ${answer.status} ${await answer.text()}`)
  return answer.headers.get('content-type')?.includes('json') ? answer.json() : answer
}
const { access_token: token } = await ask('/realms/master/protocol/openid-connect/token', { method: 'POST',
  body: new URLSearchParams({ grant_type: 'password', client_id: 'admin-cli', username: 'admin', password: process.env.ADMIN }) })
const admin = (path, method = 'GET', body) => ask(`/admin/realms/app${path}`, { method, headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' }, body: body && JSON.stringify(body) })
const published = async () => (await ask('/realms/app/protocol/openid-connect/certs')).keys.filter(({ use }) => use === 'sig').map(({ kid }) => kid)
const before = await published()
const { id } = await admin('')
const old = (await admin('/components?type=org.keycloak.keys.KeyProvider')).filter(({ providerId }) => providerId === 'rsa-generated')
await admin('/components', 'POST', { name: 'rsa-new', providerId: 'rsa-generated', providerType: 'org.keycloak.keys.KeyProvider', parentId: id, config: { priority: ['200'], enabled: ['true'], active: ['true'], algorithm: ['RS256'] } })
const both = await published()
const active = (await admin('/keys')).active.RS256
console.log('published before', before.length, 'now', both.length, 'the new one signs:', !before.includes(active), 'the old one is still published:', before.every((kid) => both.includes(kid)))
if (before.includes(active) || !before.every((kid) => both.includes(kid))) process.exit(1)
if (process.argv[2] === 'off') for (const one of old) await admin(`/components/${one.id}`, 'PUT', { ...one, config: { ...one.config, enabled: ['false'], active: ['false'] } })
console.log('after it is off:', (await published()).length)
J
expect 0 "a second signing key takes over, and the old one stays valid" "the new one signs: true the old one is still published: true" env ADMIN="$(value KEYCLOAK_ADMIN_PASSWORD)" node "$TEMP/keys.mjs" off
expect 0 "sign-in with the new key" "signs in" node infra/docker/keycloak/sign-in-check.mjs
kill $ASKS
expect 0 "sign-in-failures.md: the reasons, counted" "invalid_user_credentials" bash -c "docker compose logs keycloak --since 30m | grep LOGIN_ERROR | grep -o 'error=\"[^\"]*\"' | sort | uniq -c"
expect 0 "service-down.md: the memory limit" false docker inspect --format '{{.State.OOMKilled}}' "$(docker compose ps --quiet api)"
expect 0 "the clocks" UTC docker compose exec -T api date -u
end
