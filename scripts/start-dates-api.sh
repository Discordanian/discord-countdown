#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

HOST="${DATES_API_HOST:-127.0.0.1}"
PORT="${DATES_API_PORT:-19697}"
STAGED_WASM="$REPO_ROOT/bin/dates_api.wasm"
TARGET_WASM="$REPO_ROOT/dates-api/target/wasm32-wasip2/release/dates_api.wasm"

if [[ -f "$TARGET_WASM" ]] && { [[ ! -f "$STAGED_WASM" ]] || [[ "$TARGET_WASM" -nt "$STAGED_WASM" ]]; }; then
    WASM="$TARGET_WASM"
else
    WASM="$STAGED_WASM"
fi
WASMTIME_BIN="${WASMTIME_BIN:-$(command -v wasmtime || true)}"

if [[ -z "$WASMTIME_BIN" || ! -x "$WASMTIME_BIN" ]]; then
    if [[ -x "/usr/local/bin/wasmtime" ]]; then
        WASMTIME_BIN="/usr/local/bin/wasmtime"
    elif [[ -x "$HOME/.wasmtime/bin/wasmtime" ]]; then
        WASMTIME_BIN="$HOME/.wasmtime/bin/wasmtime"
    else
        echo "Error: wasmtime binary not found in PATH (or WASMTIME_BIN)." >&2
        exit 1
    fi
fi

if [[ ! -d "$REPO_ROOT/dates" ]]; then
    echo "Error: Missing dates directory at $REPO_ROOT/dates" >&2
    exit 1
fi

if [[ ! -f "$WASM" ]]; then
    echo "Error: WASM component not found at $WASM" >&2
    echo "Run ./scripts/build-all.sh first." >&2
    exit 1
fi

exec "$WASMTIME_BIN" serve \
    --addr "${HOST}:${PORT}" \
    -S cli \
    -S cli-exit-with-code \
    --dir "$REPO_ROOT/dates::/dates" \
    "$WASM"
