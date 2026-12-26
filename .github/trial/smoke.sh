# stack-smoke.mjs against three small servers: one that keeps its promises and two that do not.
. .github/trial/lib.sh
node infra/docker/init-env.mjs
mkdir try
NODE_IMAGE=$(sed -n 's/^ARG NODE_IMAGE=//p' infra/docker/web.Dockerfile)
cat > try/server.mjs <<'J'
// V=strict calls itself unready without its cache; V=deaf does not hear the stop signal; everything else is right.
import { createServer } from 'node:http'
import { connect } from 'node:net'
const { V } = process.env
const answers = (host, port) => new Promise((resolve) => {
  const socket = connect({ host, port, timeout: 1000 }, () => { socket.destroy(); resolve(true) })
  for (const end of ['error', 'timeout']) socket.on(end, () => { socket.destroy(); resolve(false) })
})
const server = createServer(async (request, response) => {
  if (request.url === '/livez') return response.end('{}')
  const [database, cache] = await Promise.all([answers('postgres', 5432), answers('valkey', 6379)])
  const isReady = database && (cache || V !== 'strict')
  response.statusCode = isReady ? 200 : 503
  response.end(JSON.stringify({ status: isReady ? (cache ? 'ready' : 'degraded') : 'unready' }))
}).listen(8000)
process.on('SIGTERM', () => V === 'deaf' || server.close(() => process.exit(0)))
J
cat > compose.override.yaml <<J
services:
  migrate: { image: '$NODE_IMAGE', build: !reset null, command: [node, -e, ''] }
  api:
    image: '$NODE_IMAGE'
    build: !reset null
    command: [node, /try/server.mjs]
    stop_grace_period: 5s
    # Docker looks for a name that is gone elsewhere too, for seconds, and Node asks for four names at a time.
    environment: { V: '\${V:-good}', UV_THREADPOOL_SIZE: 64 }
    volumes: ['./try:/try:ro']
    healthcheck: { test: [CMD, node, -e, "fetch('http://127.0.0.1:8000/readyz').then((r) => process.exit(r.ok ? 0 : 1), () => process.exit(1))"] }
J
up() { V=$1 docker compose --profile app up -d --wait --wait-timeout 300 api; }
up good; expect 0 "an API that keeps its promises" "api ends cleanly" env V=good node infra/docker/stack-smoke.mjs
up strict; expect 1 "an API that is unready without its cache is found" "it said 503" env V=strict node infra/docker/stack-smoke.mjs
up deaf; expect 1 "an API that has to be killed is found" "ended with 137" env V=deaf node infra/docker/stack-smoke.mjs
expect 0 "everything runs again afterwards" - bash -c '[ "$(docker compose --profile "*" ps --status running --services | grep -cE "^(api|postgres|valkey)$")" = 3 ]'
end
