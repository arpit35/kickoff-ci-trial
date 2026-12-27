// Asks the local Grafana for one address and prints what it says. The password comes from .env, not from the command line.
import { readFileSync } from 'node:fs'

const password = /^GRAFANA_ADMIN_PASSWORD=(.*)$/m.exec(readFileSync('.env', 'utf8'))[1]
const authorization = `Basic ${Buffer.from(['admin', password].join(':')).toString('base64')}`
const answer = await fetch(`http://localhost:3000${process.argv[2]}`, { headers: { authorization } })
if (!answer.ok) throw new Error(`${process.argv[2]}: ${answer.status}`)
console.log(await answer.text())
