# stack.mjs from a fresh clone to a running stack and back, with a port that somebody else holds.
. .github/trial/lib.sh
S="node infra/docker/stack.mjs"
node -e "require('node:net').createServer().listen(8025, '127.0.0.1')" &
HOLDER=$!
sleep 1
expect 0 "check names the taken port and the one it would take" "MAIL_HOST_PORT" $S check
expect 0 "one command from a fresh clone to a running stack" "it runs" $S up
holds "the moved port stands in .env" grep -q '^MAIL_HOST_PORT=' .env
expect 0 "the page is there" - curl -fsS -o /dev/null http://localhost:8080/
expect 0 "and leads to the API" "items" curl -fsS http://localhost:8080/api/v1/habits
kill "$HOLDER"
expect 0 "a second up finds its own ports taken by itself, and says nothing" "it runs" $S up
expect 0 "with the observability profile" "3000" $S up --profile observability
expect 1 "reset only lists" "nothing was deleted" $S reset
expect 1 "reset with another name deletes nothing" "is called tidepool" $S reset --confirm other
mkdir "$TEMP/second" && cp -r . "$TEMP/second/"
cd "$TEMP/second" && expect 1 "a second folder with the same project name may not delete" "is also used in" $S reset --confirm tidepool
cd "$ROOT" || exit 2
expect 0 "down keeps the data" - $S down
volumes() { docker volume ls -q --filter label=com.docker.compose.project=tidepool; }
holds "the volumes are still there" test -n "$(volumes)"
mv .env "$TEMP/env.away"
expect 1 "volumes without their .env stop up" ".env" $S up
mv "$TEMP/env.away" .env
expect 0 "it starts again on its data" "it runs" $S up
expect 0 "and signs in" "signs in" node infra/docker/keycloak/sign-in-check.mjs
expect 0 "reset with the right name deletes" "deleted" $S reset --confirm tidepool
holds "the volumes are gone" test -z "$(volumes)"
end
