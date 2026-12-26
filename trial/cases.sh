#!/usr/bin/env bash
# The three cases of each side, on GitHub's runner only: it commits there and throws everything away.
set -uo pipefail
cd "$GITHUB_WORKSPACE"
OUT="$RUNNER_TEMP/out.txt"; STAMP="$RUNNER_TEMP/stamp"
git config user.name trial; git config user.email trial@example.com
S=research/delivery/steps
node trial/wire.mjs $S $S || exit 1

# An old file without a test on each side, as part of the base.
{ for n in $(seq 1 40); do echo "export const old$n = (x: number) => (x > $n ? x + $n : x - $n)"; done; } > frontend/src/lib/old.ts
{ echo '"""Nobody tests this."""'; for n in $(seq 1 40); do printf '\n\ndef old%s(x: int) -> int:\n    return x + %s\n' "$n" "$n"; done; } > backend/apps/api/src/api/old.py
git add -A; git commit -qm base; BASE=$(git rev-parse HEAD)

bad=0
# try <name> <expected exit: 0 or 1> <words the logs must hold> <steps> [mode]
try() {
  echo "::group::$1"
  node research/delivery/tools/verify.mjs --slice S-001 "${5:---check}" --base "$BASE" --steps "$4" > "$OUT" 2>&1; code=$?
  tail -n 6 "$OUT" | cut -c1-900
  logs=$(find research/delivery/logs/S-001 -name '*.log' -newer "$STAMP" | sort)
  grep -hE 'coverage|has no test|^note|^error|names files|wrote no' $logs | sort -u | cut -c1-300 | head -40
  echo "::endgroup::"
  said=no; grep -hqE "$3" $logs "$OUT" && said=yes
  if [ "$code" = "$2" ] && [ $said = yes ]; then echo "ok    $1 (exit $code)"; else echo "WRONG $1: exit $code, wanted $2; said /$3/: $said"; bad=1; fi
}
clean() { git checkout -q -- . ; git clean -fdq frontend/src frontend/tests backend/apps backend/tests; rm -rf research/delivery/logs/S-001; sleep 1; touch "$STAMP"; sleep 1; }

F=frontend-tests
clean
sed -i 's/(x > 7 ? x + 7 : x - 7)/(x > 7 ? x + 8 : x - 7)/' frontend/src/lib/old.ts
echo 'export const fresh = (x: number) => (x > 1 ? "many" : "one")' > frontend/src/lib/fresh.ts
printf "import { expect, it } from 'vitest'\n\nimport { fresh } from '@/lib/fresh'\n\nit('counts', () => {\n  expect([fresh(1), fresh(2)]).toEqual(['one', 'many'])\n})\n" > frontend/tests/unit/fresh.test.ts
try 'web 1: one line of an old file, a new file with its test' 0 'old.ts \(changed lines\) has no test' $F
rm frontend/tests/unit/fresh.test.ts
for n in $(seq 1 12); do echo "export const more$n = (x: number) => (x > $n ? x : $n)"; done >> frontend/src/lib/fresh.ts
try 'web 2: the test taken away' 1 'error: frontend/src/lib/fresh.ts has no test for' $F
clean
echo 'export type Name = string | number' >> frontend/src/lib/routes.ts
try 'web 3: types alone' 0 '.' $F
clean
(cd frontend && sed -i "s#'src/main.tsx'#'src/gone.tsx'#" vitest.config.ts)
try 'web 4: everything runs when the settings of the tests change' 1 'threshold' $F
clean
(cd frontend && node ../research/delivery/tools/changed-coverage.mjs --base "$BASE" --lcov ../nowhere/lcov.info --limit 90 -- pnpm exec vitest run tests/unit/runtime-config.test.ts --coverage --coverage.reporter=lcovonly > "$OUT" 2>&1); code=$?
tail -n 2 "$OUT" | cut -c1-300; [ $code = 2 ] && echo 'ok    web 5: a report in another place' || { echo "WRONG web 5: exit $code"; bad=1; }

B=backend-tests,backend-coverage
clean
sed -i 's/return x + 7$/return x + 8/' backend/apps/api/src/api/old.py
printf '"""New."""\n\n\ndef fresh(x: int) -> str:\n    return "many" if x > 1 else "one"\n' > backend/apps/api/src/api/fresh.py
printf 'from api.fresh import fresh\n\n\ndef test_counts() -> None:\n    assert [fresh(1), fresh(2)] == ["one", "many"]\n' > backend/tests/unit/test_fresh.py
try 'server 1: one line of an old file, a new file with its test' 0 'old.py \(changed lines\) has no test' $B
rm backend/tests/unit/test_fresh.py
try 'server 2: the test taken away' 1 'error: backend/apps/api/src/api/fresh.py has no test for' $B
clean
printf '\n\ntype Name = str | int\n' >> backend/apps/api/src/api/schema.py
try 'server 3: a type alone' 0 'coverage of what changed' $B
clean
try 'server 4: --full judges every file' 1 'error: backend/apps/api/src/api/old.py has no test for' $B --full
exit $bad
