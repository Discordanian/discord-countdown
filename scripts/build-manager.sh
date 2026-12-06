#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANAGER_DIR="$REPO_ROOT/countdown-manager"

# URL path off "/" where nginx serves Countdown Manager (must start and end with "/")
PUBLIC_URL="${PUBLIC_URL:-/countdown/}"

cd "$MANAGER_DIR"

if [[ ! -d "$MANAGER_DIR/node_modules" ]]; then
    echo "==> Installing Tailwind CSS CLI dependencies..."
    npm ci
fi

echo "==> Building countdown-manager with PUBLIC_URL=${PUBLIC_URL} ..."
trunk build --release --public-url "$PUBLIC_URL"

echo "==> Static bundle ready in $MANAGER_DIR/dist"

if [[ -n "${DEPLOY_DIR:-}" ]]; then
    echo "==> Syncing dist/ to ${DEPLOY_DIR} ..."
    mkdir -p "$DEPLOY_DIR"
    rsync -av --delete "$MANAGER_DIR/dist/" "${DEPLOY_DIR%/}/"
    echo "==> Deployed static assets to ${DEPLOY_DIR}"
fi
