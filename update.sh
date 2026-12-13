#!/usr/bin/env bash
set -euo pipefail
# The flake runs this script from the read-only Nix store.
cd "${1:-$(dirname "$0")}"

release=$(curl -fsSL https://api.github.com/repos/anomalyco/opencode-rune/releases/latest)
version=$(jq -er '.tag_name | capture("^v(?<version>[0-9]+\\.[0-9]+\\.[0-9]+-dev-[0-9]+)$").version' <<< "$release")

prefetch() {
  local name="OpenCode-Rune-$version-linux-$1.tar.zst" digest
  digest=$(jq -er --arg name "$name" '.assets[] | select(.name == $name) | .digest' <<< "$release")
  nix store prefetch-file --json --expected-hash "$digest" \
    "https://github.com/anomalyco/opencode-rune/releases/download/v$version/$name" | jq -er .hash
}

# Only replace the pin once both Linux downloads have been verified.
arm64=$(prefetch arm64)
x64=$(prefetch x64)
jq -n --arg version "$version" --arg arm64 "$arm64" --arg x64 "$x64" \
  '{version: $version, hashes: {$arm64, $x64}}' > release.json
