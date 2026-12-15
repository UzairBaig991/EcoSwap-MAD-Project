#!/usr/bin/env bash
# Builds the web app on Vercel using the project's environment variables.
set -euo pipefail

FLUTTER_VERSION=3.47.2
VARIABLES=(
  FIREBASE_API_KEY
  FIREBASE_APP_ID
  FIREBASE_PROJECT_ID
  FIREBASE_MESSAGING_SENDER_ID
  FIREBASE_AUTH_DOMAIN
  FIREBASE_STORAGE_BUCKET
)

defines=()
for name in "${VARIABLES[@]}"; do
  if [ -z "${!name:-}" ]; then
    echo "Missing environment variable: $name (Vercel > Settings > Environment Variables)"
    exit 1
  fi
  defines+=("--dart-define=$name=${!name}")
done

FLUTTER_DIR="$HOME/flutter-sdk"
if [ ! -d "$FLUTTER_DIR" ]; then
  git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi
git config --global --add safe.directory "$FLUTTER_DIR"
export PATH="$FLUTTER_DIR/bin:$PATH"

flutter --disable-analytics >/dev/null
flutter pub get
flutter build web --release "${defines[@]}"
