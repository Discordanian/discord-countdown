#!/usr/bin/env bash
# Stages compiled runtime artifacts into ./bin/ (if present in target/) and
# removes heavy intermediate build directories (~2.6 GB of target/ + node_modules/).
# Pass --dist to also remove countdown-manager/dist/ after deploying it to nginx.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN_DIR="$REPO_ROOT/bin"
CLEAN_DIST=false

for arg in "$@"; do
    case "$arg" in
        --dist) CLEAN_DIST=true ;;
        -h|--help)
            echo "Usage: $0 [--dist]"
            echo "  Stages release deliverables into ./bin/ and deletes target/ and node_modules/."
            echo "  --dist   Also remove countdown-manager/dist/ (use after syncing to DEPLOY_DIR)."
            exit 0
            ;;
        *)
            echo "Unknown option: $arg (use --help for usage)" >&2
            exit 1
            ;;
    esac
done

mkdir -p "$BIN_DIR"

BOT_TARGET="$REPO_ROOT/discord-countdown-rs/target/release/discord-countdown"
API_TARGET="$REPO_ROOT/dates-api/target/wasm32-wasip2/release/dates_api.wasm"

if [[ -x "$BOT_TARGET" ]]; then
    cp -p "$BOT_TARGET" "$BIN_DIR/discord-countdown"
    echo "==> Preserved bot binary -> bin/discord-countdown"
fi

if [[ -f "$API_TARGET" ]]; then
    cp -p "$API_TARGET" "$BIN_DIR/dates_api.wasm"
    echo "==> Preserved WASI component -> bin/dates_api.wasm"
fi

echo "==> Removing intermediate build directories..."
rm -rf \
    "$REPO_ROOT/discord-countdown-rs/target" \
    "$REPO_ROOT/dates-api/target" \
    "$REPO_ROOT/countdown-manager/target" \
    "$REPO_ROOT/countdown-manager/node_modules" \
    "$REPO_ROOT/countdown-manager/style/output.css"

if [[ "$CLEAN_DIST" == true ]]; then
    rm -rf "$REPO_ROOT/countdown-manager/dist"
    echo "==> Removed countdown-manager/dist"
fi

echo "==> Cleanup complete! Kept runtime deliverables:"
[[ -x "$BIN_DIR/discord-countdown" ]] && ls -lh "$BIN_DIR/discord-countdown" || echo "  (warning: bin/discord-countdown not built yet)"
[[ -f "$BIN_DIR/dates_api.wasm" ]]    && ls -lh "$BIN_DIR/dates_api.wasm"    || echo "  (warning: bin/dates_api.wasm not built yet)"
if [[ -d "$REPO_ROOT/countdown-manager/dist" ]]; then
    echo "  countdown-manager/dist/ (kept in-place for nginx; pass --dist only if copied elsewhere)"
fi
