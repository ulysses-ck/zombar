#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_VERSION="4.8-stable"
GUT_VERSION="9.7.1"
GDTOOLKIT_VERSION="4.5.0"
TOOLS_DIR="$ROOT/.tools"
GODOT_DIR="$TOOLS_DIR/godot"
GODOT_BIN="$GODOT_DIR/godot"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$GODOT_DIR"

if [ ! -x "$GODOT_BIN" ]; then
  echo "Downloading Godot $GODOT_VERSION..."
  curl -fL --retry 3 -o "$TMP_DIR/godot.zip" \
    "https://downloads.godotengine.org/?version=4.8&flavor=stable&slug=linux.x86_64.zip&platform=linux.64"
  unzip -q "$TMP_DIR/godot.zip" -d "$TMP_DIR/godot"
  mv "$TMP_DIR/godot/Godot_v${GODOT_VERSION}_linux.x86_64" "$GODOT_BIN"
  chmod +x "$GODOT_BIN"
fi

if [ ! -d "$ROOT/addons/gut" ]; then
  echo "Vendoring GUT $GUT_VERSION..."
  curl -fL --retry 3 -o "$TMP_DIR/gut.zip" \
    "https://github.com/bitwes/Gut/archive/refs/tags/v${GUT_VERSION}.zip"
  unzip -q "$TMP_DIR/gut.zip" -d "$TMP_DIR/gut"
  mkdir -p "$ROOT/addons"
  cp -R "$TMP_DIR/gut/Gut-${GUT_VERSION}/addons/gut" "$ROOT/addons/gut"
fi

if [ ! -x "$ROOT/.venv/bin/gdformat" ]; then
  echo "Installing gdtoolkit $GDTOOLKIT_VERSION..."
  if command -v uv >/dev/null 2>&1; then
    uv venv --clear "$ROOT/.venv" --python python3
    uv pip install --python "$ROOT/.venv/bin/python" "gdtoolkit==${GDTOOLKIT_VERSION}"
  else
    python3 -m venv "$ROOT/.venv"
    "$ROOT/.venv/bin/pip" install "gdtoolkit==${GDTOOLKIT_VERSION}"
  fi
fi

"$GODOT_BIN" --version
"$ROOT/.venv/bin/gdformat" --version
"$ROOT/.venv/bin/gdlint" --version
echo "Bootstrap complete. Next: $ROOT/tools/test.sh"
