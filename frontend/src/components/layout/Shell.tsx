import { NavLink, Outlet } from 'react-router'

import { ROUTES } from '@/lib/routes'

export function Shell() {
  return (
    <>
      <a href="#main" className="sr-only focus:not-sr-only focus:block focus:p-4">
        Skip to the content
      </a>
      <header className="border-b p-4">
        <nav aria-label="Main" className="flex gap-4">
          <NavLink to={ROUTES.items} className="inline-flex min-h-11 min-w-11 items-center">
            Items
          </NavLink>
          <NavLink to={ROUTES.about} className="inline-flex min-h-11 min-w-11 items-center">
            About
          </NavLink>
        </nav>
      </header>
      <main id="main" className="p-4">
        <Outlet />
      </main>
    </>
  )
}
