/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_SUPPORT_ADDRESS?: string
}
interface ImportMeta {
  readonly env: ImportMetaEnv
}
