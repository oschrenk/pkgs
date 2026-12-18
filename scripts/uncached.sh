#!/usr/bin/env bash
# Print the Build matrix: per system, the packages whose output is not in the cache.
set -euo pipefail
cd "$(dirname "$0")/.."

cache=https://oschrenk.cachix.org

outputs=$(nix eval --json .#packages --apply 'ps:
  let
    licenses = p: let l = p.meta.license or [ ]; in if builtins.isList l then l else [ l ];
    free = p: builtins.all (l: l.free or true) (licenses p);
    # A release binary needs no build: consumers fetch it from upstream.
    binary = p: builtins.any (s: s.shortName or "" == "binaryNativeCode") (p.meta.sourceProvenance or [ ]);
  in
  builtins.mapAttrs (_: builtins.mapAttrs (_: p:
    if !free p then "unfree" else if binary p then "binary" else p.outPath)) {
    inherit (ps) aarch64-darwin aarch64-linux;
  }')

matrix='[]'
for system in $(jq -r 'keys[]' <<<"$outputs"); do
  missing=()
  for package in $(jq -r --arg s "$system" '.[$s] | keys[]' <<<"$outputs"); do
    path=$(jq -r --arg s "$system" --arg p "$package" '.[$s][$p]' <<<"$outputs")
    if [[ $path != /* ]]; then
      echo "$system $package: skipped ($path)" >&2
      continue
    fi
    hash=$(basename "$path" | cut -d- -f1)
    if curl -fsS -o /dev/null "$cache/$hash.narinfo" 2>/dev/null; then
      echo "$system $package: cached" >&2
    else
      echo "$system $package: missing $path" >&2
      missing+=("$package")
    fi
  done
  [[ ${#missing[@]} -gt 0 ]] || continue
  case $system in
    aarch64-darwin) runner=macos-latest ;;
    aarch64-linux) runner=ubuntu-24.04-arm ;;
  esac
  matrix=$(jq -c --arg s "$system" --arg r "$runner" --arg a "${missing[*]}" \
    '. + [{system: $s, runner: $r, packages: $a}]' <<<"$matrix")
done
echo "$matrix"
