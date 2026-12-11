#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

"$ROOT/.venv/bin/gdformat" --check "$ROOT/game" "$ROOT/tests"
"$ROOT/.venv/bin/gdlint" "$ROOT/game" "$ROOT/tests"
"$ROOT/tools/test.sh"
