#!/usr/bin/env bash
# Rebuild the Nakama TypeScript module and (re)start a native local server.
# Usage: NAKAMA_BIN=/path/to/nakama NAKAMA_DB=postgres:localdev@127.0.0.1:5432/nakama ./scripts/run-local-server.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAKAMA_BIN="${NAKAMA_BIN:-$HOME/nakama/nakama}"
NAKAMA_DB="${NAKAMA_DB:-postgres:localdev@127.0.0.1:5432/nakama}"
SERVER_KEY="${NAKAMA_SERVER_KEY:-defaultkey}"
HTTP_KEY="${NAKAMA_HTTP_KEY:-defaulthttpkey}"
LOG_DIR="${LUDO_LOG_DIR:-$HOME/.local/share/ludo-3d}"
LOG_FILE="$LOG_DIR/nakama.log"

if [[ ! -x "$NAKAMA_BIN" ]]; then
  echo "Nakama binary not found at $NAKAMA_BIN (set NAKAMA_BIN)" >&2
  exit 1
fi

mkdir -p "$LOG_DIR"
(cd "$REPO_ROOT/server" && npm ci --silent && npm test --silent)

# Stop only a Nakama process using this repo's runtime bundle.
if pkill -f -- "--runtime.path $REPO_ROOT/server/build" 2>/dev/null; then
  sleep 1
fi

"$NAKAMA_BIN" migrate up --database.address "$NAKAMA_DB" >>"$LOG_FILE" 2>&1
nohup "$NAKAMA_BIN" \
  --database.address "$NAKAMA_DB" \
  --runtime.path "$REPO_ROOT/server/build" \
  --runtime.js_entrypoint index.js \
  --socket.server_key "$SERVER_KEY" \
  --runtime.http_key "$HTTP_KEY" \
  --console.address 127.0.0.1 \
  >>"$LOG_FILE" 2>&1 &

echo "Nakama started (PID $!). Log: $LOG_FILE"
for _ in $(seq 1 20); do
  if curl -fsS "http://127.0.0.1:7350/v2/rpc/health?http_key=$HTTP_KEY" >/dev/null 2>&1; then
    echo "Health: $(curl -fsS "http://127.0.0.1:7350/v2/rpc/health?http_key=$HTTP_KEY")"
    exit 0
  fi
  sleep 0.5
done
echo "Nakama did not become healthy; see $LOG_FILE" >&2
exit 1
