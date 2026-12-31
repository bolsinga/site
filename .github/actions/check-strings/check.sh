#!/usr/bin/env bash
# Checks that no tracked string catalog keeps a key Xcode marked stale, which only its editor reports.
# Usage: check.sh [repository root]
set -uo pipefail

root="${1:-.}"
status=0

while IFS= read -r -d '' catalog; do
  if ! stale=$(jq -r '.strings | to_entries[] | select(.value.extractionState == "stale") | .key' "$root/$catalog"); then
    echo "::error file=$catalog::could not read the string catalog"
    status=1
    continue
  fi
  while IFS= read -r key; do
    [[ -n $key ]] || continue
    echo "::error file=$catalog::stale key: $key"
    status=1
  done <<< "$stale"
done < <(git -C "$root" ls-files -z -- '*.xcstrings')

if [[ $status -ne 0 ]]; then
  echo "No code uses these keys any more. Remove them from the catalog, or use them again."
fi
exit $status
