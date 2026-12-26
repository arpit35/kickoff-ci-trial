# The whole stack with its collector and Grafana, an API that really sends telemetry, and people who use it.
. .github/trial/lib.sh
node infra/docker/init-env.mjs
printf 'OTEL_SDK_DISABLED=false\nWEB_TELEMETRY_URL=http://localhost:12347/collect\n' >> .env
docker compose --profile app build --quiet api || exit 2
docker build --quiet --file .github/trial/otel.Dockerfile --build-arg "PYTHON_IMAGE=$(sed -n 's/^ARG PYTHON_IMAGE=//p' infra/docker/api.Dockerfile)" --tag try-api . || exit 2
cat > compose.override.yaml <<'J'
services:
  api:
    image: try-api
    build: !reset null
    environment:
      OTEL_SERVICE_NAME: api
      OTEL_PYTHON_LOG_CORRELATION: 'true'
      OTEL_PYTHON_LOGGING_AUTO_INSTRUMENTATION_ENABLED: 'true'
      OTEL_METRIC_EXPORT_INTERVAL: '15000'
J
STARTED=$SECONDS
docker compose --profile core --profile auth --profile app --profile observability up --detach --wait --wait-timeout 900 || { note "FAIL the stack starts"; end; exit 1; }
note "PASS the stack starts"
node .github/trial/use.mjs > "$TEMP/use.txt" 2>&1 &
USERS=$!
mails() { curl -fsS "http://localhost:8025/api/v1/messages?limit=200" | jq -r '.messages[] | "\(.Created) \(.Subject)"' | sort; }
prom() { curl -fsS -G http://localhost:9090/api/v1/query --data-urlencode "query=$1" | jq -r '.data.result[] | "\(.metric | del(.__name__) | tostring) \(.value[1])"'; }
# until_mail <minutes> <pattern of the subject>: how long it took, or a failure
until_mail() {
  local from=$SECONDS
  until mails | grep -Eq "$2"; do
    if [ $((SECONDS - from)) -ge $(($1 * 60)) ]; then note "FAIL no email \"$2\" within $1 minutes"; mails; rules; return 1; fi
    sleep 5
  done
  note "PASS the email \"$2\" came after $((SECONDS - from)) s"
}
grafana() { curl -fsS -u "admin:$(value GRAFANA_ADMIN_PASSWORD)" "http://localhost:3000$1"; }
rules() { grafana /api/prometheus/grafana/api/v1/rules | jq -r '.data.groups[].rules[] | "\(.name) \(.state) \(.health) \(.lastError // "")"'; }
# The collector has to look for nine minutes before ServiceDown can fire.
settled() { until [ "$(prom 'count_over_time(up{job="integrations/self"}[10m])' | awk '{ print $NF }')" -ge 36 ] 2> /dev/null; do sleep 10; done; }
all_mails() { echo "== every email"; mails | tee "$KEPT/mails.txt"; for id in $(curl -fsS "http://localhost:8025/api/v1/messages?limit=200" | jq -r '.messages[].ID'); do curl -fsS "http://localhost:8025/api/v1/message/$id" | jq -r '.Subject, .Text' >> "$KEPT/mails-in-full.txt"; done; }
