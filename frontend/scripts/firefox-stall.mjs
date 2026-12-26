// Only in this temporary test. Asks each fresh browser every 50 ms whether it is there, and prints when it was not.
import { createServer } from 'node:http'
import { firefox } from '@playwright/test'

const [app, out] = process.argv.slice(2)
const plain = createServer((_, answer) =>
  answer.setHeader('content-type', 'text/html').end('<!doctype html><title>t</title><body style="font-family:serif">Text'),
)
await new Promise((done) => plain.listen(0, '127.0.0.1', done))
const page0 = `http://127.0.0.1:${plain.address().port}/`
const software = { 'gfx.webrender.software': true, 'layers.acceleration.disabled': true }
const profile = (name) => ({
  ...process.env,
  MOZ_PROFILER_STARTUP: '1',
  MOZ_PROFILER_STARTUP_ENTRIES: '16777216',
  MOZ_PROFILER_STARTUP_FEATURES: 'js,stackwalk,cpu,processcpu,ipcmessages,fileioall',
  MOZ_PROFILER_STARTUP_FILTERS: 'GeckoMain,Compositor,Renderer,Socket,FontLoader,DOM,BackgroundThreadPool,StyleThread',
  MOZ_PROFILER_SHUTDOWN: `${out}/${name}.json`,
})
const variants = [
  ['app, traced', { url: app, traced: true }],
  ['app', { url: app }],
  ['plain page', { url: page0 }],
  ['no page', {}],
  ['app, software drawing', { url: app, prefs: software }],
  ['app, no graphics process', { url: app, prefs: { 'layers.gpu-process.enabled': false } }],
]
async function one(name, { url, traced, prefs, env }) {
  const before = Date.now()
  const browser = await firefox.launch({ firefoxUserPrefs: prefs, env })
  const started = Date.now()
  const context = await browser.newContext()
  if (traced) await context.tracing.start({ screenshots: true, snapshots: true })
  const page = await context.newPage()
  const opened = Date.now()
  if (url) await page.goto(url)
  const loaded = Date.now()
  const gaps = []
  while (Date.now() - started < 12_000) {
    const asked = Date.now()
    await page.evaluate('1')
    const took = Date.now() - asked
    if (took > 250) gaps.push(`${asked - started}+${took}`)
    await new Promise((done) => setTimeout(done, 50))
  }
  if (traced) await context.tracing.stop()
  await browser.close()
  console.log(name.padEnd(28), `launch ${started - before}  page ${opened - started}  goto ${loaded - opened}  away: ${gaps.join('  ') || '-'}  (${new Date(started).toISOString().slice(11, 23)})`)
}
for (let round = 0; round < 3; round++) for (const [name, options] of variants) await one(name, options)
for (const name of ['profile-1', 'profile-2']) await one(name, { url: app, traced: true, env: profile(name) })
plain.close()
