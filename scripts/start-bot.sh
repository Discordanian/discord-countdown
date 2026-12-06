#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

STAGED_BIN="$REPO_ROOT/bin/discord-countdown"
TARGET_BIN="$REPO_ROOT/discord-countdown-rs/target/release/discord-countdown"

if [[ -x "$TARGET_BIN" ]] && { [[ ! -x "$STAGED_BIN" ]] || [[ "$TARGET_BIN" -nt "$STAGED_BIN" ]]; }; then
    BIN="$TARGET_BIN"
else
    BIN="$STAGED_BIN"
fi

if [[ ! -f "$REPO_ROOT/.env" ]] && { [[ -z "${BOT_TOKEN:-}" ]] || [[ -z "${CLIENT_ID:-}" ]]; }; then
    echo "Error: Missing $REPO_ROOT/.env (or BOT_TOKEN and CLIENT_ID env vars)." >&2
    exit 1
fi

if [[ ! -d "$REPO_ROOT/dates" ]]; then
    echo "Error: Missing dates directory at $REPO_ROOT/dates" >&2
    exit 1
fi

if [[ ! -x "$BIN" ]]; then
    echo "Error: Release binary not found at $BIN" >&2
    echo "Run ./scripts/build-all.sh first." >&2
    exit 1
fi

exec "$BIN"
