#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

cd "$REPO_ROOT"
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
