#!/usr/bin/env bash
# nix-update rewrites one src hash; these packages hold one hash per system.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/update-sources.sh [--dry-run | --latest] <package>

Reads pkgs/<package>/sources.json, fetches its "latest.url" and applies its
"latest.jq" to get the upstream version, puts that version into every system's
URL, and writes back the new version and hashes. --dry-run prints the JSON
instead of writing it. --latest prints only the upstream version.
EOF
}

die() {
  echo "update-sources: $*" >&2
  exit 1
}

mode="write"
case "${1:-}" in
  -h | --help) usage; exit 0 ;;
  --dry-run) mode=dry-run; shift ;;
  --latest) mode=latest; shift ;;
esac
[[ $# -eq 1 ]] || { usage >&2; exit 2; }

file="$(cd "$(dirname "$0")/.." && pwd)/pkgs/$1/sources.json"
[[ -f $file ]] || die "no ${file#"$PWD"/}; write the first one by hand"

old=$(jq -r .version "$file")
latest_url=$(jq -r .latest.url "$file")
latest_jq=$(jq -r .latest.jq "$file")
[[ $latest_url != null && $latest_jq != null ]] || die "${file#"$PWD"/} has no latest.url and latest.jq"

auth=()
[[ -n "${GITHUB_TOKEN:-}" && $latest_url == https://api.github.com/* ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
new=$(curl -fsSL ${auth[@]+"${auth[@]}"} "$latest_url" | jq -r "$latest_jq")
[[ -n $new && $new != null ]] || die "could not read the latest version from $latest_url"
[[ $mode == latest ]] && { echo "$new"; exit 0; }

json=$(jq --arg old "$old" --arg new "$new" \
  '.version = $new | .systems |= map_values(.url |= (split($old) | join($new)))' "$file")

for system in $(jq -r '.systems | keys[]' <<<"$json"); do
  url=$(jq -r --arg s "$system" '.systems[$s].url' <<<"$json")
  hash=$(nix store prefetch-file --json "$url" | jq -r .hash)
  json=$(jq --arg s "$system" --arg h "$hash" '.systems[$s].hash = $h' <<<"$json")
done

if [[ $mode == dry-run ]]; then
  echo "$json"
else
  echo "$json" >"$file"
  echo "$1 $old -> $new"
fi
