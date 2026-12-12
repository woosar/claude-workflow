#!/usr/bin/env bash
# Writes a version into .claude-plugin/plugin.json.
# Usage: stamp-version.sh <vMAJOR.MINOR.PATCH>   (run from the repo root)
set -euo pipefail

manifest=".claude-plugin/plugin.json"

if [[ ! "${1:-}" =~ ^v([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
  echo "version '${1:-}' is not vMAJOR.MINOR.PATCH" >&2
  exit 1
fi
version="${BASH_REMATCH[1]}"

if [[ "$(grep -cE '^  "version": "[^"]*",?$' "$manifest")" != 1 ]]; then
  echo "expected exactly one top-level version in $manifest" >&2
  exit 1
fi
sed -E "s/^(  \"version\": \")[^\"]*(\",?)\$/\\1$version\\2/" "$manifest" > "$manifest.tmp"
mv "$manifest.tmp" "$manifest"
