#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export MOCK_LOG="$tmp/log"
cat > "$tmp/gh" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_LOG"
case "$*" in
  *orgs/demo/repos*) printf 'service\nempty\nrepository-governance\n';;
  *repos/demo/service/branches*) printf 'main\ngreen\n';;
  *repos/demo/empty/branches*) :;;
  *repos/demo/service/git/ref/heads/main*) echo abc123;;
  *'POST repos/demo/service/git/refs'*) :;;
  *repos/demo/service*|*repos/demo/empty*) echo main;;
  *) exit 1;;
esac
MOCK
chmod +x "$tmp/gh"
export PATH="$tmp:$PATH"
output=$(bash "$ROOT/scripts/sync-branches.sh" demo --dry-run)
grep -Fq '[PLAN] Crear development desde main' <<< "$output"
grep -Fq '[PENDING]' <<< "$output"
! grep -q 'POST' "$MOCK_LOG"
: > "$MOCK_LOG"
output=$(bash "$ROOT/scripts/sync-branches.sh" demo --apply)
[[ $(grep -c 'POST' "$MOCK_LOG") == 3 ]]
grep -Fq '[CREATED] patch' <<< "$output"
bash "$ROOT/scripts/sync-rulesets.sh" demo --dry-run | grep -Fq '[SKIP]'
echo 'Smoke tests OK'
