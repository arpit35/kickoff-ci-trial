# "Bring everything back" of docs/runbooks/backup-and-restore.md, step by step: in this stack, then in a second one.
. .github/trial/lib.sh
B=infra/docker/backup
SIGN_IN=infra/docker/keycloak/sign-in-check.mjs
node infra/docker/init-env.mjs
expect 0 "the whole stack" - docker compose --profile core --profile auth --profile app --profile backup up -d --build --wait --wait-timeout 900
habits() { curl -fsS "http://localhost:${1:-8000}/v1/habits"; }
sql -U app -d app -c "insert into habits (title) values ('made before the copy')"
expect 0 "a copy" "is whole" node $B/backup.mjs --make-bucket
sql -U app -d app -c "insert into habits (title) values ('made after the copy')"
expect 0 "both are there" "made after the copy" habits
# 1
docker compose --profile '*' stop web api keycloak postgres
# 2
expect 0 "the copies are listed while the product is down" "good, 1 whole copies" node $B/backup.mjs --check
copy=$(node $B/backup.mjs --check | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9-]+Z' | head -1)
# 3
echo "POSTGRES_VOLUME=postgres-data-2" >> .env
expect 0 "step 3: a new, empty volume" - docker compose up -d --wait --force-recreate postgres
expect 0 "step 3: the copy, by its name" "everything came back" node $B/restore.mjs --into-new-server --copy "$copy"
expect 1 "a second time it stops before the first byte" "is not empty" node $B/restore.mjs --into-new-server
# 4
expect 0 "step 4: sign-in" - docker compose --profile auth up -d --wait
expect 0 "step 4: the app" - docker compose --profile app up -d --wait
# 5
expect 0 "step 5: sign in" "signs in" node $SIGN_IN
expect 0 "step 5: what was made before the copy is there" "made before the copy" habits
holds "what came after it is lost, as the runbook says" bash -c '! curl -fsS http://localhost:8000/v1/habits | grep -q "after the copy"'
expect 0 "step 5: something new can be made" - sql -U app -d app -c "insert into habits (title) values ('made after the restore')"
expect 0 "and is read" "made after the restore" habits
# 7
expect 0 "step 7: a backup at once" "is whole" node $B/backup.mjs
expect 0 "it comes back in a test" "everything came back" node $B/restore.mjs --test
expect 0 "the old volume is still there" tidepool_postgres-data docker volume ls -q --filter name=tidepool_postgres-data

# The drill: the same in a second stack, by somebody who has the repository, the bucket's key and the key of the copies.
second="$TEMP/second"
git worktree add -q --detach "$second" HEAD 2> /dev/null || cp -r . "$second"
cp infra/docker/api.Dockerfile "$second/infra/docker/" ; cd "$second" || exit 2
rm -f .env; node infra/docker/init-env.mjs > /dev/null
for name in BACKUP_STORAGE_ACCESS_KEY_ID BACKUP_STORAGE_SECRET_ACCESS_KEY BACKUP_ENCRYPTION_KEY; do
  sed -i "s#^$name=.*#$name=$(value $name "$ROOT/.env")#" .env
done
drill() { # <folder's name> <offset of the ports>: the same steps, in a stack of that name
  local name=$1 add=$2
  { echo "COMPOSE_PROJECT_NAME=$name"
    echo "BACKUP_STORAGE_ENDPOINT=http://localhost:8334"
    for each in POSTGRES:5432 VALKEY:6379 STORAGE:8333 MAIL:8025 KEYCLOAK:8180 API:8000 WEB:8080; do echo "${each%:*}_HOST_PORT=$((${each#*:} + add))"; done
  } >> .env
}
drill drill 10000
expect 0 "a second stack: its database" - docker compose --profile core up -d --wait
expect 0 "a second stack: the copy of the first" "everything came back" node $B/restore.mjs --into-new-server
expect 0 "a second stack: sign-in starts" - docker compose --profile auth up -d --wait --wait-timeout 600
expect 0 "a second stack: the app starts" - docker compose --profile app up -d --build --wait --wait-timeout 600
expect 0 "a second stack: the rows are there" "made after the restore" habits 18000
node $SIGN_IN; note "INFO sign-in in the second stack, on other ports and with a new password for the local person: exit $?"
sed -i "s#^SEED_USER_PASSWORD=.*#SEED_USER_PASSWORD=$(value SEED_USER_PASSWORD "$ROOT/.env")#" .env
node $SIGN_IN; note "INFO the same with the first stack's password for that person: exit $?"
holds "the first stack was not touched" bash -c "curl -fsS http://localhost:8000/readyz | grep -q ready"
# With the first stack stopped, on its ports.
docker compose --profile '*' stop > /dev/null 2>&1
(cd "$ROOT" && docker compose --profile core --profile auth --profile app stop > /dev/null 2>&1)
drill drill 0
expect 0 "the second stack on the usual ports, with the first one stopped" - docker compose --profile core --profile auth --profile app up -d --wait --wait-timeout 600
expect 0 "there everybody signs in" "a foreign return address is refused" node $SIGN_IN
end
