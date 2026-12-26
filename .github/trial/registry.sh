# A release by commit, as on a server: a registry (on this runner only), images signed with a key made here, git history.
. .github/trial/shop.sh
docker run -d --name registry -p 127.0.0.1:5000:5000 registry:3 > /dev/null
COSIGN_PASSWORD=$(openssl rand -hex 16); export COSIGN_PASSWORD
mkdir "$TEMP/keys"
(cd "$TEMP/keys" && cosign generate-key-pair && mv cosign.key ours.key && mv cosign.pub ours.pub && cosign generate-key-pair)
sed -i "s#\"registry\": \"ghcr.io\", \"release\": {#\"registry\": \"localhost:5000\", \"release\": { \"repository\": \"some/shop\", \"signer\": { \"key\": \"$TEMP/keys/ours.pub\" },#" research/delivery/steps/docker.ci.json
cat research/delivery/steps/docker.ci.json
# The public log is left out: nothing of this trial may be published. Everything else of cosign is the real thing.
REAL=$(command -v cosign)
mkdir "$TEMP/bin"
printf '#!/bin/sh\n[ "$1" = verify ] || exec %s "$@"\nshift\nexec %s verify --insecure-ignore-tlog=true "$@"\n' "$REAL" "$REAL" > "$TEMP/bin/cosign"
chmod +x "$TEMP/bin/cosign"; export PATH="$TEMP/bin:$PATH"
"$REAL" signing-config create --help | sed -n 1,20p
echo '{"mediaType":"application/vnd.dev.sigstore.signingconfig.v0.2+json"}' > "$TEMP/keys/nothing-public.json"
sign() { "$REAL" sign --yes --key "$TEMP/keys/$1.key" --signing-config "$TEMP/keys/nothing-public.json" "$2"; }
git init -q -b main . && git config user.name trial && git config user.email trial@example.test
commit() { git add -A && git commit -q -m "$1" && git rev-parse HEAD; }
# publish <name> <version> <commit>: as CI does it, by digest and then a tag for the commit.
publish() {
  local name="localhost:5000/some/shop-$1"
  docker build -q -t "$name:sha-$3" --build-arg "V=$2" app > /dev/null && docker push -q "$name:sha-$3" > /dev/null
  docker buildx imagetools inspect "$name:sha-$3" --format '{{json .Manifest}}' | node -pe "'$name@' + JSON.parse(require('fs').readFileSync(0, 'utf8')).digest"
}
one=$(commit "the first version")
expect 1 "a commit without images is refused" "no image was published for this commit" $R release --to HEAD
api1=$(publish api one "$one"); web1=$(publish web one "$one"); echo "$api1 $web1"
expect 1 "an image that nobody signed is refused" "it has no signature of ours" $R release --to HEAD
sign cosign "$api1"; sign ours "$web1"
expect 1 "an image that somebody else signed is refused" "it has no signature of ours" $R release --to HEAD
sign ours "$api1"
expect 0 "check, with Postgres as the image we never signed" "refused, as it has to be" $R check --to HEAD --control "$PG"
expect 1 "a control that we did sign is found out" "proves nothing" $R check --to HEAD --control "$web1"
docker tag "${api1%@*}:sha-$one" localhost:5000/some/other:1 && docker push -q localhost:5000/some/other:1 > /dev/null
other="localhost:5000/some/other@${api1#*@}"
# In another repository the signatures of the first one are not to be seen.
sign cosign "$other"
expect 0 "an image that somebody else signed will do as control too" "refused, as it has to be" $R check --to HEAD --control "$other"
expect 0 "the first release by commit, from the registry" "released" $R release --to HEAD
holds "it serves in api" runs api one
holds "and is known by its digest" grep -q '@sha256:' <<<"$(docker inspect --format '{{.Config.Image}}' "$(docker compose ps --quiet api)")"

echo '// two' >> app/server.mjs; two=$(commit "the second version")
expect 1 "a commit whose images are not there yet is refused" "changed after its newest image" $R release --to HEAD
api2=$(publish api two "$two"); web2=$(publish web two "$two"); sign ours "$api2"; sign ours "$web2"
expect 0 "the second release" "released" $R release --to "$two"
holds "it serves in api" runs api two
echo 'read me' > README.md; commit "only a text" > /dev/null
expect 0 "a commit that changes no image changes nothing" "nothing to do" $R release --to HEAD
expect 0 "an older version by name" "released" $R rollback --to "$one"
holds "it serves in api" runs api one
holds "and in web" runs web one
expect 0 "a release after which nothing goes back" "released" $R release --to "$two" --no-way-back
expect 1 "rollback is refused after it" "no way back" $R rollback
expect 1 "by name too" "no way back" $R rollback --to "$one"
expect 1 "and as a release of the old commit" "no way back" $R release --to "$one"
docker stop registry > /dev/null
expect 1 "without the registry nothing is guessed" "the registry did not answer" $R check --to HEAD
holds "and version two goes on serving" runs api two
end
