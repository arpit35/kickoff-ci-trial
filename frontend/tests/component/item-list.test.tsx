import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { expect, it } from 'vitest'

import { ItemList } from '@/features/items/ItemList'

it('says what to do when there is nothing, and adds the first item', async () => {
  render(<ItemList />)
  expect(screen.getByText(/Add the first one/)).toBeInTheDocument()
  await userEvent.click(screen.getByRole('button', { name: 'Add an item' }))
  expect(screen.getByText('Item 1')).toBeInTheDocument()
})
