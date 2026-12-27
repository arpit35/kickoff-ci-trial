import { resolve } from 'node:path'

import tailwindcss from '@tailwindcss/vite'
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

import { devPort, previewPort } from './ports'
import { APP_ROOT } from './scripts/lib/app-root'
import { webImage } from './scripts/lib/web-image'

export default defineConfig({
  root: APP_ROOT,
  plugins: [webImage(), react(), tailwindcss()],
  resolve: { alias: { '@': resolve(APP_ROOT, 'src') } },
  server: { port: devPort(), strictPort: true },
  preview: { port: previewPort(), strictPort: true },
  build: { manifest: true },
})
