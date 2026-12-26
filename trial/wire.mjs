// The wiring of changed-coverage.mjs, as `process` proposed it. node wire.mjs <folder of the steps files of the frontend> <… of the backend>
import { readFileSync, writeFileSync } from 'node:fs'

const [front, back] = process.argv.slice(2)
const edit = (file, pairs) => {
  let text = readFileSync(file, 'utf8')
  for (const [from, to] of pairs) {
    if (text.split(from).length !== 2) throw new Error(`${file}: not once: ${from}`)
    text = text.replace(from, () => to)
  }
  JSON.parse(text)
  writeFileSync(file, text)
}
edit(`${front}/frontend-react.json`, [
  [
    `      "id": "frontend-tests", "kind": "related-unit", "cwd": "frontend", "onlyIf": ["frontend/package.json"],\n`,
    `      "id": "frontend-tests", "kind": "related-unit", "cwd": "frontend", "program": "pnpm",\n      "onlyIf": ["frontend/package.json"],\n`,
  ],
  [
    `      "scoped": [
        "pnpm", "exec", "vitest", "related", "--run", "--reporter=default", "--reporter=junit",
        "--outputFile.junit={report}", "{file}"
      ],
      "coverageArgs": [
        "--coverage", "--coverage.include={source}", "--coverage.thresholds.statements={coverage}",
        "--coverage.thresholds.branches={coverage}", "--coverage.thresholds.functions={coverage}",
        "--coverage.thresholds.lines={coverage}"
      ],
`,
    `      "scoped": [
        "node", "../research/delivery/tools/changed-coverage.mjs", "--base", "{base}", "--lcov",
        "{logs}/{step}/lcov.info", "--limit", "{coverage}", "--", "pnpm", "exec", "vitest", "related", "--run",
        "--reporter=default", "--reporter=junit", "--outputFile.junit={report}", "{file}"
      ],
      "coverageArgs": [
        "--coverage", "--coverage.include={source}", "--coverage.reporter=lcovonly",
        "--coverage.reportsDirectory={logs}/{step}"
      ],
`,
  ],
])
edit(`${back}/backend-python.json`, [
  [
    `      "id": "backend-coverage", "kind": "unit", "cwd": "backend", "lock": false,\n`,
    `      "id": "backend-coverage", "kind": "unit", "cwd": "backend", "program": "uv", "lock": false,\n`,
  ],
  [
    `      "files": ["backend/{apps,libs}/*/src/**/*.py"], "wholeWhen": ["backend/.coveragerc"],
      "command": ["uv", "run", "--frozen", "coverage", "report", "--skip-covered", "--fail-under={coverage}"],
      "scoped": ["uv", "run", "--frozen", "coverage", "report", "--fail-under={coverage}", "{file}"]
`,
    `      "command": [
        "node", "../research/delivery/tools/changed-coverage.mjs", "--base", "{base}", "--lcov",
        "{logs}/{step}/lcov.info", "--limit", "{coverage}", "--", "uv", "run", "--frozen", "coverage", "lcov", "-o",
        "{logs}/{step}/lcov.info"
      ]
`,
  ],
])
