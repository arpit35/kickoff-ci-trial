import { lazy, StrictMode, Suspense } from 'react'
import { createRoot } from 'react-dom/client'
import { BrowserRouter, Route, Routes } from 'react-router'

import './index.css'
import { Shell } from '@/components/layout/Shell'
import { ROUTES } from '@/lib/routes'
import { loadRuntimeConfig } from '@/lib/runtime-config'

const ItemsPage = lazy(() => import('@/pages/ItemsPage'))
const AboutPage = lazy(() => import('@/pages/AboutPage'))

const root = document.getElementById('root')
if (!root) throw new Error('index.html has no #root')

const { environment } = await loadRuntimeConfig()
document.documentElement.dataset.environment = environment

createRoot(root).render(
  <StrictMode>
    <BrowserRouter>
      <Suspense>
        <Routes>
          <Route element={<Shell />}>
            <Route path={ROUTES.items} element={<ItemsPage />} />
            <Route path={ROUTES.about} element={<AboutPage />} />
          </Route>
        </Routes>
      </Suspense>
    </BrowserRouter>
  </StrictMode>,
)
