# release.mjs on the local stack: the good one, the broken ones, the way back, a changed secret, broken off with Ctrl+C.
. .github/trial/shop.sh
build one two broken late slow
docker compose up --detach --no-build --wait || exit 2
expect 1 "a way back before the first release is refused" "no release was made here" $R rollback
expect 2 "--local together with --to is wrong use" "go together" $R release --to HEAD --local --image "api=$(id two)"
expect 0 "a good version is released beside and in place" "released" $R release --local --image "api=$(id two)" --image "web=$(id two)"
holds "version two serves in api" runs api two
holds "version two serves in web" runs web two
holds "nothing of the old version is left over" one_each
note "INFO asked api during that release: $(docker compose logs --no-log-prefix probe | grep -c '^got') answers, $(docker compose logs --no-log-prefix probe | grep -c MISSED) missed"
expect 0 "the same version again changes nothing" "nothing to do" $R release --local --image "api=$(id two)" --image "web=$(id two)"
export SECRET=second
expect 0 "a changed secret alone changes nothing yet" "With --again" $R release --local --image "api=$(id two)" --image "web=$(id two)"
holds "the old value is still in api" asks api first secret
expect 0 "with --again the same version starts anew" "released" $R release --again --local --image "api=$(id two)" --image "web=$(id two)"
holds "the new value is in api" asks api second secret
holds "the new value is in web" asks web second secret
holds "and one of each runs" one_each
expect 0 "the rehearsal goes back and forward" "rehearsed: the host is as it was" $R rehearse
holds "after the rehearsal version two serves" runs api two
holds "in web too" runs web two
expect 3 "a version that never gets ready goes back by itself (beside)" "serves again" $R release --local --image "api=$(id broken)"
holds "after it version two serves in api" runs api two
holds "nothing of the broken version is left over" one_each
expect 3 "the same where a port is held (in place)" "serves again" $R release --local --image "web=$(id broken)"
holds "after it version two serves in web" runs web two
expect 3 "a version that breaks while it is watched goes back" "serves again" $R release --local --image "api=$(id late)"
holds "after it version two serves in api again" runs api two
expect 0 "a good release after the failures" "released" $R release --local --image "api=$(id one)"
expect 0 "rollback goes to what it replaced" "released" $R rollback
holds "after the rollback version two serves" runs api two
# Ctrl+C while the new version starts.
$R release --local --image "api=$(id slow)" --image "web=$(id slow)" > "$TEMP/int.txt" 2>&1 & pid=$!
until [ "$(count api)" -eq 2 ] || ! kill -0 $pid 2> /dev/null; do sleep 0.3; done
kill -INT $pid; wait $pid; got=$?; cat "$TEMP/int.txt"
holds "a release that is broken off goes back by itself, exit 3" test "$got" = 3
holds "and version two serves in api" runs api two
holds "alone" one_each
end
