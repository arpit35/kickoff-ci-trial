import { lazy, Suspense } from 'react'
import { Route, Routes } from 'react-router'

import { Shell } from '@/components/layout/Shell'
import { ROUTES } from '@/lib/routes'

const ItemsPage = lazy(() => import('@/pages/ItemsPage'))
const AboutPage = lazy(() => import('@/pages/AboutPage'))

export function App() {
  return (
    <Suspense>
      <Routes>
        <Route element={<Shell />}>
          <Route path={ROUTES.items} element={<ItemsPage />} />
          <Route path={ROUTES.about} element={<AboutPage />} />
        </Route>
      </Routes>
    </Suspense>
  )
}
