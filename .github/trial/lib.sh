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
# nothing_left <name of the project that was tried, a pattern>: no container, volume, network, image or project of it.
nothing_left() {
  local left
  left=$(
    docker compose ls --all --format json | jq -r '.[].Name'
    docker ps --all --format '{{.Names}}'
    docker volume ls --format '{{.Name}}'
    docker network ls --format '{{.Name}}'
    docker images --format '{{.Repository}}'
  )
  if grep -E -- "$1" <<<"$left"; then return 1; fi
}
skill() {
  [ -d "$TEMP/skill" ] || { mkdir "$TEMP/skill" && tar xzf "$ROOT/.github/trial/skill.tgz" -C "$TEMP/skill"; }
  SKILL="$TEMP/skill/skills/project-kickoff"
}
# variant <folder> <pieces as JSON, or -> <modules>: a new project from the skill, committed, as the current folder.
variant() {
  skill
  node "$ROOT/.github/trial/variant.mjs" "$SKILL" "$1" "$2" "$3"
  cd "$1"
  git init --quiet --initial-branch main
  git config user.name trial; git config user.email trial@example.test
  git add --all; git commit --quiet --message 'Set up'
}
