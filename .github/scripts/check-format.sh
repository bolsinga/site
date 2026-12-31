#!/usr/bin/env bash
# Fails if swift-format would change a file or lint reports a warning. Formats the files in place.
# Usage: check-format.sh [repository root]
set -uo pipefail

cd "${1:-.}" || exit 1
paths=(Sources SiteKit/Sources SiteKit/Tests SiteKit/Package.swift Tests SiteWidgets Clip Builder BuilderTests)

swift format --version
swift format format --in-place --recursive "${paths[@]}"
if ! git diff --exit-code -- "${paths[@]}"; then
  echo "::error::swift-format changed files. Run: xcrun swift-format format --in-place --recursive ${paths[*]}"
  exit 1
fi
if ! swift format lint --strict --recursive "${paths[@]}"; then
  echo "::error::swift-format lint found problems. Fix them, or mark a deliberate one with // swift-format-ignore: <Rule>."
  exit 1
fi
