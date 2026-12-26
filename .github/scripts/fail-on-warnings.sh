#!/usr/bin/env bash
# Runs a build or test command, and fails if it fails or prints a warning.
# Usage: fail-on-warnings.sh command [argument ...]
set -uo pipefail

log=$(mktemp)
trap 'rm -f "$log"' EXIT

"$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}

# A diagnostic is "warning: …" at the start of a line or after a path, not a compiler flag.
if warnings=$(grep -iE '(^|[[:space:]:])warning: ' "$log" | sed -E 's/^[[:space:]]+//' | sort -u); then
  while IFS= read -r line; do
    echo "::error::$line"
  done <<<"$warnings"
  echo "::error::Warnings must not get in. Fix each one above."
  [ "$status" -eq 0 ] && status=1
fi

exit "$status"
