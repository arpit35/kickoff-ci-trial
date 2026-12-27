# The pictures in a repository with one workspace at the root: nothing of the container may get into the root's packages.
. .github/trial/lib.sh
printf 'packages:\n  - frontend\n' > pnpm-workspace.yaml
jq '{name: "tidepool", private: true, packageManager, engines}' frontend/package.json > package.json
git mv frontend/pnpm-lock.yaml old-lock.yaml
pnpm install --lockfile-only
git rm --quiet --cached old-lock.yaml; rm old-lock.yaml
git add --all
git -c user.name=trial -c user.email=trial@example.test commit --quiet --message 'One workspace'
pnpm install --frozen-lockfile
ls -a node_modules | head -20
before=$(find node_modules frontend/node_modules -maxdepth 2 | sort | sha256sum)
native=$(find node_modules/.pnpm -maxdepth 1 | sort | sha256sum)
expect 0 "the pictures, with one workspace" "passed" pnpm --dir frontend test:visual
holds "the repository is as it was" test -z "$(git status --porcelain)"
git status --short
holds "the packages of this computer are as they were" test "$before" = "$(find node_modules frontend/node_modules -maxdepth 2 | sort | sha256sum)"
holds "also in pnpm's own folder" test "$native" = "$(find node_modules/.pnpm -maxdepth 1 | sort | sha256sum)"
holds "nothing there belongs to somebody else" test -z "$(find node_modules frontend/node_modules ! -user "$(id -u)" -print -quit)"
expect 0 "the tests still run on this computer" "passed" pnpm --dir frontend test
end
