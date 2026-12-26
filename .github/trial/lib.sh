# What every trial begins with: `. .github/trial/lib.sh`. The results stand in the job's summary, one line each.
set -u
ROOT=$(pwd)
TEMP=${RUNNER_TEMP:-$(mktemp -d)}
KEPT="$TEMP/kept"
RESULTS="$TEMP/results.txt"
mkdir -p "$KEPT"
: > "$RESULTS"
note() { echo "$(date -u +%T) $*" | tee -a "$RESULTS"; }
# expect <exit code> <what it proves> <text the output must contain, or -> <command ...>
expect() {
  local want=$1 why=$2 text=$3 out got
  shift 3
  echo "== $why"
  out=$("$@" 2>&1); got=$?
  echo "$out"
  if [ "$got" = "$want" ] && { [ "$text" = - ] || grep -qF -- "$text" <<<"$out"; }; then note "PASS $why"
  else note "FAIL $why: exit $got, wanted $want; text wanted: $text"; fi
}
holds() { if "${@:2}"; then note "PASS $1"; else note "FAIL $1"; fi; }
compose() { docker compose --profile '*' "$@"; }
sql() { compose exec -T postgres psql -v ON_ERROR_STOP=1 -At "$@"; }
value() { sed -n "s/^$1=//p" "${2:-.env}" | tail -1; }
end() {
  cp "$RESULTS" "$KEPT/results.txt"
  { echo '```'; cat "$RESULTS"; echo '```'; } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
  echo; echo '==== results'; cat "$RESULTS"
  ! grep -q ' FAIL ' "$RESULTS"
}
