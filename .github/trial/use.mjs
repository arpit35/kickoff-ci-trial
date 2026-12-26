// People who use the product: the page, its data, now and then a page that is not there, and what a browser sends.
import { spawn } from 'node:child_process'
const page = 'http://localhost:8080'
const count = {}
const ask = (path) =>
  fetch(page + path, { signal: AbortSignal.timeout(8000) }).then(
    async (r) => (await r.arrayBuffer(), (count[`${path} ${r.status}`] = (count[`${path} ${r.status}`] ?? 0) + 1)),
    (e) => (count[`${path} ${e.name}`] = (count[`${path} ${e.name}`] ?? 0) + 1),
  )
setInterval(() => ask('/api/v1/habits'), 250)
setInterval(() => ask('/'), 2000)
setInterval(() => ask('/api/v1/nothing-here'), 20_000)
// As the Faro SDK sends it.
const now = () => new Date().toISOString()
setInterval(() => {
  const body = {
    meta: { app: { name: 'web' }, view: { name: 'habits' }, page: { url: `${page}/habits` }, session: { id: 'try' } },
    measurements: [
      { type: 'web-vitals', values: { lcp: 900 + Math.random() * 400 }, timestamp: now() },
      { type: 'web-vitals', values: { inp: 40 + Math.random() * 60 }, timestamp: now() },
    ],
    ...(process.env.QUIET
      ? {}
      : { exceptions: [{ type: 'TypeError', value: 'x is not a function', timestamp: now() }] }),
  }
  fetch('http://localhost:12347/collect', {
    method: 'POST',
    headers: { 'content-type': 'application/json', origin: page },
    body: JSON.stringify(body),
  }).then(
    (r) => (count[`collect ${r.status}`] = (count[`collect ${r.status}`] ?? 0) + 1),
    () => {},
  )
}, 5000)
// What a real product's server says: its own lines, as OpenTelemetry's logging handler sends them.
const line = (severityNumber, severityText, text) => ({
  timeUnixNano: `${Date.now()}000000`,
  severityNumber,
  severityText,
  body: { stringValue: text },
})
setInterval(() => {
  const logRecords = [
    line(9, 'INFO', 'a habit was read'),
    ...(process.env.QUIET
      ? []
      : [line(13, 'WARN', 'the reminder is late'), line(17, 'ERROR', 'the reminder was not sent')]),
  ]
  const body = {
    resourceLogs: [
      {
        resource: { attributes: [{ key: 'service.name', value: { stringValue: 'api' } }] },
        scopeLogs: [{ logRecords }],
      },
    ],
  }
  fetch('http://localhost:4318/v1/logs', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(body),
  }).then(
    (r) => (count[`logs ${r.status}`] = (count[`logs ${r.status}`] ?? 0) + 1),
    () => {},
  )
}, 5000)
// One person signs in each minute, after a mistyped password.
if (!process.env.NO_SIGN_IN)
  setInterval(() => spawn(process.execPath, ['infra/docker/keycloak/sign-in-check.mjs'], { stdio: 'ignore' }), 60_000)
setInterval(() => console.log(now(), JSON.stringify(count)), 30_000)
