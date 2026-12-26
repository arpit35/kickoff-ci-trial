import { expect, test } from './helpers/test'

test('adds an item', { tag: '@sizes' }, async ({ page }) => {
  await page.goto('/')
  await page.getByRole('button', { name: 'Add an item' }).click()
  await expect(page.getByText('Item 1')).toBeVisible()
})
