# Deploying on Babilonia (Nginx + systemd)

Everything runs directly out of `/home/kurt/src/discord-countdown` as user `kurt` (matching `/home/kurt/src/audio-book-server`), with no separate `/var/www` copy needed.

## Architecture

```
Browser
  │
  ▼
nginx (existing server block on Babilonia)
  ├── /countdown/       ──▶ alias ──▶ /home/kurt/src/discord-countdown/countdown-manager/dist/
  └── /countdown/api/*  ──▶ proxy ──▶ 127.0.0.1:19697 (dates-api.service)
                                            │
                                       reads/writes
                                            ▼
                             /home/kurt/src/discord-countdown/dates/
                                            ▲
                                          reads
                                            │
                                  discord-countdown.service
                                 (outbound to Discord Gateway)
```

`countdown-manager` compiles to static HTML/JS/CSS/WASM, so nginx serves `countdown-manager/dist/` directly — only `dates-api` and `discord-countdown` run as background processes.

---

## 1. Build & Clean in `/home/kurt/src/discord-countdown`

```bash
cd /home/kurt/src/discord-countdown
./scripts/build-all.sh

# Optional: reclaim ~2.6 GB of target/ and node_modules/ build caches.
# Keeps ./bin/discord-countdown, ./bin/dates_api.wasm, and countdown-manager/dist/ in place!
./scripts/clean-build.sh
```

> **Using a different path off `/`?** Pass `PUBLIC_URL` (with leading and trailing `/`) when building, and update `/countdown` in [`nginx-countdown.conf`](nginx-countdown.conf) to match:
>
> ```bash
> PUBLIC_URL=/timers/ ./scripts/build-manager.sh
> ```

---

## 2. Configure Secrets & Data

Create `.env` in the **repository root** (`/home/kurt/src/discord-countdown/.env`):

```bash
cp .env.example .env
# Fill in BOT_TOKEN and CLIENT_ID
```

The bot also reads `./dates/` and (optionally) `./media.txt` from `/home/kurt/src/discord-countdown/`.

---

## 3. Start the Services as `kurt`

### Option A — `systemd` system services (runs as `User=kurt`)

```bash
sudo cp deploy/dates-api.service /etc/systemd/system/
sudo cp deploy/discord-countdown.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now dates-api discord-countdown

# Check status & logs
sudo systemctl status dates-api discord-countdown
journalctl -u dates-api -u discord-countdown -f
```

> **Prefer rootless `systemctl --user`?** Copy both `.service` files into `~/.config/systemd/user/`, remove the `User=kurt` and `Group=kurt` lines, and run `systemctl --user enable --now dates-api discord-countdown` (plus `sudo loginctl enable-linger kurt` so they start at boot).

### Option B — Run directly with the startup scripts

```bash
./scripts/start-dates-api.sh
./scripts/start-bot.sh
```

---

## 4. Coordinate with Nginx on Babilonia

1. Add one `include` line inside Babilonia's existing `server { ... }` block (either directly from the repo or copied into `/etc/nginx/snippets/`):

   ```nginx
   include /home/kurt/src/discord-countdown/deploy/nginx-countdown.conf;
   ```

2. Verify WASM MIME support and that nginx can traverse to `countdown-manager/dist/`:

   ```bash
   grep wasm /etc/nginx/mime.types
   # Expected: application/wasm wasm;

   namei -l /home/kurt/src/discord-countdown/countdown-manager/dist/index.html
   ```

   If `/home/kurt` is mode `700` and nginx gets `403`, allow traverse (`x`) without exposing directory listings:

   ```bash
   chmod o+x /home/kurt
   ```

3. Validate and reload nginx:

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
