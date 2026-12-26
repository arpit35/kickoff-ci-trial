# A release whose script is killed at each step, and the two ways out of it; and a host where nothing ran before.
. .github/trial/shop.sh
build one two slow
# ---- Nothing runs here yet.
expect 0 "Compose is content that nothing runs" - docker compose ps --all --quiet api worker web
holds "and says no line" test -z "$(docker compose ps --all --quiet api worker web)"
expect 0 "the first release of all, on an empty host" "nothing becomes" $R release --local --image "api=$(id one)" --image "web=$(id one)"
holds "it serves in api" runs api one
holds "it serves in web" runs web one
expect 1 "there is no way back from it" "not known what" $R rollback

killed() { # <what the log shows before the kill> <the images>
  local until=$1; shift
  $R release --local "$@" > "$TEMP/cut.txt" 2>&1 & local pid=$!
  case $until in
    two) until [ "$(count api)" -eq 2 ] || ! kill -0 $pid 2> /dev/null; do sleep 0.2; done ;;
    *) until grep -q "$until" "$TEMP/cut.txt" || ! kill -0 $pid 2> /dev/null; do sleep 0.2; done ;;
  esac
  kill -9 $pid; wait $pid 2> /dev/null; sleep 2
  cat "$TEMP/cut.txt"; docker compose ps --all
}
serves() { # <service> <version> : alone, and healthy
  runs "$1" "$2" && [ "$(docker compose ps --all --quiet "$1" | wc -l)" -eq 1 ]
}
serves_alone() { runs "$1" "$2" && [ "$(docker compose ps --status running --quiet "$1" | wc -l)" -eq 1 ]; }
for way in rollback again; do
  out() { if [ $way = rollback ]; then $R rollback; else $R release --local "$@"; fi; }
  wanted() { if [ $way = rollback ]; then echo one; else echo "$1"; fi; }

  killed two --image "api=$(id slow)"
  holds "$way: killed while the new one starts: two of api stand there" test "$(count api)" -eq 2
  expect 0 "$way: that ends it" "released" out --image "api=$(id slow)"
  holds "$way: one api, the right one" serves api "$(wanted slow)"
  holds "$way: one worker, the right one" serves worker "$(wanted slow)"
  $R release --local --image "api=$(id one)" > /dev/null; $R release --again --local --image "api=$(id one)" > /dev/null
  holds "$way: version one everywhere again" serves api one

  killed two --image "api=$(id slow)"
  # As after a power cut before the new one was ready: none of it runs, and it stands there.
  docker kill $(docker ps --quiet --filter "ancestor=$(id slow)") > /dev/null; docker compose ps --all
  if [ $way = rollback ]; then
    expect 1 "a rehearsal is refused after that" "End it first" $R rehearse
    expect 0 "rollback: cut off before it served: nothing goes a version too far" "still serves" $R rollback
  else expect 0 "again: cut off before it served: that ends it" "released" out --image "api=$(id slow)"; fi
  docker compose restart api worker > /dev/null 2>&1; sleep 3
  holds "$way: one api, the right one, also after a restart by hand" serves api "$(wanted slow)"
  holds "$way: one worker too" serves worker "$(wanted slow)"
  $R release --local --image "api=$(id one)" > /dev/null; $R release --again --local --image "api=$(id one)" > /dev/null

  killed "ready, and serving" --image "api=$(id two)"
  # The old one was stopped already, so to release it once more is nothing to do; what stands still goes with the next one.
  expect 0 "$way: killed while it was watched: that ends it" - out --image "api=$(id two)" --image "web=$(id one)"
  holds "$way: one api serves afterwards" serves_alone api "$(wanted two)"
  $R release --local --image "api=$(id one)" > /dev/null
  holds "$way: version one everywhere once more" serves api one

  killed "ready, and serving" --image "web=$(id two)"
  expect 0 "$way: killed after a change in place: that ends it" - out --image "web=$(id two)"
  holds "$way: one web afterwards" serves web "$(wanted two)"
  $R release --local --image "web=$(id one)" > /dev/null
done
end
