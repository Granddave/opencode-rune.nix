#!/usr/bin/env bash
set -euo pipefail
# The flake runs this script from the read-only Nix store.
cd "${1:-$(dirname "$0")}"

base=https://opencode.ai/files/bin
latest=https://opencode.ai/update/api/dev/desktop/opencode
redirect=$(curl -fsSI -o /dev/null -w '%{redirect_url}' "$latest/opencode-desktop-linux-amd64.deb")
version=${redirect#"$base/"}
version=${version%/opencode-desktop-linux-amd64.deb}
if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+-dev-[0-9]+$ ]]; then
  echo "Unexpected desktop redirect: $redirect" >&2
  exit 1
fi

prefetch() {
  nix store prefetch-file --json "$base/$version/opencode-desktop-linux-$1.deb" | jq -er .hash
}

# Pin both architectures to the same build, even during a rollout.
arm64=$(prefetch arm64)
amd64=$(prefetch amd64)
jq -n --arg version "$version" --arg arm64 "$arm64" --arg amd64 "$amd64" \
  '{version: $version, hashes: {$arm64, $amd64}}' > release.json
