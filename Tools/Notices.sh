#!/bin/sh
set -eu
# Run after resolving the locked packages, before archiving the application.
cd "$(dirname "$0")/.."
out=Sources/ThirdPartyNotices.txt
{
    echo 'Pigeon • Third-party software'
    echo 'See the project license for Pigeon itself. Speech weights download separately.'
    for package in .build/SourcePackages/checkouts/*; do
        [ -d "$package" ] || continue
        for license in "$package"/LICENSE* "$package"/NOTICE*; do
            [ -f "$license" ] || continue
            printf '\n----- %s / %s -----\n\n' "$(basename "$package")" "$(basename "$license")"
            cat "$license"
        done
    done
} > "$out"
