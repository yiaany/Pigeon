#!/bin/bash
# Publish a signed release from the current main commit. Keys stay in Keychain.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=yiaany/Pigeon
commit=$(git rev-parse HEAD)
version=$(awk '/^    MARKETING_VERSION:/ {print $2}' project.yml)
tag="v$version"
out="build/$tag"
notes="docs/releases/$version.md"
[[ -s "$notes" && -z "$(git status --porcelain)" ]] || { echo "Check release notes and working tree." >&2; exit 1; }
[[ "$(gh api "repos/$repo/commits/main" --jq .sha)" == "$commit" ]] || { echo "Push the reviewed main commit first." >&2; exit 1; }
python3 Tools/verify_release.py "$out" "$tag"
gh release create "$tag" --repo "$repo" --draft --target "$commit" \
  --title "Pigeon $version · Offline dictation for Mac" --notes-file "$notes" \
  "$out/Pigeon-$version-arm64.dmg" "$out/SHA256SUMS" "$out/appcast.xml"
gh workflow run release.yml --repo "$repo" --ref main -f tag="$tag"
