#!/usr/bin/env bash
set -euo pipefail
ORG=${1:?Indicar organizacion}
MODE=${2:---dry-run}
[[ $ORG =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?$ ]] || { echo 'Organización inválida' >&2; exit 2; }
[[ $MODE == --dry-run || $MODE == --apply ]] || exit 2
ROOT=$(cd "$(dirname "$0")/.." && pwd)
if [[ $(jq -r '.rulesets_enabled' "$ROOT/config/policy.json") != true ]]; then echo '[SKIP] Rulesets deshabilitados'; exit 0; fi
all=$(gh api --paginate "orgs/$ORG/rulesets?per_page=100" --jq '.[]' | jq -s '.')
for file in "$ROOT"/config/ruleset-*.json; do
  name=$(jq -er '.name' "$file")
  ids=$(jq -r --arg name "$name" '.[] | select(.name == $name) | .id' <<< "$all")
  if [[ $ids == *$'\n'* ]]; then echo "Nombre ambiguo: $name" >&2; exit 1; fi
  method=POST; endpoint="orgs/$ORG/rulesets"
  if [[ -n $ids ]]; then method=PUT; endpoint="$endpoint/$ids"; fi
  echo "[$MODE] $method $name"
  if [[ $MODE == --apply ]]; then gh api -X "$method" "$endpoint" --input "$file" --silent; fi
done
