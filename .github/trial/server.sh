# A release on another machine, as docs/runbooks/release.md says: a second Docker stands in for the server. It is reached
# through a Docker context, has two of each service that holds no port, and gets its images from a registry only.
. .github/trial/shop.sh
docker run -d --privileged --name server -p 127.0.0.1:2375:2375 -p 127.0.0.1:5000:5000 -p 127.0.0.1:18080:18080 -e DOCKER_TLS_CERTDIR= docker:29-dind dockerd --host tcp://0.0.0.0:2375 --host unix:///var/run/docker.sock > /dev/null
docker context create server --docker host=tcp://127.0.0.1:2375 > /dev/null
here() { DOCKER_CONTEXT=default "$@"; }
export DOCKER_CONTEXT=server
until docker version --format 'the server has Docker {{.Server.Version}}' 2> /dev/null; do sleep 1; done
docker run -d --name registry -p 5000:5000 registry:3 > /dev/null
COSIGN_PASSWORD=$(openssl rand -hex 16); export COSIGN_PASSWORD
mkdir "$TEMP/keys"; (cd "$TEMP/keys" && cosign generate-key-pair)
REAL=$(command -v cosign); mkdir "$TEMP/bin"
printf '#!/bin/sh\n[ "$1" = verify ] || exec %s "$@"\nshift\nexec %s verify --insecure-ignore-tlog=true "$@"\n' "$REAL" "$REAL" > "$TEMP/bin/cosign"
chmod +x "$TEMP/bin/cosign"; export PATH="$TEMP/bin:$PATH"
echo '{"mediaType":"application/vnd.dev.sigstore.signingconfig.v0.2+json"}' > "$TEMP/keys/nothing-public.json"
cat > live.yaml <<'J'
name: live
x-app: &app
  image: ${IMAGE:-localhost:5000/some/shop-api:none}
  restart: unless-stopped
  environment: { SECRET: '${SECRET:-first}' }
  healthcheck:
    test: [CMD, node, -e, "fetch('http://127.0.0.1:3000/readyz').then((r) => process.exit(r.ok ? 0 : 1), () => process.exit(1))"]
    interval: 2s
    timeout: 2s
    retries: 10
    start_period: 5s
    start_interval: 500ms
services:
  api: { <<: *app, deploy: { replicas: 2 } }
  worker: { <<: *app, deploy: { replicas: 2 } }
  web: { <<: *app, ports: ['18080:3000'] }
  migrate: { <<: *app, profiles: [job], command: [node, -e, "console.log('migrated')"] }
J
sed -i "s#\"registry\": \"ghcr.io\", \"release\": {#\"registry\": \"localhost:5000\", \"release\": { \"compose\": \"live.yaml\", \"repository\": \"some/shop\", \"signer\": { \"key\": \"$TEMP/keys/cosign.pub\" },#" research/delivery/steps/docker.ci.json
git init -q -b main . && git config user.name trial && git config user.email trial@example.test
commit() { git add -A && git commit -q -m "$1" && git rev-parse HEAD; }
publish() { # <version> <commit> : both images, by the machine that builds
  local name ref
  for name in api web; do
    ref="localhost:5000/some/shop-$name:sha-$2"
    here docker build -q -t "$ref" --build-arg "V=$1" app > /dev/null && here docker push -q "$ref" > /dev/null
    ref="${ref%:sha-*}@$(here docker buildx imagetools inspect "$ref" --format '{{json .Manifest}}' | node -pe "JSON.parse(require('fs').readFileSync(0, 'utf8')).digest")"
    "$REAL" sign --yes --key "$TEMP/keys/cosign.key" --signing-config "$TEMP/keys/nothing-public.json" "$ref"
  done
}
live() { docker compose -f live.yaml "$@"; }
says() { # <service> <how many> <version> : each of them says it, and no other container is left
  local ids; ids=$(live ps --all --quiet "$1")
  [ "$(wc -w <<< "$ids")" -eq "$2" ] || { live ps --all; return 1; }
  for id in $ids; do [ "$(docker exec "$id" node -e "fetch('http://127.0.0.1:3000/${4:-}').then((r) => r.text()).then((v) => console.log(v))")" = "$3" ] || return 1; done
}
one=$(commit "one"); publish one "$one"
expect 0 "the first release on a new server" "released" $R release --to HEAD --url http://127.0.0.1:18080
holds "two of api serve it" says api 2 one
holds "two of worker too" says worker 2 one
holds "and one web" says web 1 one
holds "nothing of it runs on this machine" test -z "$(here docker ps --quiet --filter label=com.docker.compose.project=live)"
echo '// two' >> app/server.mjs; two=$(commit "two"); publish two "$two"
(while :; do curl -fsS -o /dev/null -m 2 http://127.0.0.1:18080/ && echo ok || echo MISSED; sleep 0.1; done) > "$TEMP/web.txt" 2> /dev/null & ASKS=$!
expect 0 "the second release" "released" $R release --to HEAD --url http://127.0.0.1:18080
kill $ASKS; note "INFO from outside during that release: $(grep -c ok "$TEMP/web.txt") answers, $(grep -c MISSED "$TEMP/web.txt") missed (web holds a port)"
holds "two of api serve it" says api 2 two
holds "two of worker too" says worker 2 two
export SECRET=second
expect 0 "a changed secret, with --again" "released" $R release --to HEAD --again
holds "both have it" says api 2 second secret
expect 0 "the rehearsal" "rehearsed: the host is as it was" $R rehearse
holds "two of api serve version two again" says api 2 two
echo '// broken' >> app/server.mjs; commit "broken" > /dev/null; publish broken "$(git rev-parse HEAD)"
expect 3 "a version that never gets ready goes back" "serves again" $R release --to HEAD
holds "two of api serve version two" says api 2 two
holds "web too" says web 1 two
# Killed on the way, with two old ones and two new ones side by side.
echo '// slow' >> app/server.mjs; commit "slow" > /dev/null; publish slow "$(git rev-parse HEAD)"
$R release --to HEAD > "$TEMP/cut.txt" 2>&1 & pid=$!
until [ "$(live ps --all --quiet api | wc -l)" -eq 4 ] || ! kill -0 $pid 2> /dev/null; do sleep 0.3; done
kill -9 $pid; wait $pid 2> /dev/null; sleep 2; cat "$TEMP/cut.txt"; live ps --all
expect 0 "the same release once more ends it" "released" $R release --to HEAD
holds "two of api, the new version" says api 2 slow
holds "two of worker, the new version" says worker 2 slow
expect 0 "and the way back still leads to version two" "released" $R rollback
holds "two of api serve version two" says api 2 two
docker logs registry 2>&1 | grep -c '"PUT' | sed 's/^/uploads that stayed on this runner: /'
end
