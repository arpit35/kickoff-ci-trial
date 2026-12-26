# One planted fault: its email comes, with the runbook in it, and no other; then one more when it is over.
what=$1
[ "$what" = sign-in ] && export NO_SIGN_IN=1
[ "$what" = full ] && export VALKEY_MAX_DATA=8mb
. .github/trial/watch.sh
runbook() { # <subject> <the runbook it has to name>
  id=$(curl -fsS "http://localhost:8025/api/v1/messages?limit=200" | jq -r "[.messages[] | select(.Subject | test(\"FIRING.*$1\"))][0].ID")
  holds "the email of $1 names its runbook" bash -c "curl -fsS http://localhost:8025/api/v1/message/$id | jq -r '.Text + .HTML' | grep -qF '$2'"
}
only() { # <pattern>: nothing but these
  local others; others=$(mails | grep -vE "$1")
  holds "no other alarm" test -z "$others"
  [ -z "$others" ] || echo "$others"
}
case $what in
  api)
    settled; docker compose --profile app stop api
    until_mail 6 'FIRING.*ServiceDown'; mails
    runbook ServiceDown docs/runbooks/service-down.md#servicedown
    holds "it names the part" bash -c "$(declare -f mails); mails | grep -q api"
    docker compose --profile app start api
    until_mail 5 'RESOLVED.*ServiceDown'
    only 'ServiceDown' ;;
  postgres)
    settled; docker compose --profile core stop postgres
    until_mail 6 'FIRING.*ServiceDown'; sleep 240; mails; rules
    runbook ServiceDown docs/runbooks/service-down.md#servicedown
    docker compose --profile core start postgres
    until_mail 8 'RESOLVED.*ServiceDown'; sleep 420; mails; rules
    holds "at the end nothing is wrong any more" bash -c "! grep -E 'firing|pending' <<< '$(rules)'"
    expect 0 "the page works again without a restart" items curl -fsS http://localhost:8080/api/v1/habits
    expect 0 "sign-in too" "signs in" node infra/docker/keycloak/sign-in-check.mjs
    only 'ServiceDown|ServerErrorsHigh' ;;
  alloy)
    settled; docker compose --profile observability stop alloy
    until_mail 9 'FIRING.*TelemetrySilent'
    runbook TelemetrySilent docs/runbooks/service-down.md#telemetrysilent
    docker compose --profile observability up -d alloy
    until_mail 6 'RESOLVED.*TelemetrySilent'; sleep 300
    only 'TelemetrySilent' ;;
  full)
    docker compose exec -T valkey valkey-cli eval 'local i = 0; while true do local used = tonumber(string.match(redis.call("info", "memory"), "used_memory:(%d+)")); if used > 7000000 then return {i, used} end; for n = 1, 200 do i = i + 1; redis.call("set", "job:" .. i, string.rep("x", 1000)) end end' 0
    prom 'max(redis_memory_used_bytes / (redis_memory_max_bytes > 0))'
    now=$(sql -U postgres -c 'select count(*) from pg_stat_activity where datname is not null')
    echo 'select pg_sleep(3000);' | docker compose exec -T postgres sh -c 'cat > /tmp/sleep.sql'
    docker compose exec -T -d postgres pgbench -U postgres -n -c $((88 - now)) -j 4 -T 2400 -f /tmp/sleep.sql postgres
    sleep 60; prom 'sum(pg_stat_database_numbackends) / max(pg_settings_max_connections)'; prom 'max(redis_memory_used_bytes / (redis_memory_max_bytes > 0))'
    until_mail 14 'FIRING.*DatabaseConnectionsHigh'; runbook DatabaseConnectionsHigh docs/runbooks/database.md#databaseconnectionshigh
    until_mail 14 'FIRING.*CacheMemoryHigh'; runbook CacheMemoryHigh docs/runbooks/database.md#cachememoryhigh
    expect 0 "the product goes on meanwhile" items curl -fsS http://localhost:8080/api/v1/habits
    sql -U postgres -c "select count(pg_terminate_backend(pid)) from pg_stat_activity where query like '%pg_sleep(3000)%' and pid <> pg_backend_pid()"; docker compose exec -T valkey valkey-cli flushall
    until_mail 6 'RESOLVED.*DatabaseConnectionsHigh'; until_mail 6 'RESOLVED.*CacheMemoryHigh'
    only 'DatabaseConnectionsHigh|CacheMemoryHigh' ;;
  sign-in)
    sleep 60
    timeout 660 node .github/trial/wrong.mjs & TRIES=$!
    until_mail 10 'FIRING.*SignInFailuresSpike'; prom 'sum by (error) (rate(keycloak_user_events_total{event="login"}[5m]))'
    runbook SignInFailuresSpike docs/runbooks/sign-in-failures.md
    kill $TRIES
    until_mail 9 'RESOLVED.*SignInFailuresSpike'
    only 'SignInFailuresSpike' ;;
  answers)
    sleep 60
    # Somebody holds a table for three seconds out of four: some requests wait, some are given up after two.
    (for _ in $(seq 1 260); do echo "begin; lock table habits; select pg_sleep(3); commit; select pg_sleep(1);"; done) | compose exec -T postgres psql -U migrator -d app > /dev/null & HOLDS=$!
    sleep 120; prom 'histogram_quantile(0.95, sum by (service_name, le) (rate(http_server_request_duration_seconds_bucket[5m])))'
    prom 'sum by (http_route, http_response_status_code) (rate(http_server_request_duration_seconds_count[5m]))'
    until_mail 9 'FIRING.*ServerErrorsHigh'; runbook ServerErrorsHigh docs/runbooks/service-down.md#servererrorshigh
    until_mail 14 'FIRING.*SlowAnswers'; runbook SlowAnswers docs/runbooks/service-down.md#slowanswers
    kill $HOLDS; compose exec -T postgres psql -U postgres -c "select pg_terminate_backend(pid) from pg_stat_activity where usename = 'migrator'" > /dev/null
    until_mail 9 'RESOLVED.*ServerErrorsHigh'; until_mail 9 'RESOLVED.*SlowAnswers'
    only 'ServerErrorsHigh|SlowAnswers' ;;
esac
rules
tail -1 "$TEMP/use.txt"
all_mails
end
