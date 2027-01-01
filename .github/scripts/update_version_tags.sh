#!/usr/bin/env bash
# Points each major tag (v1, v2...) and each minor tag (v1.0, v1.1...) to its
# newest version, and `latest` to the newest version of all. Looks at every
# vX.Y.Z tag rather than at the one just pushed: a fix of an old version
# (v1.4.3 after v2.0.0) then moves v1.4, and v1 when it is its newest, but not
# latest. Running it again changes nothing.
#
# Run from a clone that has all the tags and can push to origin.
set -euo pipefail

versions=$(git tag --list | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V || true)
if [ -z "$versions" ]; then
  echo "No vX.Y.Z tag yet: nothing to do."
  exit 0
fi

# point <tag> <version>
point() {
  local commit
  commit=$(git rev-parse "refs/tags/$2^{commit}")
  if [ "$(git rev-parse --quiet --verify "refs/tags/$1^{commit}" || true)" = "$commit" ]; then
    echo "$1 is already $2"
  else
    git push --quiet --force origin "$commit:refs/tags/$1"
    echo "$1 is now $2"
  fi
}

for series in $(cut -d. -f1 <<< "$versions" | uniq) $(cut -d. -f1,2 <<< "$versions" | uniq); do
  point "$series" "$(grep "^${series//./\\.}\." <<< "$versions" | tail -1)"
done
point latest "$(tail -1 <<< "$versions")"
