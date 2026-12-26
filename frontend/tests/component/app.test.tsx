import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { MemoryRouter } from 'react-router'
import { expect, it } from 'vitest'

import { App } from '@/App'

it('opens on the items and leads to the page about it', async () => {
  render(
    <MemoryRouter>
      <App />
    </MemoryRouter>,
  )
  expect(await screen.findByText(/Add the first one/)).toBeInTheDocument()
  await userEvent.click(screen.getByRole('link', { name: 'About' }))
  expect(await screen.findByRole('heading', { name: 'About' })).toBeInTheDocument()
})
