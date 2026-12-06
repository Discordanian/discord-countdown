# Countdown Manager

A client-side web application built with [Rust](https://www.rust-lang.org/) and
[Leptos](https://leptos.dev/) that provides a browser UI for managing countdown
dates through the `dates-api` service.

---

## Architecture Overview

```
Browser (WASM)                    Host Server
┌─────────────────────────┐       ┌──────────────────────────┐
│  countdown-manager      │       │  dates-api               │
│  (Leptos CSR / Trunk)   │──────▶│  (wasmtime serve)        │
│  port 8000              │ /api/ │  port 8080               │
└─────────────────────────┘       └──────────────────────────┘
                                          │
                                   reads/writes
                                          │
                                  ┌───────────────┐
                                  │  dates/        │
                                  │  YYYYMMDD.txt  │
                                  └───────────────┘
```

The frontend compiles to WebAssembly and runs entirely in the browser
(Client-Side Rendering / CSR). During development, `trunk serve` proxies
`/api/` requests to the `dates-api` backend so CORS is never an issue.
In production, the same proxy pattern is maintained by whatever reverse-proxy
(nginx, Caddy, etc.) sits in front of both services.

### Why CSR + Trunk?

| Concern | Choice | Reason |
|---|---|---|
| Rendering strategy | CSR (WASM in browser) | The backend API already exists; no need for an SSR server. |
| Build tool | [Trunk](https://trunkrs.dev/) | Zero-config, handles WASM, asset bundling, dev proxy, and hot reload. |
| CSS framework | [Tailwind CSS v4](https://tailwindcss.com/) | Utility-first, zero dead CSS (scanner finds classes in Rust source), `@theme` tokens replace a design-system CSS file. |
| HTTP client | `gloo-net` | The standard browser-safe HTTP crate for Rust/WASM. |
| Routing | `leptos_router` | Enables multi-page navigation without a page refresh. |

---

## Project Structure

```
countdown-manager/
├── Cargo.toml          # Rust dependencies (leptos, gloo-net, serde, …)
├── Trunk.toml          # Trunk config — standalone Tailwind v4 tool + /api/ proxy
├── index.html          # HTML shell that Trunk injects the WASM & CSS into
├── style/
│   └── tailwind.css    # Tailwind v4 input: @import + @theme design tokens
└── src/
    └── lib.rs          # All Leptos components and API glue
```

---

## Implementation Plan

### Phase 1 — Foundation (done)

- [x] Scaffold `countdown-manager` as a Rust `cdylib` crate
- [x] Add Leptos 0.8 with the `csr` feature, plus `gloo-net`, `serde`,
      `leptos_meta`, and `leptos_router`
- [x] Configure `Trunk.toml` to proxy `/api/` → `http://127.0.0.1:8080/`
- [x] Write `index.html` shell with Inter font and CSS link
- [x] Design a dark-mode CSS design system in `style/main.css`
- [x] Implement skeleton `App` component with:
  - `AddDateForm` — POST `/api/dates/{YYYYMMDD}`
  - `DateList` — GET `/api/dates` (with `Suspense`)
  - `DateCard` — shows label, countdown chip, and Delete button
  - `DateEntry` serde struct matching the API response shape

### Phase 2 — Polish & Routing

- [ ] Add `leptos_router` with these routes:
  - `/` — dashboard (current date list + add form)
  - `/dates/{key}` — detail view for a single date (edit label in-place)
- [ ] Animate card additions and deletions with CSS transitions
- [ ] Toast notifications instead of inline status text
- [ ] Keyboard shortcut (`Ctrl+Enter`) to submit the add form
- [ ] Input validation: reject keys that are not valid calendar dates
      (e.g. `20260230` should fail)

### Phase 3 — Features

- [ ] **Search / filter** — live-filter the date list by label text
- [ ] **Sorting** — toggle between "soonest first" (default) and
      "most recent first"
- [ ] **Grouping** — separate past and upcoming dates with collapsible sections
- [ ] **Relative time** — show "in 3 months" alongside the raw day count
- [ ] **Edit label** — PUT / PATCH support (requires dates-api change or
      delete-then-create workaround)
- [ ] **Bulk import** — paste CSV `YYYYMMDD,Label` lines to add many at once

### Phase 4 — Production Readiness

- [ ] Add a `Makefile` or `justfile` with `dev`, `build`, and `deploy` targets
- [ ] Write a `Dockerfile` (multi-stage: `rust:slim` → `nginx:alpine`) that
      serves the static WASM bundle and reverse-proxies `/api/` to `dates-api`
- [ ] Set `Content-Security-Policy` headers
- [ ] Enable Brotli/gzip compression on the WASM asset (~100–200 KB after
      `opt-level = "z"`)
- [ ] Add end-to-end tests with Playwright via `cargo-leptos` test harness

---

## Getting Started

### Prerequisites

```bash
# Install the WASM target
rustup target add wasm32-unknown-unknown

# Install Trunk (auto-downloads standalone Tailwind v4, wasm-bindgen, and wasm-opt)
cargo install trunk
```

### Development

```bash
# Start dates-api on port 19697 first (from the repo root):
./scripts/start-dates-api.sh

# Then, in this directory — Trunk compiles Tailwind CSS + WASM automatically:
trunk serve --port 8000 --open
```

Trunk watches for Rust and CSS changes, recompiles to WASM and minified CSS, and hot-reloads the browser automatically. The `/api/` proxy in `Trunk.toml` forwards all API calls to the running `dates-api` instance.

### Production Build

```bash
trunk build --release
# Output lands in dist/
```

---

## Deploying with Nginx (Babilonia)

The app is served as **static files** by nginx directly from `/home/kurt/src/discord-countdown/countdown-manager/dist/` under a path off `/` (default `/countdown/`), and nginx reverse-proxies `/countdown/api/` to the `dates-api` `wasmtime serve` process on `127.0.0.1:19697`.

```bash
# Build for /countdown/ directly into countdown-manager/dist/
PUBLIC_URL=/countdown/ ../scripts/build-manager.sh
```

See [`../deploy/README.md`](../deploy/README.md) and [`../deploy/nginx-countdown.conf`](../deploy/nginx-countdown.conf) for the complete nginx + `systemd` setup on Babilonia. (The original Apache VirtualHost config has been archived in [`../legacy/apache.conf`](../legacy/apache.conf).)

---

## API Contract

The app talks to the `dates-api` over its three REST endpoints:

| Method | Path | Used by |
|--------|------|---------|
| `GET` | `/api/dates` | `DateList` — load all dates on mount and after mutations |
| `POST` | `/api/dates/{YYYYMMDD}` | `AddDateForm` — request body is the plain-text label |
| `DELETE` | `/api/dates/{YYYYMMDD}` | `DateCard` — fired by the Delete button |

The response shape for `GET /api/dates` is a JSON array:

```json
[
  { "key": "20261225", "label": "Christmas 2026" },
  { "key": "20260704", "label": "Independence Day" }
]
```

This maps directly to the `DateEntry` struct in `src/lib.rs`.

---

## Design Decisions

### Reactivity model

Leptos 0.8 uses fine-grained reactivity (signals) rather than virtual DOM
diffing, so only the DOM nodes that depend on a changed signal are updated.
A single `refresh` counter signal acts as the "invalidation token": after any
mutation the counter increments, which triggers the `LocalResource` to
re-fetch the full date list from the API.

### No global state manager

For an app this size, component-local signals and prop drilling are sufficient.
If the component tree grows, the natural next step is Leptos
[context](https://docs.rs/leptos/latest/leptos/context/index.html) to share
the `refresh` signal and mutation helpers without threading props through every
layer.

### Optimistic UI (future)

Currently the list re-fetches from the server after every mutation. A future
optimisation is to apply changes to local signal state immediately
(optimistic update) and roll back on error — this would eliminate the
perceptible delay on slow connections.
