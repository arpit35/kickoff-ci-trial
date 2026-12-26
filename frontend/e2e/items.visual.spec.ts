import { expect, test } from './helpers/test'

test('the empty list', async ({ page }) => {
  await page.goto('/')
  await expect(page.getByRole('heading', { name: 'Items' })).toBeVisible()
  await expect(page).toHaveScreenshot('items-empty.png')
})
