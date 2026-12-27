# Observability: the programs read the files of this project and of a new one, and Grafana takes every alert.
. .github/trial/lib.sh
skill
look() {
  expect 0 "$1: Alloy and Prometheus read the files" - node infra/observability/check.mjs --images
  node infra/docker/init-env.mjs
  docker compose --profile observability up --detach --wait --wait-timeout 300
  docker compose --profile '*' ps --all
  node "$ROOT/.github/trial/grafana.mjs" /api/v1/provisioning/alert-rules > "$KEPT/rules-$2.json"
  jq -r '.[].title' "$KEPT/rules-$2.json"
  local want got
  want=$(cat infra/observability/grafana/provisioning/alerting/*.yaml | grep -vE 'uid: local-mail' | grep -cE '^ *- uid: ')
  got=$(jq length "$KEPT/rules-$2.json")
  note "$1: $want alerts in the files, $got in Grafana"
  holds "$1: Grafana has every alert of the files" test "$want" -gt 0 -a "$want" = "$got"
  holds "$1: the alert about sign-in is there: $3" test "$3" = "$([ -e infra/observability/grafana/provisioning/alerting/sign-in.yaml ] && echo yes || echo no)"
  docker compose --profile '*' down --volumes
}
look "this project" own yes
variant "$TEMP/all" - docker,github,observability,backend-python,frontend-react
sed -i -E -e 's/^# (include:)/\1/' -e 's/^# (  - path: infra)/\1/' compose.yaml
look "a new project" new yes
cd "$ROOT"
variant "$TEMP/bare" '[]' docker,github,observability
sed -i -E -e 's/^# (include:)/\1/' -e 's/^# (  - path: infra)/\1/' compose.yaml
look "a new project without sign-in" bare no
end
