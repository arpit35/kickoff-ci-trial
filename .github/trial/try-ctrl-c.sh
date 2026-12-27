# stack-try.mjs stopped with Ctrl+C: while images are pulled, while services start, and while the app is built.
. .github/trial/lib.sh
press() { python3 .github/trial/ctrl-c.py "$1" node infra/docker/stack-try.mjs; }
expect 1 "stopped while images are pulled" "it was stopped" press 'Pull'
holds "nothing is left" nothing_left -try-
node infra/docker/init-env.mjs; docker compose --profile "*" pull --quiet --ignore-buildable; rm .env
expect 1 "stopped while services start" "it was stopped" press '(Started|Waiting)'
holds "nothing is left of that either" nothing_left -try-
expect 1 "stopped while an app is built" "it was stopped" press '(load build definition|exporting|RUN)'
holds "nor of that" nothing_left -try-
end
