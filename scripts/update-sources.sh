#!/usr/bin/env bash
# Rewrite pkgs/<package>/sources.json from the latest upstream GitHub release.
# nix-update rewrites one src hash; these packages hold one hash per system.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/update-sources.sh [--dry-run] <package>

Reads pkgs/<package>/sources.json, looks up the latest release of its "github"
repository, puts that version into every system's URL, and writes back the new
version and hashes. --dry-run prints the JSON instead of writing it.
EOF
}

die() {
  echo "update-sources: $*" >&2
  exit 1
}

dry_run=false
case "${1:-}" in
  -h | --help) usage; exit 0 ;;
  --dry-run) dry_run=true; shift ;;
esac
[[ $# -eq 1 ]] || { usage >&2; exit 2; }

file="$(cd "$(dirname "$0")/.." && pwd)/pkgs/$1/sources.json"
[[ -f $file ]] || die "no ${file#"$PWD"/}; write the first one by hand"

old=$(jq -r .version "$file")
repo=$(jq -r .github "$file")

auth=()
[[ -n "${GITHUB_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
new=$(curl -fsSL ${auth[@]+"${auth[@]}"} "https://api.github.com/repos/$repo/releases/latest" |
  jq -r '.tag_name | ltrimstr("v")')
[[ -n $new && $new != null ]] || die "could not read the latest release of $repo"

json=$(jq --arg old "$old" --arg new "$new" \
  '.version = $new | .systems |= map_values(.url |= (split($old) | join($new)))' "$file")

for system in $(jq -r '.systems | keys[]' <<<"$json"); do
  url=$(jq -r --arg s "$system" '.systems[$s].url' <<<"$json")
  hash=$(nix store prefetch-file --json "$url" | jq -r .hash)
  json=$(jq --arg s "$system" --arg h "$hash" '.systems[$s].hash = $h' <<<"$json")
done

if $dry_run; then
  echo "$json"
else
  echo "$json" >"$file"
  echo "$1 $old -> $new"
fi
