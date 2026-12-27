# The checkpoint run, once whole: every test, the images, the stack, the scanners.
. .github/trial/lib.sh
. .github/trial/scanners.sh
# The project alone: without these trials, and without the history that holds the false alarm of an old one.
cp -r .github/trial "$TEMP/trial"; cp .github/trial/lib.sh "$TEMP/lib.sh"
git rm -r --quiet .github/trial .github/workflows/trial.yml
git checkout --quiet --orphan alone
git -c user.name=trial -c user.email=trial@example.test commit --quiet --message 'The project'
git branch --quiet --delete --force main; git remote remove origin; git branch --move main
git log --oneline --all | head
node research/delivery/tools/verify.mjs --checkpoint --list-steps | tail -1 | jq -c '{runs: (.runs | length), notInstalled, notSetUp, leftToMilestone, readByNoStep, testsOfNoStep}'
node research/delivery/tools/verify.mjs --checkpoint > "$KEPT/checkpoint.jsonl" 2> "$KEPT/checkpoint.err"; got=$?
jq -c 'del(.commands, .failures)' "$KEPT/checkpoint.jsonl" 2> /dev/null || cat "$KEPT/checkpoint.jsonl"
cat "$KEPT/checkpoint.err"
tail -1 "$KEPT/checkpoint.jsonl" | jq .
holds "the checkpoint ends with 0" test "$got" = 0
holds "and counts" test "$(tail -1 "$KEPT/checkpoint.jsonl" | jq .final)" = true
holds "nothing of the stack is left" nothing_left -try-
holds "the repository is as it was" test -z "$(git status --porcelain)"
git status --short
cp -r research/delivery/logs "$KEPT/logs"
end
