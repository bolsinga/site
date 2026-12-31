#!/usr/bin/env bash
# Runs the format, boundaries and strings checks at once, then prints each one's output and fails if any failed.
# Usage: linux-checks.sh [repository root]
set -uo pipefail

root=$(cd "${1:-.}" && pwd)
scripts=$(cd "$(dirname "$0")" && pwd)
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT

# The container's user doesn't own the checkout, so git needs to be told it is safe.
if [[ -n ${GITHUB_ACTIONS:-} ]]; then
  git config --global --add safe.directory "$root"
fi

checks=(format boundaries strings)
pids=()
for check in "${checks[@]}"; do
  bash "$scripts/check-$check.sh" "$root" > "$logs/$check.log" 2>&1 &
  pids+=($!)
done

status=0
for i in "${!checks[@]}"; do
  check=${checks[$i]}
  if wait "${pids[$i]}"; then result=passed; else result=failed; status=1; fi
  echo "::group::$check $result"
  cat "$logs/$check.log"
  echo "::endgroup::"
  if [[ $result == failed ]]; then
    echo "::error::The $check check failed. Its output is in the $check group above."
  fi
done
exit $status
