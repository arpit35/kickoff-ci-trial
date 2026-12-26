# A new stack raises no alarm in its first quarter of an hour; then every panel shows numbers, seen in a real browser.
export QUIET=1
. .github/trial/watch.sh
docker compose logs --no-color grafana > "$KEPT/grafana.txt" 2>&1
wrong=$(grep -E "level=(error|warn|crit)" "$KEPT/grafana.txt"); echo "$wrong"
holds "Grafana has no error with its files" bash -c '! grep -E "provision" <<< "$0" | grep -E "level=error"' "$wrong"
expect 0 "the probe: no secret in the stores, no text lost" - node infra/observability/tests/probe.mjs
docker stats --no-stream --format 'table {{.Name}}\t{{.MemUsage}}\t{{.CPUPerc}}'
while [ $((SECONDS - STARTED)) -lt 960 ]; do sleep 10; done
rules
holds "no email in the first sixteen minutes" test -z "$(mails)"
holds "every rule is calm, and could be asked" bash -c "! grep -vE ' inactive ok ' <<< '$(rules)'"
docker stats --no-stream --format 'table {{.Name}}\t{{.MemUsage}}\t{{.CPUPerc}}'
# Now something to see: an error in the browser, and requests that fail for a minute.
kill $USERS; unset QUIET
node .github/trial/use.mjs > "$TEMP/use2.txt" 2>&1 &
sql -U migrator -d app -c "alter table habits rename to habits_away"; sleep 75
sql -U migrator -d app -c "alter table habits_away rename to habits"; sleep 90
expect 0 "every panel shows numbers" "0 queries without a number" node .github/trial/panels.mjs "$(value GRAFANA_ADMIN_PASSWORD)"
echo "== a trace, from the page's server to the database"
trace=$(curl -fsS -G http://localhost:3200/api/search --data-urlencode 'q={ resource.service.name = "api" && name =~ ".*habits.*" }' | jq -r '.traces[0].traceID')
curl -fsS "http://localhost:3200/api/v2/traces/$trace" | jq -c '.trace.resourceSpans[].scopeSpans[].spans[] | [.name, .kind, .status, [.attributes[]? | "\(.key)=\(.value | to_entries[0].value)"]]' | head -20
holds "a stack in a trace is whole" bash -c '! docker compose logs tempo | grep "attributes truncated"'
echo "== labels that Prometheus keeps of the API"; prom 'topk(3, http_server_request_duration_seconds_count)'; prom 'count by (__name__) ({service_name="api"})' | head
echo "== a warning in the log store"; curl -fsS -G http://localhost:3110/loki/api/v1/query_range --data-urlencode 'query={service_name="api"} | severity_text=~"(?i)(warn|error).*"' --data-urlencode limit=2 | jq -c '.data.result[0]' | cut -c1-900
mkdir "$TEMP/shot" && cp .github/trial/shot.mjs "$TEMP/shot/" && npm install --silent --prefix "$TEMP/shot" playwright > /dev/null && (cd "$TEMP/shot" && npx playwright install --with-deps chromium > /dev/null 2>&1; node shot.mjs "$(value GRAFANA_ADMIN_PASSWORD "$ROOT/.env")" "$KEPT")
cat "$TEMP/use.txt" | tail -2; tail -2 "$TEMP/use2.txt"
all_mails
end
