type Key = 'environment' | 'apiUrl' | 'authUrl' | 'authClientId' | 'telemetryUrl'
export type RuntimeConfig = Record<Key, string>

export function parseRuntimeConfig(value: unknown): RuntimeConfig {
  if (typeof value !== 'object' || value === null) throw new Error('The settings of this environment are missing')
  const given: Record<string, unknown> = { ...value }
  const read = (key: Key) => {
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
