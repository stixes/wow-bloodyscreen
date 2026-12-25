#!/usr/bin/env bash
# Build the package and check the metadata asset used by WowUp.
set -euo pipefail
cd "$(dirname "$0")/.."

toc=BloodyScreenForever/BloodyScreenForever.toc
version=$(sed -n 's/^## Version: *//p' "$toc" | tr -d '\r')
interface=$(sed -n 's/^## Interface: *//p' "$toc" | tr -d '\r')
zip="dist/BloodyScreenForever-${version}.zip"

tools/package.sh >/dev/null
[[ -f "$zip" ]] || { echo "FAIL: package was not created: $zip" >&2; exit 1; }
[[ -f dist/release.json ]] || { echo "FAIL: dist/release.json was not created" >&2; exit 1; }

jq -e \
    --arg name "BloodyScreenForever" \
    --arg version "$version" \
    --arg filename "${zip##*/}" \
    --argjson interface "$interface" '
    (keys == ["releases"]) and
    (.releases | type == "array") and
    (.releases | length == 1) and
    (.releases[0] | keys == ["filename", "metadata", "name", "nolib", "version"]) and
    (.releases[0].name == $name) and
    (.releases[0].version == $version) and
    (.releases[0].filename == $filename) and
    (.releases[0].nolib == false) and
    (.releases[0].metadata | type == "array") and
    (.releases[0].metadata | length == 1) and
    (.releases[0].metadata[0] | keys == ["flavor", "interface"]) and
    (.releases[0].metadata[0].flavor == "forever") and
    (.releases[0].metadata[0].interface | type == "number") and
    (.releases[0].metadata[0].interface == $interface)
' dist/release.json >/dev/null || {
    echo "FAIL: release metadata does not match the package and TOC" >&2
    exit 1
}

echo "PASS: release metadata matches $zip (Interface $interface, flavor forever)"
