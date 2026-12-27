# stack-try.mjs as it is, from a fresh clone.
. .github/trial/lib.sh
expect 0 "the stack starts from nothing" "it starts from nothing" node infra/docker/stack-try.mjs
holds "nothing of it is left" nothing_left -try-
holds "no .env was written" test ! -e .env
holds "no file of the repository changed" test -z "$(git status --porcelain)"
expect 0 "a second try, from Docker's cache" "it starts from nothing" node infra/docker/stack-try.mjs
holds "nothing of it is left again" nothing_left -try-
end
