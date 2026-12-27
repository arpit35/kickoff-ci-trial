// variant.mjs <skill> <folder> <pieces as JSON, or -> <modules, separated by commas>: a new project set up by the skill.
import { execFileSync } from 'node:child_process'
import { mkdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

const [skill, target, pieces, modules] = process.argv.slice(2)
const answers = {
  projectName: 'Tidepool',
  projectSlug: 'tidepool',
  tagline: 'Habits for a small group',
  defaultBranch: 'main',
  maxAgents: 3,
  modules: modules.split(','),
  parts: ['screens', 'server', 'remote'],
  form: 'whole',
  nodeVersion: '26',
  pythonVersion: '3.14',
  githubOwner: 'tidepool-app',
  ...(pieces !== '-' && { pieces: JSON.parse(pieces) }),
}
mkdirSync(join(target, 'research'), { recursive: true })
writeFileSync(join(target, 'research/kickoff.json'), JSON.stringify(answers, null, 2) + '\n')
execFileSync(process.execPath, [join(skill, 'scripts/scaffold.mjs'), '--target', target], { stdio: 'inherit' })
