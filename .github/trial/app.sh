# The app's own commands, and what the images get of its code.
. .github/trial/lib.sh
pnpm --dir frontend install --frozen-lockfile
(cd frontend && pnpm exec playwright install --with-deps chromium)
expect 0 "unit, component and guard tests" "passed" pnpm --dir frontend test
expect 0 "types" - pnpm --dir frontend typecheck
expect 0 "lint" - pnpm --dir frontend lint
expect 0 "the app opens, and axe finds nothing" "passed" pnpm --dir frontend exec playwright test e2e/opens.spec.ts e2e/a11y.spec.ts --project=chromium-desktop --reporter=line
WEB=(--dockerfile infra/docker/web.Dockerfile --files "frontend/src/**" "frontend/*.ts")
expect 0 "the web image gets what it imports" - node research/delivery/tools/image-imports.mjs "${WEB[@]}"
expect 0 "the server's image too" - node research/delivery/tools/image-imports.mjs --dockerfile infra/docker/api.Dockerfile --files "backend/{apps,libs}/*/src/**/*.py"
mkdir -p shared && echo 'export const price = 3' > shared/price.ts
echo "import '../../shared/price'" >> frontend/src/main.tsx
expect 1 "an import from a folder that the image does not get" "shared/price.ts" node research/delivery/tools/image-imports.mjs "${WEB[@]}"
end
