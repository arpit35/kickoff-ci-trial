// Only in this temporary test. Asks each fresh browser every 50 ms whether it is there, and prints when it was not.
import { existsSync } from 'node:fs'
import { createServer } from 'node:http'
import { join } from 'node:path'
import { firefox } from '@playwright/test'

const [app] = process.argv.slice(2)
const plain = createServer((_, answer) =>
  answer.setHeader('content-type', 'text/html').end('<!doctype html><title>t</title><body style="font-family:serif">Text'),
)
await new Promise((done) => plain.listen(0, '127.0.0.1', done))
const page0 = `http://127.0.0.1:${plain.address().port}/`
const nowhere = { ...process.env, MOZ_STARTUP_CACHE: join(import.meta.dirname, 'no-such-folder', 'startupCache') }
const variants = [
  ['as it is', { url: app, traced: true }],
  ['no startup cache written', { url: app, traced: true, env: nowhere }],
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
for (let round = 0; round < 10; round++) for (const [name, options] of variants) await one(name, options)
console.log('launch 0 the folder is there:', existsSync(join(import.meta.dirname, 'no-such-folder')))
plain.close()
