// The scenarios of milestone M0 (research/plan/milestones.json), in every cell of its matrix.
import { expectAccessible } from '../helpers/axe'
import { expectGoodLayout } from '../helpers/layout'
import { expect, test } from '../helpers/test'

test('M0-1 somebody writes down the first habit of the group', async ({ page }, info) => {
  await page.goto('/')
  await expect(page.getByText('Nothing here yet.')).toBeVisible()
  await page.getByRole('button', { name: 'Add an item' }).click()
  await expect(page.getByRole('listitem')).toHaveText(['Item 1'])
  await expect(page.getByText('Nothing here yet.')).toBeHidden()
  await info.attach('the first habit', { body: await page.screenshot(), contentType: 'image/png' })
  await expectAccessible(page)
  await expectGoodLayout(page)
})

test('M0-2 somebody finds out whom to ask, and comes back', async ({ page }, info) => {
  await page.goto('/')
  await page.getByRole('link', { name: 'About' }).click()
  await expect(page.getByRole('heading', { name: 'About' })).toBeVisible()
  await expect(page.getByText('help@example.com')).toBeVisible()
  await info.attach('whom to ask', { body: await page.screenshot(), contentType: 'image/png' })
  await page.goBack()
  await expect(page.getByRole('heading', { name: 'Items' })).toBeVisible()
})
