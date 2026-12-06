# Deploying on Babilonia (Nginx + systemd)

## Architecture

```
Browser
  │
  ▼
nginx (existing server block on Babilonia)
  ├── /countdown/       ──▶ static files in /var/www/countdown/ (Leptos WASM + CSS)
  └── /countdown/api/*  ──▶ proxy ──▶ 127.0.0.1:19697 (dates-api.service)
                                            │
                                       reads/writes
                                            ▼
                                    /srv/discord-countdown/dates/
                                            ▲
                                          reads
                                            │
                                  discord-countdown.service
                                 (outbound to Discord Gateway)
```

`countdown-manager` compiles to static HTML/JS/CSS/WASM, so nginx serves it directly — only `dates-api` and `discord-countdown` run as background processes.

---

## 1. Build All Components & Stage Frontend Assets

On Babilonia (from the repo root, e.g. `/srv/discord-countdown`):

```bash
# Build discord-countdown-rs, dates-api (wasm32-wasip2), and countdown-manager (browser WASM)
./scripts/build-all.sh

# Stage static frontend assets where nginx serves /countdown/
sudo mkdir -p /var/www/countdown
sudo chown "$USER":"$USER" /var/www/countdown
DEPLOY_DIR=/var/www/countdown ./scripts/build-manager.sh

# Reclaim ~2.6 GB of intermediate target/, node_modules/, and dist/ build caches
# (keeps ./bin/discord-countdown and ./bin/dates_api.wasm intact)
./scripts/clean-build.sh --dist
```

> **Using a different path off `/`?** Pass `PUBLIC_URL` (with leading and trailing `/`) when building, and update `/countdown` in `deploy/nginx-countdown.conf` to match:
>
> ```bash
> PUBLIC_URL=/timers/ DEPLOY_DIR=/var/www/timers ./scripts/build-manager.sh
> ```

---

## 2. Configure Secrets & Data

Ensure the repo root contains:

- `.env` in the **repository root** (e.g. `/srv/discord-countdown/.env`) with `BOT_TOKEN` and `CLIENT_ID` — start from `cp .env.example .env` (readable by the service user)
- `dates/` directory (writable by the `dates-api` service user)
- Optional `media.txt` if you use the bot's `media` command

In [`dates-api.service`](dates-api.service) and [`discord-countdown.service`](discord-countdown.service), update `User`, `Group`, and `/srv/discord-countdown` to match Babilonia (for example `http` on Arch Linux, `www-data` on Debian/Ubuntu, or your own login user).

---

## 3. Start the Services

### Option A — `systemd` (recommended on Babilonia)

```bash
sudo cp deploy/dates-api.service /etc/systemd/system/
sudo cp deploy/discord-countdown.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now dates-api discord-countdown

# Check status & logs
sudo systemctl status dates-api discord-countdown
journalctl -u dates-api -u discord-countdown -f
```

### Option B — Run directly with the startup scripts

```bash
./scripts/start-dates-api.sh
./scripts/start-bot.sh
```

---

## 4. Coordinate with Nginx on Babilonia

1. Copy the location snippet into nginx:

   ```bash
   sudo mkdir -p /etc/nginx/snippets
   sudo cp deploy/nginx-countdown.conf /etc/nginx/snippets/
   ```

2. Add a single `include` line inside Babilonia's existing `server { ... }` block:

   ```nginx
   include /etc/nginx/snippets/nginx-countdown.conf;
   ```

3. Confirm nginx knows the WASM MIME type (standard on modern nginx):

   ```bash
   grep wasm /etc/nginx/mime.types
   # Expected: application/wasm wasm;
   ```

4. Validate and reload nginx:

   ```bash
   sudo nginx -t
   sudo systemctl reload nginx
   ```

---

## 5. Smoke Test

```bash
# Direct loopback check against dates-api
curl -i http://127.0.0.1:19697/dates

# Through nginx (replace localhost with Babilonia's hostname if needed)
curl -I http://localhost/countdown
curl -i http://localhost/countdown/api/dates
```
