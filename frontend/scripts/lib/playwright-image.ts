// What playwright-docker.ts decides, apart from starting anything: tests/unit/playwright-image.test.ts holds it.

/** The whole repository is there, because the app uses shared/ and the tests read research/. */
export const WORK = '/work'

/** The Playwright version of an image, from the first line that names one: `FROM …/playwright:v1.2.3-noble@sha256:…`. */
export const imageVersion = (dockerfile: string) =>
  /^FROM\s+\S*\/playwright:v(\d+\.\d+\.\d+)-\S+@sha256:[0-9a-f]{64}\s*$/m.exec(dockerfile)?.[1]

/** Why this image may not run these tests, or null. Another version is another browser, and other pictures. */
export function versionProblem(dockerfile: string, installed: string): string | null {
  const version = imageVersion(dockerfile)
  if (version === installed) return null
  const has = version ? `has ${version}` : 'names no Playwright image with a version and a digest'
  return `playwright.Dockerfile ${has}, and package.json installs @playwright/test ${installed}: change both together`
}

/** A path below the repository as the container has it, wherever it stands in a word. Windows writes it in many ways. */
export function inContainer(word: string, root: string, isWindows = process.platform === 'win32'): string {
  const slashes = (text: string) => (isWindows ? text.replaceAll('\\', '/') : text)
  const pattern = slashes(root).replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
  const found = new RegExp(`${pattern}(?=/|$)`, isWindows ? 'gi' : 'g')
  const changed = slashes(word).replace(found, () => WORK)
  return changed === slashes(word) ? word : changed
}

/**
 * How many tests run at once: half the processors, as Playwright does by itself, but no more than the memory carries.
 * The server and the runner take about 2.5 GB, a browser on a heavy page with its worker 0.8.
 */
export const workersFor = (memoryGb: number, processors: number) =>
  Math.max(1, Math.min(Math.floor(processors / 2), Math.floor((memoryGb - 2.5) / 0.8)))

/** Installs, runs Playwright, and gives what it wrote back to the person: in the container it is all root's. */
const SCRIPT = `
pnpm install --frozen-lockfile --store-dir /tmp/pnpm-store >/tmp/install.log 2>&1 || { cat /tmp/install.log; exit 1; }
pnpm exec playwright "$@"
code=$?
[ -z "$OWNER" ] || chown -R "$OWNER" e2e test-results playwright-report ../research/delivery/logs 2>/dev/null
exit $code`

type Run = { image: string; name: string; root: string; memoryGb: number; env: Record<string, string>; words: string[] }

/** The words after `docker` for one run. */
export function runArguments({ image, name, root, memoryGb, env, words }: Run): string[] {
  const app = `${WORK}/frontend`
  return [
    ...['run', '--rm', '--init', '--name', name],
    // The same number twice: without swap a run that needs too much fails, and does not slow the machine down for hours.
    ...['--memory', `${memoryGb}g`, '--memory-swap', `${memoryGb}g`],
    // Its own packages: those of the computer are for another system.
    ...['--volume', `${root}:${WORK}`, '--volume', `${app}/node_modules`, '--workdir', app],
    ...Object.entries(env).flatMap(([key, value]) => ['--env', `${key}=${inContainer(value, root)}`]),
    ...[image, 'sh', '-c', SCRIPT, 'playwright', ...words.map((word) => inContainer(word, root))],
  ]
}
