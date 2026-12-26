# check-live.mjs from outside, and what cosign says about an image that nobody here signed.
. .github/trial/lib.sh
cat > "$TEMP/page.mjs" <<'J'
// A page as our web image serves it, once as it should be.
import { createServer } from 'node:http'
createServer((request, response) => {
  const at = `http://${request.headers.host}`
  response.setHeader('x-content-type-options', 'nosniff')
  response.setHeader('content-security-policy', "default-src 'self'")
  const [type, text] = { '/': ['text/html', '<!doctype html><script type="module" src="/a.js"></script>'], '/a.js': ['text/javascript', '1'],
    '/config/runtime.json': ['application/json', JSON.stringify({ environment: 'local', apiUrl: at })], '/readyz': ['application/json', '{}'] }[request.url] ?? ['text/plain', '']
  if (!type || !text) response.statusCode = 404
  response.setHeader('content-type', type)
  response.end(text)
}).listen(18099, '127.0.0.1')
J
node "$TEMP/page.mjs" & PAGE=$!
sleep 1
expect 0 "check-live on a page that is well" - node infra/docker/check-live.mjs --url http://127.0.0.1:18099
kill "$PAGE"
expect 1 "check-live when nobody answers" - node infra/docker/check-live.mjs --url http://127.0.0.1:18099
expect 0 "the certificate of a real address" "days" node infra/docker/check-live.mjs --url https://docs.docker.com --skip settings --skip headers --skip page
PG=$(sed -n 's/.*POSTGRES_IMAGE:-\([^}]*\)}.*/\1/p' compose.yaml | head -1)
unsigned() { cosign verify --certificate-identity https://github.com/a/b/.github/workflows/images.yml@refs/heads/main --certificate-oidc-issuer https://token.actions.githubusercontent.com --output json "$PG"; }
expect 10 "cosign refuses Postgres, which we never signed" - unsigned
last=$(unsigned 2>&1 | grep -v '^[[:space:]]*$' | tail -1)
echo "its last line: $last"
holds "in words that --control knows" grep -qiE "no signatures? found|no matching signatures" <<<"$last"
end
