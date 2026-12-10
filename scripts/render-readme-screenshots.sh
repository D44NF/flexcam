#!/usr/bin/env bash
# Renders the README screenshots into docs/assets/readme from the real SwiftUI views,
# with placeholder art instead of camera frames.
set -euo pipefail
cd "$(dirname "$0")/.."
FLEXCAM_SCREENSHOTS_DIR="$PWD/docs/assets/readme" swift test --filter ReadmeScreenshots
