# stack-try.mjs beside the developer's own stack, which has data in it.
. .github/trial/lib.sh
expect 0 "the own stack starts" - node infra/docker/stack.mjs
sql -U postgres -d postgres -c "create table keep (x int); insert into keep values (42)"
before=$(docker ps --format '{{.ID}} {{.Names}}' | sort); secrets=$(sha256sum .env)
expect 0 "a try beside it" "it starts from nothing" node infra/docker/stack-try.mjs
holds "the same containers run as before" test "$before" = "$(docker ps --format '{{.ID}} {{.Names}}' | sort)"
holds "their data is there" test "$(sql -U postgres -d postgres -c 'select x from keep')" = 42
holds "their .env is as it was" test "$secrets" = "$(sha256sum .env)"
holds "nothing of the try is left" nothing_left -try-
holds "the own volumes are there" bash -c "docker volume ls --format '{{.Name}}' | grep -q postgres"
end
