# The pictures in the container: as they are, by a pattern, and with a change that has to show.
. .github/trial/lib.sh
pnpm --dir frontend install --frozen-lockfile
expect 0 "the pictures are the same" "passed" pnpm --dir frontend test:visual
expect 0 "one spec, named as the step hands it over" "passed" pnpm --dir frontend test:visual items.visual.spec.ts
holds "the repository is as it was" test -z "$(git status --porcelain)"
sed -i 's/Add an item/Add one item/' frontend/src/features/items/*.tsx
expect 1 "another word is another picture" "failed" pnpm --dir frontend test:visual items.visual.spec.ts
git checkout --quiet frontend/src
expect 0 "the packages of this computer still work" "passed" pnpm --dir frontend test
end
