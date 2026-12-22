#!/usr/bin/env bash
set -euo pipefail

FLUTTER_DIR="$HOME/flutter"
if [ ! -d "$FLUTTER_DIR" ]; then
  git clone https://github.com/flutter/flutter.git -b stable --depth 1 "$FLUTTER_DIR"
fi
export PATH="$FLUTTER_DIR/bin:$PATH"

flutter config --enable-web --no-analytics
flutter pub get
flutter build web --release --no-source-maps --dart-define=GEMINI_API_KEY="${GEMINI_API_KEY:-}"
