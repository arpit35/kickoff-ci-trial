import { expect, it, vi } from 'vitest'

import { loadRuntimeConfig, parseRuntimeConfig } from '@/lib/runtime-config'

const settings = { environment: 'local', apiUrl: '/api', authUrl: '', authClientId: 'web', telemetryUrl: '' }

it('refuses settings with a hole', () => {
  expect(() => parseRuntimeConfig({ environment: 'local' })).toThrow(/no apiUrl/)
  expect(() => parseRuntimeConfig(null)).toThrow(/missing/)
})

it('reads the settings that the container wrote', async () => {
  const fetched = vi.spyOn(globalThis, 'fetch').mockResolvedValue(Response.json(settings))
  await expect(loadRuntimeConfig()).resolves.toEqual(settings)
  expect(fetched).toHaveBeenCalledWith('/config/runtime.json')
})
