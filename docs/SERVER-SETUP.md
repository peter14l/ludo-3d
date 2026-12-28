# Server setup (native, no Docker)

Nakama runs as a normal binary with a PostgreSQL database. Docker is not required on your laptop or on the dev server. GitHub Actions also uses the native binary, with Docker-free keys for local and CI use only.

Official guides: [Linux](https://heroiclabs.com/docs/nakama/getting-started/install/linux/), [macOS](https://heroiclabs.com/docs/nakama/getting-started/install/macos/), [Windows](https://heroiclabs.com/docs/nakama/getting-started/install/windows/), [configuration](https://heroiclabs.com/docs/nakama/getting-started/configuration/).

## 1. Install PostgreSQL 16

Install PostgreSQL natively from [postgresql.org/download](https://www.postgresql.org/download/) (apt/yum on Linux, Homebrew or Postgres.app on macOS, official installer on Windows; only "PostgreSQL Server" and "Command Line Tools" are needed on Windows). Create a database and remember the password:

```sh
createdb -U postgres nakama
# If postgres has no password yet:
psql -U postgres -c "ALTER USER postgres WITH PASSWORD 'your-password';"
```

## 2. Download Nakama 3.43.1

From [github.com/heroiclabs/nakama/releases/tag/v3.43.1](https://github.com/heroiclabs/nakama/releases/tag/v3.43.1), pick your OS and architecture and extract it into a folder outside the repo (or gitignored):

| OS | Asset |
| --- | --- |
| Linux x86_64 | `nakama-3.43.1-linux-amd64.tar.gz` |
| Linux ARM64 | `nakama-3.43.1-linux-arm64.tar.gz` |
| macOS Apple Silicon | `nakama-3.43.1-darwin-arm64.tar.gz` |
| macOS Intel | `nakama-3.43.1-darwin-amd64.tar.gz` |
| Windows x86_64 | `nakama-3.43.1-windows-amd64.zip` |
| Windows ARM64 | `nakama-3.43.1-windows-arm64.zip` |

## 3. Build our module and start Nakama

From the `server/` folder of this repo:

```sh
npm ci && npm test    # compiles src/*.ts into build/index.js
```

Then, with the extracted `nakama` binary (use `nakama.exe` on Windows):

```sh
nakama migrate up --database.address postgres:your-password@127.0.0.1:5432/nakama
nakama \
  --database.address postgres:your-password@127.0.0.1:5432/nakama \
  --runtime.path /absolute/path/to/nakama-runtime \
  --runtime.js_entrypoint index.js \
  --console.address 127.0.0.1
```

`--runtime.path` must point to the folder containing `index.js`. Binding `--console.address` to `127.0.0.1` keeps the admin console (port 7351) off the public internet.

Verify:

```sh
curl "http://127.0.0.1:7350/v2/rpc/health?http_key=defaulthttpkey"
# {"ok":true,"protocol":2}
```

For local development, `scripts/run-local-server.sh` runs `npm ci && npm test`, applies migrations, stops any previous Nakama using this repo's runtime, restarts it with logs in `~/.local/share/ludo-3d/nakama.log`, and polls `/v2/rpc/health`. Override `NAKAMA_BIN`, `NAKAMA_DB`, `NAKAMA_SERVER_KEY`, `NAKAMA_HTTP_KEY` and `LUDO_LOG_DIR` via environment variables. Because the Godot client stores its server URL on the home screen, the same script works with a quick tunnel or a permanent domain — no client rebuild is needed when the tunnel URL changes.

For an always-on machine, run `nakama` as a service: `systemd` on Linux (see the unit example in the [Linux install guide](https://heroiclabs.com/docs/nakama/getting-started/install/linux/)), `launchd`/`brew services` on macOS, or a Windows service/startup task.

## 4. HTTPS for two laptops

**Quick test (no account, temporary URL):** on the machine running Nakama, install [`cloudflared`](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/downloads/) and run:

```sh
cloudflared tunnel --url http://localhost:7350
```

The printed `https://<random>.trycloudflare.com` URL works from the other laptop and from the Web build. Cloudflare [Quick Tunnels](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/) are for development: no account or domain needed, and the URL changes each time the process restarts.

**Permanent dev server (free, stable URL):** put a native reverse proxy in front of port 7350:
- **Caddy** obtains and renews a free Let's Encrypt certificate automatically (`reverse_proxy localhost:7350` also forwards WebSocket upgrades). Point a free dynamic DNS hostname at your host.
- Or a **named Cloudflare Tunnel** with a domain on your Cloudflare account, so no inbound ports need to be opened.

Only port 7350 (HTTP/WebSocket) needs to be reachable by players; keep 7351 (console) local.

## 5. Replace the default keys before exposing the server

Defaults in [Nakama configuration](https://heroiclabs.com/docs/nakama/getting-started/configuration/) are for local and CI only:

| Setting | Default | Flag |
| --- | --- | --- |
| `socket.server_key` | `defaultkey` | `--socket.server_key` |
| `runtime.http_key` | `defaulthttpkey` | `--runtime.http_key` |
| `session.encryption_key` | `defaultencryptionkey` | `--session.encryption_key` |
| `session.refresh_encryption_key` | `defaultrefreshencryptionkey` | `--session.refresh_encryption_key` |
| `console.username` / `console.password` | `admin` / `password` | `--console.username`, `--console.password` |

Generate unique random values and keep them in a config file or service environment on the host, never in this repo. The Godot client needs the `socket.server_key` value to connect; the other keys stay server-side.

## 6. Deploying the module from GitHub Actions

`.github/workflows/deploy-server.yml` builds `server/build/index.js` and copies it to your host over SSH, then runs `<NAKAMA_DIR>/restart.sh` on the host. That script should apply migrations and restart your native service, for example:

```sh
#!/bin/sh
set -eu
cd /path/to/ludo-3d/server
./nakama migrate up --database.address "postgres:postgres:$NAKAMA_DB_PASSWORD@127.0.0.1:5432/nakama"
sudo systemctl restart nakama
```

Set the secrets and variables (never commit them):

```sh
gh secret set NAKAMA_SSH_HOST -b "your-host.example"
gh secret set NAKAMA_SSH_USER -b "your-user"
gh secret set NAKAMA_SSH_KEY < ~/.ssh/id_ed25519
gh variable set NAKAMA_DIR -b "/absolute/path/to/nakama-runtime"
gh variable set DEPLOY_ENABLED -b true
```

Then run `gh workflow run deploy-server.yml`, or let it run on pushes to `main` that touch `server/src/**` once `DEPLOY_ENABLED` is `true`. After it finishes, check `curl "https://your-host.example/v2/rpc/health?http_key=<your-http-key>"` from both laptops (T-040).
