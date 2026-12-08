#!/usr/bin/env bash
set -euo pipefail

echo "==> Starting Rentify Flutter Web build"

# 1. Detect Linux / Vercel build environment
OS_NAME="$(uname -s)"
if [ "$OS_NAME" != "Linux" ]; then
  echo "[WARN] Expected Linux environment (detected: $OS_NAME). Continuing..."
fi

if [ "${VERCEL:-}" = "1" ]; then
  echo "==> Detected Vercel build environment (${VERCEL_ENV:-production})"
else
  echo "==> Running in Linux environment (VERCEL flag not set)"
fi

# 2. Validate required Supabase environment variables (fail fast without printing secret values)
MISSING_VARS=0
if [ -z "${SUPABASE_URL:-}" ]; then
  echo "[ERROR] Required environment variable SUPABASE_URL is missing or empty." >&2
  MISSING_VARS=1
fi

if [ -z "${SUPABASE_ANON_KEY:-}" ]; then
  echo "[ERROR] Required environment variable SUPABASE_ANON_KEY is missing or empty." >&2
  MISSING_VARS=1
fi

if [ "$MISSING_VARS" -ne 0 ]; then
  echo "[ERROR] Build aborted. Configure SUPABASE_URL and SUPABASE_ANON_KEY in Vercel Project Settings." >&2
  exit 1
fi

# 3. Install Flutter stable SDK if not already available
FLUTTER_DIR="${FLUTTER_SDK_DIR:-$HOME/flutter}"

if command -v flutter >/dev/null 2>&1; then
  echo "==> Using pre-installed Flutter SDK at: $(command -v flutter)"
else
  if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
    echo "==> Flutter SDK not found. Cloning Flutter stable into $FLUTTER_DIR..."
    git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_DIR"
  else
    echo "==> Reusing cached Flutter SDK at $FLUTTER_DIR"
  fi

  # 4. Add Flutter to PATH
  export PATH="$FLUTTER_DIR/bin:$PATH"
fi

if command -v git >/dev/null 2>&1; then
  git config --global --add safe.directory "$FLUTTER_DIR" || true
fi

export PUB_CACHE="${PUB_CACHE:-$HOME/.pub-cache}"

echo "==> Verifying Flutter SDK and enabling Web support"
flutter --version --suppress-analytics
flutter config --enable-web --no-analytics

# 5. Install Dart/Flutter dependencies
echo "==> Running flutter pub get"
flutter pub get

# 6. Build --dart-define arguments (never print secret values to logs)
DART_DEFINES=(
  "--dart-define=SUPABASE_URL=${SUPABASE_URL}"
  "--dart-define=SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}"
)

if [ -n "${GOOGLE_WEB_CLIENT_ID:-}" ]; then
  DART_DEFINES+=("--dart-define=GOOGLE_WEB_CLIENT_ID=${GOOGLE_WEB_CLIENT_ID}")
else
  echo "[INFO] Optional environment variable GOOGLE_WEB_CLIENT_ID is not set."
fi

if [ -n "${SUPABASE_REDIRECT_URL:-}" ]; then
  DART_DEFINES+=("--dart-define=SUPABASE_REDIRECT_URL=${SUPABASE_REDIRECT_URL}")
else
  echo "[INFO] Optional environment variable SUPABASE_REDIRECT_URL is not set."
fi

# 7. Build Flutter Web release output into build/web
echo "==> Running flutter build web --release"
flutter build web --release "${DART_DEFINES[@]}"

# 8. Verify build output
if [ ! -f "build/web/index.html" ]; then
  echo "[ERROR] Build output not found at build/web/index.html" >&2
  exit 1
fi

echo "==> Build completed successfully. Output available at build/web/index.html"
