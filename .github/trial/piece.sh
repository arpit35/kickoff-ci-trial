# A project with some pieces only: PIECES. Its files keep their own rules, and its stack starts.
. .github/trial/lib.sh
skill
variant "$TEMP/project" "$PIECES" "${MODULES:-docker,github}"
expect 0 "the Compose files keep their rules" - node infra/docker/compose-lint.mjs
expect 0 "Docker reads them" - docker compose config --no-interpolate --quiet
expect 0 "the own tests of the scripts" "fail 0" node --test --test-concurrency=2 "infra/**/*.test.mjs" ".github/scripts/*.test.mjs"
expect 0 "the stack starts from nothing" "it starts from nothing" node infra/docker/stack-try.mjs
holds "nothing of it is left" nothing_left -try-
expect 0 "the own stack starts, too" - node infra/docker/stack.mjs
docker compose ps
expect 0 "and stops" - node infra/docker/stack.mjs down
image=$(sed -n 's/^  ACTIONLINT_IMAGE: //p' .github/workflows/security.yml)
expect 0 "the workflows have no mistakes" - docker run --rm -v "$PWD:/repo:ro" -w /repo "$image" -color
end
