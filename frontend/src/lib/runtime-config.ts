export type RuntimeConfig = Record<'environment' | 'apiUrl' | 'authUrl' | 'authClientId' | 'telemetryUrl', string>

const KEYS = ['environment', 'apiUrl', 'authUrl', 'authClientId', 'telemetryUrl'] as const

export function parseRuntimeConfig(value: unknown): RuntimeConfig {
  if (typeof value !== 'object' || value === null) throw new Error('The settings of this environment are missing')
  const given: Record<string, unknown> = { ...value }
  const read = (key: (typeof KEYS)[number]) => {
    const one = given[key]
    if (typeof one !== 'string') throw new Error(`The settings of this environment have no ${key}`)
    return one
  }
  return {
    environment: read('environment'),
    apiUrl: read('apiUrl'),
    authUrl: read('authUrl'),
    authClientId: read('authClientId'),
    telemetryUrl: read('telemetryUrl'),
  }
}

export const loadRuntimeConfig = async () => {
  const answer = await fetch('/config/runtime.json')
  return parseRuntimeConfig(await answer.json())
}
