# A project of its own for the releases: a small server in several versions, with the module's own scripts.
. .github/trial/lib.sh
A="$TEMP/golive-try"
mkdir -p "$A/infra/docker" "$A/research/delivery/steps" "$A/app"
cp infra/docker/{common,init-env,compose-lint,stack,check-live,release,release-host}.mjs "$A/infra/docker/"
NODE_IMAGE=$(sed -n 's/^ARG NODE_IMAGE=//p' infra/docker/web.Dockerfile)
PG=$(sed -n 's/.*POSTGRES_IMAGE:-\([^}]*\)}.*/\1/p' compose.yaml | head -1)
cd "$A" || exit 2
cat > app/server.mjs <<'J'
// V=broken is never ready; V=late stops being ready after 10 s; V=slow needs 15 s; everything else is well.
import { createServer } from 'node:http'
const { V, SECRET } = process.env
const began = Date.now()
const age = () => Date.now() - began
const well = () => V !== 'broken' && !(V === 'late' && age() > 10_000) && !(V === 'slow' && age() < 15_000)
const server = createServer((request, response) => {
  if (request.url === '/readyz' && !well()) response.statusCode = 503
  response.end(request.url === '/secret' ? SECRET : V)
}).listen(3000)
console.log(`version ${V}`)
process.once('SIGTERM', () => server.close(() => process.exit(0)))
J
cat > app/Dockerfile <<J
FROM $NODE_IMAGE
ARG V=0
ENV V=\$V
COPY server.mjs /server.mjs
CMD ["node", "/server.mjs"]
J
cat > compose.yaml <<'J'
name: golive-try
x-app: &app
  image: golive-try-app:one
  build: { context: app, args: { V: one } }
  environment: { SECRET: '${SECRET:-first}' }
  healthcheck:
    test: [CMD, node, -e, "fetch('http://127.0.0.1:3000/readyz').then((r) => process.exit(r.ok ? 0 : 1), () => process.exit(1))"]
    interval: 2s
    timeout: 2s
    retries: 10
    start_period: 5s
    start_interval: 500ms
services:
  api: *app
  worker: *app
  web:
    <<: *app
    ports: ['127.0.0.1:18080:3000']
  migrate:
    <<: *app
    profiles: [job]
    command: [node, -e, "console.log('migrated')"]
  # Asks the service that stands beside itself ten times a second: the gap that people would notice.
  probe:
    image: golive-try-app:one
    pull_policy: never
    healthcheck: { disable: true }
    command:
      - node
      - -e
      - |
        setInterval(() => fetch('http://api:3000/', { headers: { connection: 'close' }, signal: AbortSignal.timeout(1000) })
          .then((r) => r.text()).then((v) => console.log('got ' + v), () => console.log('MISSED')), 100)
J
cat > research/delivery/steps/docker.ci.json <<'J'
{ "module": "docker",
  "stack": { "exists": "compose.yaml", "profiles": [], "apps": [] },
  "images": { "registry": "ghcr.io", "release": { "readySeconds": 60, "watchSeconds": 30, "backSeconds": 60 },
    "list": [
      { "name": "api", "dockerfile": "app/Dockerfile", "exists": "app/server.mjs", "changes": ["app/**"], "services": ["api", "worker"], "migrate": "migrate" },
      { "name": "web", "dockerfile": "app/Dockerfile", "exists": "app/server.mjs", "changes": ["app/**"] } ] } }
J
build() { for v in "$@"; do docker build -q -t "golive-try-app:$v" --build-arg "V=$v" app || exit 2; done; }
id() { docker image inspect --format '{{.Id}}' "golive-try-app:$1"; }
R="node infra/docker/release.mjs"
asks() { docker compose exec -T "$1" node -e "fetch('http://127.0.0.1:3000/$3').then((r) => r.text()).then((v) => { console.log(v); process.exit(v === '$2' ? 0 : 1) })"; }
runs() { asks "$1" "$2" ''; }
count() { docker compose ps --all --quiet "$1" | wc -l; }
one_each() { [ "$(count api)" -eq 1 ] && [ "$(count worker)" -eq 1 ]; }
