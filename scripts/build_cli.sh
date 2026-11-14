#!/usr/bin/env bash
# =============================================================================
# Flutter Go - cross-platform CLI build (Linux/macOS)
# =============================================================================
# Same pipeline as scripts/build_windows.ps1, for non-Windows environments
# (local dev on Linux/macOS, CI sanity jobs). Produces cli/fluttergo/build/fluttergo.
#
# Usage: ./scripts/build_cli.sh [--skip-tests]
# =============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLI_DIR="$REPO_ROOT/cli/fluttergo"
BUILD_DIR="$CLI_DIR/build"
OUT="$BUILD_DIR/fluttergo"
SKIP_TESTS="${1:-}"

step() { printf '\033[36m==> %s\033[0m\n' "$*"; }

command -v dart >/dev/null 2>&1 || { echo "ERROR: dart not found on PATH"; exit 1; }
step "Dart: $(dart --version 2>&1)"

cd "$CLI_DIR"

step "Cleaning previous build"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

step "dart pub get"
dart pub get

step "dart analyze"
dart analyze

if [[ "$SKIP_TESTS" != "--skip-tests" ]]; then
  step "dart test"
  dart test
else
  step "Tests skipped (--skip-tests)"
fi

step "dart compile exe -> fluttergo"
dart compile exe bin/fluttergo.dart -o "$OUT"

step "Smoke test: fluttergo --version"
VERSION_OUT="$("$OUT" --version)"
echo "$VERSION_OUT"

# Version consistency: binary output must contain pubspec version.
PUBSPEC_VERSION="$(grep -E '^version:' pubspec.yaml | awk '{print $2}')"
if [[ "$VERSION_OUT" != *"$PUBSPEC_VERSION"* ]]; then
  echo "ERROR: version mismatch - pubspec.yaml says '$PUBSPEC_VERSION', binary reports '$VERSION_OUT'."
  echo "Update cli/fluttergo/lib/src/version.dart."
  exit 1
fi
step "Version consistency OK ($PUBSPEC_VERSION)"

echo
echo "BUILD OK -> $OUT ($(du -h "$OUT" | cut -f1))"
