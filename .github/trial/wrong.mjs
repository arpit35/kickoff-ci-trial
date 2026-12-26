// Somebody who tries a list of names and passwords, a little more often than once in a second and a half.
import { formOf, promised } from '../../infra/docker/keycloak/sign-in-check.mjs'
const { issuer, clientId, returnTo } = promised()
const count = {}
async function attempt(n) {
  const jar = new Map()
  const visit = async (url, form) => {
    const answer = await fetch(url, {
      redirect: 'manual',
      headers: { cookie: [...jar].map((pair) => pair.join('=')).join('; ') },
      ...(form && { method: 'POST', body: new URLSearchParams(form) }),
    })
    for (const line of answer.headers.getSetCookie()) jar.set(...line.split(';')[0].split(/=(.*)/s).slice(0, 2))
    return { status: answer.status, text: await answer.text() }
  }
  const challenge = 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM'
  const page = await visit(
    `${issuer}/protocol/openid-connect/auth?${new URLSearchParams({ client_id: clientId, response_type: 'code', scope: 'openid', redirect_uri: returnTo, state: 'x', nonce: 'x', code_challenge: challenge, code_challenge_method: 'S256' })}`,
  )
  const { status } = await visit(formOf(page.text), {
    username: n % 2 ? 'dev@example.test' : `person${n}@example.test`,
    password: `wrong-${n}`,
    credentialId: '',
  })
  count[status] = (count[status] ?? 0) + 1
}
let n = 0
setInterval(() => attempt((n += 1)).catch((error) => (count[error.message] = (count[error.message] ?? 0) + 1)), 1200)
setInterval(() => console.log('tries', JSON.stringify(count)), 60_000)
