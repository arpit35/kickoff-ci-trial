# The files alone: tests, rules, what Alloy, Prometheus, GitHub and Renovate say about their own files.
. .github/trial/lib.sh
expect 0 "the tests of the docker module" "fail 0" node --test --test-reporter=spec "infra/docker/**/*.test.mjs"
expect 0 "the tests of the observability module" "fail 0" node --test --test-reporter=spec "infra/observability/tests/*.test.mjs"
expect 0 "the tests of the CI scripts, on Linux" "fail 0" node --test --test-reporter=spec ".github/scripts/*.test.mjs"
expect 0 "init-env writes .env" "variables added" node infra/docker/init-env.mjs
expect 0 "Compose reads the file" - docker compose --profile '*' config --quiet
expect 0 "compose-lint" "nothing found" node infra/docker/compose-lint.mjs
cp compose.yaml "$TEMP/compose.yaml"
sed -i 's/^  # worker:/  worker:/;/^  worker:/,/start_interval: 1s$/s/^  #   /    /' compose.yaml
expect 0 "the worker is valid once its comment signs are off" "worker" docker compose --profile '*' config --services
expect 0 "compose-lint takes the worker" "nothing found" node infra/docker/compose-lint.mjs
cp "$TEMP/compose.yaml" compose.yaml
expect 0 "Alloy and Prometheus read their files" "in order" node infra/observability/check.mjs --images

# A Docker on another machine: nothing may be stopped or deleted there.
far=ssh://nobody@192.0.2.1
expect 1 "reset refuses a Docker elsewhere (DOCKER_HOST)" "Docker speaks to another machine" env DOCKER_HOST=$far timeout 20 node infra/docker/stack.mjs reset
expect 1 "down refuses it too" "Docker speaks to another machine" env DOCKER_HOST=$far timeout 20 node infra/docker/stack.mjs down
docker context create elsewhere --docker "host=$far" > /dev/null
expect 1 "reset refuses a Docker elsewhere (DOCKER_CONTEXT)" "Docker speaks to another machine" env DOCKER_CONTEXT=elsewhere timeout 20 node infra/docker/stack.mjs reset
before=$(docker context show)
docker context use elsewhere > /dev/null
expect 1 "reset refuses a Docker elsewhere (docker context use)" "Docker speaks to another machine" timeout 20 node infra/docker/stack.mjs reset
docker context use "$before" > /dev/null

actionlint() { docker run --rm -v "$ROOT:/repo:ro" -w /repo rhysd/actionlint:1.7.12@sha256:b1934ee5f1c509618f2508e6eb47ee0d3520686341fec936f3b79331f9315667 -no-color; }
expect 0 "actionlint has nothing to say" - actionlint
holds "and says nothing" test -z "$(actionlint 2>&1)"
expect 0 "Renovate takes its settings" "validated successfully" npx --yes --package renovate -- renovate-config-validator --strict .github/renovate.json
end
