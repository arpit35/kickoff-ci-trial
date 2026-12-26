# Sign-in: it works, it refuses, and it comes back after its database was away.
. .github/trial/lib.sh
node infra/docker/init-env.mjs
S=infra/docker/keycloak/sign-in-check.mjs
expect 0 "auth gets healthy" - docker compose --profile auth up -d --wait --wait-timeout 900
expect 0 "Keycloak reads quarkus.properties" "foreground-validation-interval" compose exec -T keycloak bash -c 'cat /opt/keycloak/conf/quarkus.properties'
echo "== its warnings"; compose logs keycloak | grep -i "warn" | head -20
holds "none of them is about our two files" bash -c '! docker compose --profile "*" logs keycloak | grep -i warn | grep -Eiq "java.security|quarkus.properties|validation-interval"'
expect 0 "the shipped sign-in works, and refuses" "a foreign return address is refused" node $S
away() { compose stop postgres > /dev/null 2>&1; sleep 15; compose start postgres > /dev/null 2>&1; docker compose --profile core up -d --wait postgres > /dev/null 2>&1; }
away
began=$SECONDS
expect 0 "it works again after its database was away" "signs in" node $S --wait 60
note "INFO with the two files it took $((SECONDS - began)) s"
expect 0 "Keycloak counts sign-ins" 'event="login"' compose exec -T keycloak bash -c "exec 3<>/dev/tcp/127.0.0.1/9000; printf 'GET /metrics HTTP/1.0\r\n\r\n' >&3; grep keycloak_user_events_total <&3"
compose stop keycloak > /dev/null 2>&1
holds "Keycloak hears the stop signal behind Docker's own first process" test "$(docker inspect --format '{{.State.ExitCode}}' "$(compose ps --all --quiet keycloak)")" = 143
# The same without the two files of keycloak/conf: are they still needed?
cat > compose.override.yaml <<'J'
services:
  keycloak:
    environment: { JDK_JAVA_OPTIONS: '' }
    volumes: !override ['./infra/docker/keycloak:/opt/keycloak/data/import:ro']
J
docker compose --profile auth up -d --wait --wait-timeout 600 > /dev/null 2>&1
node $S > /dev/null 2>&1
away
began=$SECONDS
node $S --wait 180 > "$TEMP/without.txt" 2>&1; got=$?
tail -2 "$TEMP/without.txt"
note "INFO without the two files: exit $got after $((SECONDS - began)) s"
end
