import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { BrowserRouter } from 'react-router'

import './index.css'
import { App } from '@/App'
import { loadRuntimeConfig } from '@/lib/runtime-config'

const root = document.getElementById('root')
if (!root) throw new Error('index.html has no #root')

const { environment } = await loadRuntimeConfig()
document.documentElement.dataset.environment = environment

createRoot(root).render(
  <StrictMode>
    <BrowserRouter>
      <App />
    </BrowserRouter>
  </StrictMode>,
)
