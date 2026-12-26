import { expect, it } from 'vitest'

import { parseRuntimeConfig } from '@/lib/runtime-config'

it('refuses settings with a hole', () => {
  expect(() => parseRuntimeConfig({ environment: 'local' })).toThrow(/no apiUrl/)
  expect(() => parseRuntimeConfig(null)).toThrow(/missing/)
})
