# The scanners as programs of this machine, in the versions that CI uses. Sourced.
for pair in GITLEAKS:gitleaks:/usr/bin/gitleaks TRIVY:trivy:/usr/local/bin/trivy; do
  IFS=: read -r name program path <<< "$pair"
  id=$(docker create "$(sed -n "s/^  ${name}_IMAGE: //p" .github/workflows/security.yml)")
  docker cp --quiet "$id:$path" "$TEMP/$program" && sudo install -m 755 "$TEMP/$program" /usr/local/bin/
  docker rm --force "$id" > /dev/null
done
uv tool install --quiet "semgrep==$(sed -n 's/^  SEMGREP_IMAGE: .*:\([0-9.]*\)@.*/\1/p' .github/workflows/security.yml)"
export PATH="$HOME/.local/bin:$PATH"
gitleaks version; trivy --version | head -1; semgrep --version
(cd frontend && pnpm install --frozen-lockfile && pnpm exec playwright install --with-deps chromium)
