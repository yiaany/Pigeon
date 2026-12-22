#!/bin/bash
# Package a signed build. Keep signing keys in the login keychain.
set -euo pipefail
cd "$(dirname "$0")/.."
app="${1:-.build/Build/Products/Release/Pigeon.app}"
[[ "$(basename "$app")" == Pigeon.app ]] || { echo "Expected a Pigeon.app bundle" >&2; exit 1; }
app="$(cd "$app" && pwd)"
info="$app/Contents/Info.plist"
version=$(plutil -extract CFBundleShortVersionString raw "$info")
account=dev.yiaany.Pigeon
sparkle=.build/SourcePackages/artifacts/sparkle/Sparkle/bin
repo=https://github.com/yiaany/Pigeon
base="Pigeon-$version-arm64"
mkdir -p .build/distribution build
stage=$(mktemp -d "$PWD/.build/distribution/release.XXXXXXXX")
codesign --verify --deep --strict "$app"
test "$(plutil -extract SUPublicEDKey raw "$info")" = "$("$sparkle/generate_keys" --account "$account" -p)"
swift -module-cache-path .build/ModuleCache.noindex Tools/DiskArtwork.swift
.build/packaging/bin/dmgbuild -s Tools/dmg.py -Dapp="$app" Pigeon "$stage/$base.dmg"
hdiutil verify "$stage/$base.dmg"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$stage/$base.dmg" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$stage/$base.dmg"
  xcrun stapler validate "$stage/$base.dmg"
else
  echo "No Apple notarization. Disclose the Gatekeeper warning in release notes." >&2
fi
cp "docs/releases/$version.html" "$stage/$base.html"
"$sparkle/generate_appcast" --account "$account" --embed-release-notes \
  --download-url-prefix "$repo/releases/download/v$version/" "$stage"
"$sparkle/sign_update" --account "$account" --verify "$stage/appcast.xml"
signature=$(xmllint --xpath 'string(//enclosure/@*[local-name()="edSignature"])' "$stage/appcast.xml")
test -n "$signature"
"$sparkle/sign_update" --account "$account" --verify "$stage/$base.dmg" "$signature"
grep -Fq "$repo/releases/download/v$version/$base.dmg" "$stage/appcast.xml"
grep -Fq "$(plutil -extract CFBundleIdentifier raw "$info")" "$stage/appcast.xml"
(cd "$stage" && shasum -a 256 "$base.dmg" appcast.xml > SHA256SUMS)
out="build/v$version"
mkdir -p "$out"
cp "$stage/$base.dmg" "$stage/appcast.xml" "$stage/SHA256SUMS" "$out"
echo "Release assets in $out"
