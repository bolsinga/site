#!/usr/bin/env bash
# Fails if the build in an xcodebuild result bundle has a warning or an analyzer warning.
# Usage: check-result-bundle.sh path/to/result.xcresult
set -euo pipefail

results=$(xcrun xcresulttool get build-results --path "$1")

jq -r '(.warnings + .analyzerWarnings)[]
  | "::error::\(.targetName // "build"): \(.message)\(if .sourceURL then " (\(.sourceURL))" else "" end)"' \
  <<<"$results"

count=$(jq '.warningCount + .analyzerWarningCount' <<<"$results")
if [ "$count" -ne 0 ]; then
  echo "::error::$count warning(s) in $1. Warnings must not get in; fix each one at its cause."
  exit 1
fi
echo "No warnings in $1."
