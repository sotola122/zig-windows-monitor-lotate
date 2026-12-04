#!/usr/bin/env bash
# Check that every place that spells out the version agrees with build.zig.zon
# (the single source of truth): FILEVERSION, PRODUCTVERSION, FileVersion and
# ProductVersion in resources/app.rc. With a tag argument (v1.2.3) it also
# checks that the tag is "v" plus that version. Prints the version on success.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
zon="$root/build.zig.zon"
rc="$root/resources/app.rc"
tag="${1:-}"

fail() {
  echo "version check failed: $*" >&2
  exit 1
}

# build.zig.zon: `.version = "x.y.z",` (exactly one, numeric: the MSI needs it).
mapfile -t zon_versions < <(sed -n 's/^[[:space:]]*\.version[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$zon")
[[ ${#zon_versions[@]} -eq 1 ]] || fail "expected exactly one .version in build.zig.zon, found ${#zon_versions[@]}"
version="${zon_versions[0]}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "build.zig.zon version '$version' is not numeric x.y.z"
IFS=. read -r major minor patch <<<"$version"
numeric="$major,$minor,$patch,0"

# app.rc: the numeric FILEVERSION/PRODUCTVERSION and the two string values.
rc_text=$(tr -d '\r' <"$rc")
expect() {
  local label=$1 pattern=$2 want=$3 got
  got=$(sed -n "s/$pattern/\\1/p" <<<"$rc_text")
  [[ -n "$got" ]] || fail "$label not found in resources/app.rc"
  [[ "$(wc -l <<<"$got")" -eq 1 ]] || fail "$label appears more than once in resources/app.rc"
  [[ "$got" == "$want" ]] || fail "$label is '$got' in resources/app.rc, expected '$want'"
}
expect FILEVERSION '^[[:space:]]*FILEVERSION[[:space:]]*\([0-9, ]*[0-9]\)[[:space:]]*$' "$numeric"
expect PRODUCTVERSION '^[[:space:]]*PRODUCTVERSION[[:space:]]*\([0-9, ]*[0-9]\)[[:space:]]*$' "$numeric"
expect FileVersion '^[[:space:]]*VALUE "FileVersion",[[:space:]]*"\([^"]*\)".*$' "$version"
expect ProductVersion '^[[:space:]]*VALUE "ProductVersion",[[:space:]]*"\([^"]*\)".*$' "$version"

if [[ -n "$tag" && "$tag" != "v$version" ]]; then
  fail "tag '$tag' does not match build.zig.zon version: expected 'v$version'"
fi

echo "$version"
