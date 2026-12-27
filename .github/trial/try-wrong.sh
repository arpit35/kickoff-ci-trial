# A stack that cannot start: an image that does not exist, and a service that ends at once.
. .github/trial/lib.sh
cp compose.yaml "$TEMP/compose.yaml"
sed -i -E 's#(valkey/valkey:)[^@}]+@sha256:[0-9a-f]{64}#\10.0.0-none#' compose.yaml
git diff --stat
expect 1 "an image that does not exist" "it did not start" node infra/docker/stack-try.mjs
holds "nothing is left" nothing_left -try-
cp "$TEMP/compose.yaml" compose.yaml
python3 - <<'P'
import re
text = open('compose.yaml').read()
start = text.index('\n  valkey:\n')
end = re.compile(r'\n  [a-z][\w-]*:\n|\n[a-z]').search(text, start + 11).start()
block = text[start:end]
new = re.sub(r'\n    entrypoint:.*', "\n    entrypoint: [/bin/sh, -c, 'echo I cannot start; exit 3']", block, count=1)
new = re.sub(r'\n    command:(\n      .*)+', '', new)
assert new != block
open('compose.yaml', 'w').write(text[:start] + new + text[end:])
P
git diff
node infra/docker/stack-try.mjs > "$KEPT/ends.txt" 2>&1; got=$?
cat "$KEPT/ends.txt"
holds "a service that ends at once is red" test "$got" = 1
holds "it is named" grep -q 'valkey' "$KEPT/ends.txt"
tries=$(grep -c 'I cannot start' "$KEPT/ends.txt"); note "its last words are shown $tries times"
holds "it was tried again and again, and not for ever" test "$tries" -ge 3 -a "$tries" -le 5
holds "nothing is left" nothing_left -try-
cp "$TEMP/compose.yaml" compose.yaml
end
