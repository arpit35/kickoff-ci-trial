// Asks Grafana for every query of every dashboard, as its pages do, and names those without a number.
const [password, keep] = process.argv.slice(2)
const headers = {
  authorization: `Basic ${Buffer.from(`admin:${password}`).toString('base64')}`,
  'content-type': 'application/json',
}
const get = async (path, body) => {
  const answer = await fetch(`http://localhost:3000${path}`, {
    headers,
    ...(body && { method: 'POST', body: JSON.stringify(body) }),
  })
  const text = await answer.text()
  if (!answer.ok) throw new Error(`${path}: ${answer.status} ${text.slice(0, 300)}`)
  return JSON.parse(text)
}
let empty = 0
for (const uid of ['services', 'infrastructure']) {
  const { dashboard } = await get(`/api/dashboards/uid/${uid}`)
  const panels = dashboard.panels.flatMap((panel) => (panel.type === 'row' ? (panel.panels ?? []) : [panel]))
  for (const panel of panels)
    for (const target of panel.targets ?? []) {
      const source = target.datasource?.uid ?? panel.datasource?.uid
      const text = (target.expr ?? target.query).replaceAll('$service', '.+')
      let values = []
      let said = ''
      try {
        if (source === 'tempo') {
          const { traces } = await get(
            `/api/datasources/proxy/uid/tempo/api/search?limit=20&q=${encodeURIComponent(text)}`,
          )
          values = traces ?? []
        } else {
          const { results } = await get('/api/ds/query', {
            from: 'now-30m',
            to: 'now',
            queries: [
              {
                ...target,
                refId: 'A',
                datasource: { uid: source },
                expr: text,
                intervalMs: 15_000,
                maxDataPoints: 400,
              },
            ],
          })
          said = results.A.error ?? ''
          values = (results.A.frames ?? []).flatMap(({ data }) =>
            (data.values.at(-1) ?? []).filter((value) => value !== null && value !== 'NaN'),
          )
        }
      } catch (error) {
        said = error.message
      }
      if (!values.length) empty += 1
      console.log(
        `${values.length ? 'numbers' : 'EMPTY  '} ${uid}: ${panel.title}: ${values.length} ${said}${values.length && typeof values.at(-1) === 'number' ? ` last ${values.at(-1)}` : ''}${values.length ? '' : ` | ${text}`}`,
      )
    }
}
console.log(`${empty} queries without a number`)
process.exitCode = empty ? 1 : 0
