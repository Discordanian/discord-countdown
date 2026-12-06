#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> [1/3] Building discord-countdown-rs (native release)..."
cargo build --release --manifest-path "$REPO_ROOT/discord-countdown-rs/Cargo.toml"

echo "==> [2/3] Building dates-api (wasm32-wasip2 release)..."
(
    cd "$REPO_ROOT/dates-api"
    if [[ ! -d "wit/deps" ]] && command -v wkg >/dev/null 2>&1; then
        wkg wit fetch --type wit
    fi
    cargo build --release --target wasm32-wasip2
)

echo "==> [3/3] Building countdown-manager (browser WASM release)..."
"$REPO_ROOT/scripts/build-manager.sh"

echo "==> All builds complete!"
