#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/godot/godot}"
IMPORT_LOG="$(mktemp)"
OUTPUT_LOG="$(mktemp)"
trap 'rm -f "$IMPORT_LOG" "$OUTPUT_LOG"' EXIT

if ! "$GODOT" --headless --path "$ROOT" --import >"$IMPORT_LOG" 2>&1; then
  cat "$IMPORT_LOG"
  exit 1
fi

# An explicit -gtest or -gdir replaces the default directory scan. GUT's -gdir
# is repeatable, so leaving the default -gdir in place silently widens a
# focused run to the whole suite.
has_gtest=false
has_gdir=false
for arg in "$@"; do
  case "$arg" in
    -gtest|-gtest=*) has_gtest=true ;;
    -gdir|-gdir=*) has_gdir=true ;;
  esac
done

suite_args=(-gdir=res://tests -ginclude_subdirs)
if $has_gtest || $has_gdir; then
  suite_args=()
fi

# GUT 9.7.1 exits 0 when a collected script fails to parse or when no test
# runs at all, so the exit code alone cannot gate the suite.
set +e
"$GODOT" --headless --path "$ROOT" -s addons/gut/gut_cmdln.gd \
  "${suite_args[@]}" -gexit "$@" 2>&1 | tee "$OUTPUT_LOG"
status=${PIPESTATUS[0]}
set -e

if [[ $status -ne 0 ]]; then
  echo "tools/test.sh: GUT exited with status $status" >&2
  exit "$status"
fi

if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script|Nothing was run' "$OUTPUT_LOG"; then
  echo "tools/test.sh: GUT reported script/collection errors; treating the run as failed." >&2
  exit 1
fi
