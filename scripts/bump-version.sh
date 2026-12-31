#!/bin/bash
# Sets MARKETING_VERSION and increments CURRENT_PROJECT_VERSION in Config.xcconfig.
set -euo pipefail

fail() {
  echo "error: $*" >&2
  exit 1
}

[[ $# -eq 1 ]] || { echo "usage: $0 <marketing-version, such as 2.0.2>" >&2; exit 64; }
marketing=$1
[[ $marketing =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] || fail "'$marketing' is not a version such as 2.0.2"

root=$(cd "$(dirname "$0")/.." && pwd)
config="$root/Config.xcconfig"
project="$root/SiteApp.xcodeproj/project.xcproj"
[[ -f $project ]] || fail "no project file at $project"

# Only Tests may set its own version in the project; any other value there overrides Config.xcconfig.
overrides=$(grep -E '"(MARKETING_VERSION|CURRENT_PROJECT_VERSION)": ' "$project" | grep -vE ': "1(\.0)?",?$' || true)
[[ -z $overrides ]] || fail "project.xcproj sets a version that overrides Config.xcconfig:
$overrides"

current_marketing=$(sed -nE 's/^MARKETING_VERSION = ([0-9.]+)$/\1/p' "$config")
current_build=$(sed -nE 's/^CURRENT_PROJECT_VERSION = ([0-9]+)$/\1/p' "$config")
[[ -n $current_marketing && -n $current_build ]] || fail "Config.xcconfig has no MARKETING_VERSION or CURRENT_PROJECT_VERSION"

lowest=$(printf '%s\n%s\n' "$current_marketing" "$marketing" | sort -V | head -n 1)
[[ $lowest == "$current_marketing" ]] || fail "$marketing is lower than the current $current_marketing"

build=$((current_build + 1))
updated=$(sed -E \
  -e "s/^MARKETING_VERSION = .*/MARKETING_VERSION = $marketing/" \
  -e "s/^CURRENT_PROJECT_VERSION = .*/CURRENT_PROJECT_VERSION = $build/" \
  "$config")
printf '%s\n' "$updated" > "$config"

echo "$current_marketing ($current_build) -> $marketing ($build)"
