# Discord Countdown

A Rust-based suite for tracking event countdowns in Discord and managing them through a sandboxed WebAssembly API and web UI.

Add the bot to a Discord server using:

```
https://discord.com/oauth2/authorize?client_id=CLIENT_ID&scope=bot
```

## Repository Structure

| Path | Description |
| --- | --- |
| [`discord-countdown-rs/`](discord-countdown-rs/) | Native Rust Discord bot (`serenity`, `tokio`, `chrono`). Responds to `@bot` mentions (`help`, `dates`, `media`, or `<date>`), reading `.env`, `./dates/`, and `./media.txt` from the repo root. |
| [`dates-api/`](dates-api/) | Sandboxed WASI Preview 2 (`wasm32-wasip2`) HTTP component run via `wasmtime serve`, providing `GET /dates`, `POST /dates/{YYYYMMDD}`, and `DELETE /dates/{YYYYMMDD}` over `./dates/`. Includes `dates.api.sh` for quick `wasmtime serve` / `curl` testing. |
| [`countdown-manager/`](countdown-manager/) | Client-side Rust + Leptos 0.8 WebAssembly web UI (`wasm32-unknown-unknown`, built with Trunk and Tailwind CSS v4) for managing countdown dates via `dates-api`. |
| [`scripts/`](scripts/) | Executable build, startup, and cleanup scripts for all three components (`build-all.sh`, `build-manager.sh`, `start-bot.sh`, `start-dates-api.sh`, `clean-build.sh`). |
| [`deploy/`](deploy/) | Babilonia deployment configs: drop-in nginx subpath snippet (`nginx-countdown.conf`), `systemd` service units, and deployment guide. |
| `dates/` | Shared flat-file event store (`YYYYMMDD.txt` files where the 8-digit filename prefix is the date and the file contents are the event label). |
| [`legacy/`](legacy/) | Archived original Node.js (`discord.js`) bot implementation and old Apache config. |

## Quick Start

All commands below assume you start from the **repository root** so `./dates/`, `.env`, and `./media.txt` resolve properly.

### Build Everything (Production)

```bash
cp .env.example .env   # then fill in BOT_TOKEN and CLIENT_ID in the repo root
./scripts/build-all.sh

# Optional: reclaim ~2.6 GB of target/ and node_modules/ build caches while keeping ./bin/
./scripts/clean-build.sh
```

### Discord Bot (`discord-countdown-rs`)

```bash
./scripts/start-bot.sh
# Or for local dev:
cargo run --manifest-path discord-countdown-rs/Cargo.toml
```

See [`discord-countdown-rs/README.md`](discord-countdown-rs/README.md) for build options and Discord intent requirements.

### Dates REST API (`dates-api`)

```bash
./scripts/start-dates-api.sh
```

See [`dates-api/README.md`](dates-api/README.md) for WASI build steps (`wkg` + `cargo build --release`) and endpoint details.

### Web UI (`countdown-manager`)

```bash
# Local development (proxies /api/ to 127.0.0.1:19697):
cd countdown-manager && trunk serve --port 8000 --open

# Production build for nginx under /countdown/ (and optional sync to DEPLOY_DIR):
PUBLIC_URL=/countdown/ DEPLOY_DIR=/var/www/countdown ./scripts/build-manager.sh
```

See [`countdown-manager/README.md`](countdown-manager/README.md) for frontend details and [`deploy/README.md`](deploy/README.md) for Babilonia `nginx` + `systemd` setup.
