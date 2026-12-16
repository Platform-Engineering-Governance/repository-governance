#!/usr/bin/env bash
set -euo pipefail
ORG=${1:?Uso: sync-branches.sh ORG [--dry-run|--apply]}
MODE=${2:---dry-run}
[[ $ORG =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?$ ]] || { echo 'Organización inválida' >&2; exit 2; }
[[ $MODE == --dry-run || $MODE == --apply ]] || exit 2
ROOT=$(cd "$(dirname "$0")/.." && pwd)
CFG=$ROOT/config/policy.json
base=$(jq -er '.default_branch' "$CFG")
branches=$(jq -er '.branches[]' "$CFG")
repos=$(gh api --paginate "orgs/$ORG/repos?type=all&per_page=100" --jq '.[] | select(.archived == false and .fork == false and .disabled == false and .is_template == false) | .name')
errors=0; pending=0
while IFS= read -r repo; do
  [[ -n $repo ]] || continue
  skip=false
  while IFS= read -r pattern; do
    if [[ $repo == $pattern ]]; then skip=true; break; fi
  done < <(jq -r '.exclude[]' "$CFG")
  if $skip; then continue; fi
  path="repos/$ORG/$repo"
  echo "=== $ORG/$repo ==="
  if ! current=$(gh api "$path" --jq '.default_branch'); then errors=$((errors+1)); continue; fi
  if ! refs=$(gh api --paginate "$path/branches?per_page=100" --jq '.[].name'); then errors=$((errors+1)); continue; fi
  if [[ -z $refs ]]; then echo '[PENDING] Repositorio vacío; requiere primer commit'; pending=$((pending+1)); continue; fi
  source=$base
  if ! grep -Fxq "$base" <<< "$refs"; then source=$current; fi
  if ! sha=$(gh api "$path/git/ref/heads/$source" --jq '.object.sha'); then errors=$((errors+1)); continue; fi
  while IFS= read -r branch; do
    if grep -Fxq "$branch" <<< "$refs"; then echo "[EXISTS] $branch"; continue; fi
    if [[ $MODE == --dry-run ]]; then echo "[PLAN] Crear $branch desde $source"; continue; fi
    if gh api -X POST "$path/git/refs" -f ref="refs/heads/$branch" -f sha="$sha" --silent; then echo "[CREATED] $branch"; else errors=$((errors+1)); fi
  done <<< "$branches"
  if [[ $current != "$base" ]]; then
    if [[ $(jq -r '.change_existing_default' "$CFG") != true ]]; then echo "[REVIEW] Default actual: $current"; continue; fi
    if [[ $MODE == --dry-run ]]; then echo "[PLAN] Default: $base"; continue; fi
    if gh api "$path/git/ref/heads/$base" --silent && gh api -X PATCH "$path" -f default_branch="$base" --silent; then echo "[DEFAULT] $base"; else errors=$((errors+1)); fi
  fi
done <<< "$repos"
echo "Errores: $errors | Pendientes vacíos: $pending"
[[ $errors == 0 ]]
