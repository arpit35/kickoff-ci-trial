import { realpathSync } from 'node:fs'
import { resolve } from 'node:path'

import tailwindcss from '@tailwindcss/vite'
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

import { devPort, previewPort } from './ports'
import { webImage } from './scripts/lib/web-image'

const root = realpathSync.native(import.meta.dirname)

export default defineConfig({
  root,
  plugins: [webImage(), react(), tailwindcss()],
  resolve: { alias: { '@': resolve(root, 'src') } },
  server: { port: devPort(), strictPort: true },
  preview: { port: previewPort(), strictPort: true },
  build: { manifest: true },
})
