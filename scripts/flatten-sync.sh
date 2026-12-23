#!/usr/bin/env bash
# flatten-sync — mirror the ~/dots submodule pins into depot's top-level
# flattened submodules.
#
# Reads the .gitmodules of the dots checkout (default $HOME/dots), maps
# every <pkg>/.local/share/<repo> entry to a flat top-level submodule in
# depot, rewrites .gitmodules, re-pins the gitlinks to the exact commits
# checked out in ~/dots, moves the local checkouts along, and commits.
#
# Usage:
#   scripts/flatten-sync.sh            # sync + commit locally
#   scripts/flatten-sync.sh --push     # sync + commit + push
#   DOTS=/somewhere/else scripts/flatten-sync.sh
set -euo pipefail

DOTS="${DOTS:-$HOME/dots}"
PUSH=0
[ "${1:-}" = "--push" ] && PUSH=1

# anchor to the depot checkout that owns this script, NOT to whatever
# directory the caller happened to be standing in
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1

[ -d "$DOTS" ] || { echo "fatal: $DOTS is not a directory" >&2; exit 1; }
# submodule worktrees legitimately lag the pins a sync is about to move —
# only genuine top-level dirt blocks a sync
[ -z "$(git status --porcelain --ignore-submodules=all)" ] || { echo "fatal: depot tree is dirty" >&2; exit 1; }

DOTS_SHA=$(git -C "$DOTS" rev-parse --short HEAD)

# --- collect the pins from ~/dots --------------------------------------------
# .gitmodules sections: [submodule "<arbitrary>"] with path/url/branch.
# The flat name is the final path component.
declare -a ORDER=()
declare -A URL=() SHA=() BRANCH=()
while IFS='	' read -r path url branch; do
    name="${path##*/}"
    ORDER+=("$name")
    URL[$name]="$url"
    BRANCH[$name]="$branch"
    sha=$(git -C "$DOTS" ls-files -s "$path" | awk '{print $2}')
    [ -n "$sha" ] || { echo "fatal: $path has no gitlink in ~/dots" >&2; exit 1; }
    SHA[$name]="$sha"
done < <(python3 - "$DOTS/.gitmodules" <<'EOF'
import configparser, sys
cp = configparser.ConfigParser()
cp.read(sys.argv[1])
for s in cp.sections():
    print("\t".join((cp[s]["path"], cp[s]["url"], cp[s].get("branch", "").strip())))
EOF
)

# --- rewrite .gitmodules -------------------------------------------------------
{
    for n in "${ORDER[@]}"; do
        printf '[submodule "%s"]\n' "$n"
        printf '\tpath = %s\n' "$n"
        printf '\turl = %s\n' "${URL[$n]}"
        [ -n "${BRANCH[$n]}" ] && printf '\tbranch = %s\n' "${BRANCH[$n]}"
    done
} > .gitmodules

# --- re-pin gitlinks that moved -------------------------------------------------
changed=""
new_entry=""
for n in "${ORDER[@]}"; do
    cur=$(git ls-files -s "$n" | awk '{print $2}')
    next="${SHA[$n]}"
    if [ "$cur" != "$next" ]; then
        git update-index --add --cacheinfo "160000,$next,$n"
        git -c submodule.recurse=false submodule update --init "$n" >/dev/null
        echo "bumped $n: ${cur:-new} -> $next"
        changed+="$n "
        new_entry=1
    else
        git -c submodule.recurse=false submodule update --init "$n" >/dev/null
    fi
done

# brand-new submodule: nothing in the index yet — add its gitlink too
if [ -z "$changed" ]; then
    for n in "${ORDER[@]}"; do
        cur=$(git ls-files -s "$n" | awk '{print $2}')
        if [ -z "$cur" ]; then
            git update-index --add --cacheinfo "160000,${SHA[$n]},$n"
            changed+="$n (new) "
        fi
    done
fi

echo "dots HEAD: $DOTS_SHA (${#ORDER[@]} submodules)"

if [ -z "$changed" ] && git diff --quiet -- .gitmodules; then
    echo "depot already matches ~/dots"
    [ "$PUSH" = 1 ] && git push --quiet || true
    exit 0
fi

git add .gitmodules
git commit -q --no-verify -m "flatten-sync: ${changed% } (~/dots@${DOTS_SHA})"
[ "$PUSH" = 1 ] && git push --quiet
echo "committed flatten-sync (~/dots@${DOTS_SHA})"
