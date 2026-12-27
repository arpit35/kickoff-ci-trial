# A builder's own run and the validator's check of a slice that changed a bit of everything, also with a mistake in it.
. .github/trial/lib.sh
. .github/trial/scanners.sh
VERIFY=(node research/delivery/tools/verify.mjs --slice S-001)
cat >> frontend/e2e/items.spec.ts <<'T'

test('adds a second item below the first', async ({ page }) => {
  await page.goto('/')
  await page.getByRole('button', { name: 'Add an item' }).click()
  await page.getByRole('button', { name: 'Add an item' }).click()
  await expect(page.getByText('Item 2')).toBeVisible()
})
T
cat >> frontend/e2e/items.visual.spec.ts <<'T'

test('the empty list again', async ({ page }) => {
  await page.goto('/')
  await expect(page.getByRole('heading', { name: 'Items' })).toBeVisible()
  await expect(page).toHaveScreenshot('items-empty.png')
})
T
cat >> backend/tests/unit/test_services.py <<'T'


def test_a_number_is_itself() -> None:
    assert int("3") == 3
T
cat > frontend/tests/unit/words.test.ts <<'T'
import { expect, it } from 'vitest'

it('keeps the words of a line apart', () => {
  expect('a b'.split(' ')).toEqual(['a', 'c'])
})
T
run() { # run <name> <arguments>: keeps the lines, shows them short
  "${VERIFY[@]}" "${@:2}" > "$KEPT/$1.jsonl" 2> "$KEPT/$1.err"; code=$?
  jq -c 'del(.commands)' "$KEPT/$1.jsonl" | cut -c1-600; cat "$KEPT/$1.err"
}
steps() { jq -r 'select(.step and .ok != null) | "\(.step)=\(.ok)"' "$KEPT/$1.jsonl" | tr '\n' ' '; }
"${VERIFY[@]}" --own --list-steps | tail -1 | jq -c '{runs, notInstalled, ownTestsLeftOut, testsOfNoStep}'
run own --own
note "own: exit $code"
holds "the builder's run finds the wrong test" test "$code" = 1
holds "and names it" grep -q 'keeps the words of a line apart' "$KEPT/own.jsonl"
sed -i "s/'a', 'c'/'a', 'b'/" frontend/tests/unit/words.test.ts
run after --own --after-fix
note "own --after-fix: exit $code"
holds "after the fix it counts" test "$code $(tail -1 "$KEPT/after.jsonl" | jq .final)" = "0 true"
run check --check
note "check: exit $code"
holds "the validator's check counts" test "$code $(tail -1 "$KEPT/check.jsonl" | jq .final)" = "0 true"
holds "the picture spec ran in it" grep -q 'frontend-own-pictures' "$KEPT/check.jsonl"
holds "no container is left" test -z "$(docker ps --quiet)"
cp -r research/delivery/logs "$KEPT/logs"
end
