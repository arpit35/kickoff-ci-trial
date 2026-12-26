# The web container's check of its settings, inside nginx's own start script, and with the real image.
. .github/trial/lib.sh
NGINX_IMAGE=$(sed -n 's/^ARG NGINX_IMAGE=//p' infra/docker/web.Dockerfile)
chmod +x infra/docker/web/10-check-settings.envsh
R="$ROOT/infra/docker/web"
bare() {
  docker run --rm --name try-web --read-only --tmpfs /tmp -v "$R/10-check-settings.envsh:/docker-entrypoint.d/10-check-settings.envsh:ro" \
    -v "$R/templates:/etc/nginx/templates:ro" -v "$R/default.conf:/etc/nginx/conf.d/default.conf:ro" \
    -e NGINX_ENVSUBST_OUTPUT_DIR=/tmp -e NGINX_ENVSUBST_FILTER=^WEB_ -e WEB_ENVIRONMENT=production -e WEB_API_URL=/api -e WEB_SIGN_IN_URL= \
    -e WEB_SIGN_IN_CLIENT_ID=web -e WEB_TELEMETRY_URL= -e "WEB_CSP_CONNECT_SRC='self'" -e WEB_HSTS=max-age=31536000 "$@"
}
expect 1 "a second directive stops the container" "check-settings: WEB_CSP_CONNECT_SRC" bare -e "WEB_CSP_CONNECT_SRC='self'; script-src *" "$NGINX_IMAGE"
bare -d "$NGINX_IMAGE" > /dev/null; sleep 3
expect 0 "with good values it serves, with the header" "connect-src 'self';" docker exec try-web wget -S -O /dev/null http://127.0.0.1:8080/healthz
docker rm --force try-web > /dev/null
expect 0 "the real image is built" - docker build --quiet --file infra/docker/web.Dockerfile --tag try-web .
real() { docker run --rm --name try-web --read-only --tmpfs /tmp --cap-drop ALL "$@"; }
expect 1 "it refuses a bad value too" "check-settings: WEB_CSP_CONNECT_SRC" real -e "WEB_CSP_CONNECT_SRC='self'; script-src *" try-web
real -d -p 127.0.0.1:8080:8080 -e WEB_SIGN_IN_URL=https://id.example.com/realms/app -e "WEB_CSP_CONNECT_SRC='self' https://id.example.com" try-web > /dev/null; sleep 3
expect 0 "and serves its settings" '"https://id.example.com/realms/app"' curl -fsS http://127.0.0.1:8080/config/runtime.json
expect 1 "check-live finds the settings of another place, and a sign-in that is not there" "BAD  sign-in" node infra/docker/check-live.mjs --url http://127.0.0.1:8080
docker rm --force try-web > /dev/null
real -d -p 127.0.0.1:8080:8080 -e WEB_ENVIRONMENT=local -e WEB_HSTS= try-web > /dev/null; sleep 3
expect 1 "an API that nothing leads to is found, although nginx says 200" "BAD  api: http://127.0.0.1:8080/api/readyz answers with a page" node infra/docker/check-live.mjs --url http://127.0.0.1:8080
expect 0 "but for the API, all is well with the settings of this place" "ok   headers" node infra/docker/check-live.mjs --url http://127.0.0.1:8080 --skip api
docker rm --force try-web > /dev/null
end
