// The two dashboards and one alert as a person sees them.
import { chromium } from 'playwright'
const [password, keep] = process.argv.slice(2)
const browser = await chromium.launch()
const page = await browser.newPage({ viewport: { width: 1500, height: 2600 }, httpCredentials: undefined })
await page.goto('http://localhost:3000/login')
await page.fill('input[name="user"]', 'admin')
await page.fill('input[name="password"]', password)
await page.click('button[type="submit"]')
await page.waitForURL((url) => !url.pathname.startsWith('/login'))
for (const [name, path] of [
  ['services', '/d/services?from=now-30m&to=now&kiosk'],
  ['infrastructure', '/d/infrastructure?from=now-30m&to=now&kiosk'],
  ['alerts', '/alerting/list'],
]) {
  await page.goto(`http://localhost:3000${path}`)
  await page.waitForLoadState('networkidle').catch(() => {})
  await page.waitForTimeout(6000)
  await page.screenshot({ path: `${keep}/${name}.png` })
}
await browser.close()
