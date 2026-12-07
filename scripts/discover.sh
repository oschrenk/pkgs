#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

auth=()
[[ -n "${GITHUB_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")

latest_release() {
  curl -fsSL ${auth[@]+"${auth[@]}"} "https://api.github.com/repos/$1/releases/latest" |
    jq -r '.tag_name | ltrimstr("v")'
}

branch_head() {
  local ref=HEAD
  [[ -n $2 ]] && ref="refs/heads/$2"
  git ls-remote "https://github.com/$1" "$ref" | cut -f1
}

# A failed lookup counts as an update, so a broken check never silences a package.
needs_update() {
  local package=$1 info=$2 args version rev repo head latest branch
  args=$(jq -r '.args | join(" ")' <<<"$info")
  version=$(jq -r .version <<<"$info")
  rev=$(jq -r '.rev // ""' <<<"$info")
  if [[ -f pkgs/$package/sources.json ]]; then
    latest=$(scripts/update-sources.sh --latest "$package") || { echo "$package: cannot read its latest version" >&2; return 0; }
    echo "$package: latest is $latest, pinned $version" >&2
    [[ $latest != "$version" ]]
    return
  fi
  repo=$(jq -r '.url // ""' <<<"$info" | grep -oE 'github\.com/[^/]+/[^/]+' | cut -d/ -f2-3 || true)

  case " $args " in
    *" --version=skip "*) echo "$package: pinned with --version=skip" >&2; return 1 ;;
  esac
  [[ -n $repo ]] || { echo "$package: no GitHub repository found, checking anyway" >&2; return 0; }

  case " $args " in
    *" --version=branch"*)
      branch=$(grep -oE -- '--version=branch(=[^ ]+)?' <<<"$args" | sed -n 's/^--version=branch=\{0,1\}//p')
      head=$(branch_head "$repo" "$branch") && [[ -n $head ]] || { echo "$package: cannot read $repo ${branch:-HEAD}" >&2; return 0; }
      echo "$package: $repo ${branch:-HEAD} is $head, pinned $rev" >&2
      [[ $head != "$rev" ]]
      ;;
    *)
      latest=$(latest_release "$repo") && [[ -n $latest && $latest != null ]] || { echo "$package: cannot read $repo latest release" >&2; return 0; }
      echo "$package: $repo latest release is $latest, pinned $version" >&2
      [[ $latest != "$version" ]]
      ;;
  esac
}

packages=$(nix eval --json .#packages --apply 'ps:
  let
    info = system: builtins.mapAttrs (_: p: {
      version = p.version;
      args = p.nixUpdateArgs or [ ];
      rev = p.src.rev or null;
      url = p.src.url or null;
    }) (removeAttrs ps.${system} [ "opnix" ]);
  in
  { darwin = info "aarch64-darwin"; linux = info "aarch64-linux"; }')

matrix='[]'
for package in $(jq -r '(.darwin + .linux) | keys[]' <<<"$packages"); do
  info=$(jq -c --arg p "$package" '.linux[$p] // .darwin[$p]' <<<"$packages")
  needs_update "$package" "$info" || continue
  if jq -e --arg p "$package" '.linux | has($p)' <<<"$packages" >/dev/null; then
    runner=ubuntu-24.04-arm
  else
    runner=macos-latest
  fi
  matrix=$(jq -c --arg p "$package" --arg r "$runner" '. + [{package: $p, runner: $r}]' <<<"$matrix")
done
echo "$matrix"
