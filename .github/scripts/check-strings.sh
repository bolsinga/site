#!/usr/bin/env bash
# Checks that no tracked string catalog keeps a key Xcode marked stale, which only its editor reports.
# Usage: check-strings.sh [repository root]
set -uo pipefail

root="${1:-.}"
status=0

# Xcode writes each key at four spaces and its extraction state at six.
stale_keys() {
  awk '
    /^    ".*" : \{$/ { key = $0; sub(/^    "/, "", key); sub(/" : \{$/, "", key) }
    /^      "extractionState" : "stale"/ { print key }
  ' "$1"
}

while IFS= read -r -d '' catalog; do
  while IFS= read -r key; do
    echo "::error file=$catalog::stale key: $key"
    status=1
  done < <(stale_keys "$root/$catalog")
done < <(git -C "$root" ls-files -z -- '*.xcstrings')

if [[ $status -ne 0 ]]; then
  echo "No code uses these keys any more. Remove them from the catalog, or use them again."
fi
exit $status
