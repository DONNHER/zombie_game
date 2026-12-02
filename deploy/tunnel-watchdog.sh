#!/usr/bin/env bash
set -Eeuo pipefail

state="${RANGER_STATE_DIR:-$HOME/.config/ranger-outbreak}"
updater_env="${TUNNEL_UPDATER_ENV:-$state/tunnel-updater.env}"
tunnel_container="${RANGER_TUNNEL_CONTAINER:-ranger_cloudflare_tunnel}"
local_health_url="${RANGER_LOCAL_HEALTH_URL:-http://127.0.0.1:7350/healthcheck}"
permanent_url="${PERMANENT_TUNNEL_URL:-https://ranger-outbreak.agrivet-ledger.workers.dev}"

mkdir -p "$state"
exec 8>"$state/tunnel-watchdog.lock"
flock -n 8 || { echo "Another ranger tunnel watchdog run is already active."; exit 0; }

if [[ -f "$updater_env" ]]; then
  # shellcheck disable=SC1090
  source "$updater_env"
  permanent_url="${PERMANENT_TUNNEL_URL:-$permanent_url}"
fi

is_nakama_ok() {
  local url="$1"
  local code
  code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 10 "$url" 2>/dev/null)" || return 1
  [[ "$code" == "200" ]]
}

# 1. Verify local Nakama is healthy
if ! is_nakama_ok "$local_health_url"; then
  echo "Local Nakama healthcheck failed at $local_health_url" >&2
  exit 1
fi

extract_url() {
  local since_flag="${1:-}"
  if [[ -n "$since_flag" ]]; then
    docker logs --since "$since_flag" "$tunnel_container" 2>&1 \
      | grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' \
      | grep -v '^https://api\.trycloudflare\.com$' \
      | tail -n 1 || true
  else
    docker logs "$tunnel_container" 2>&1 \
      | grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' \
      | grep -v '^https://api\.trycloudflare\.com$' \
      | tail -n 1 || true
  fi
}

current_url="$(extract_url)"
healthy=0
if [[ -n "$current_url" ]]; then
  for attempt in 1 2; do
    if is_nakama_ok "${current_url}/healthcheck"; then
      healthy=1
      break
    fi
    [[ "$attempt" -eq 1 ]] && sleep 3
  done
fi

live_url="$current_url"
if [[ "$healthy" -ne 1 ]]; then
  echo "Quick Tunnel (${current_url:-none}) unreachable; restarting $tunnel_container..."
  restart_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  docker restart "$tunnel_container" >/dev/null
  live_url=""
  for _ in $(seq 1 40); do
    logs="$(docker logs --since "$restart_ts" "$tunnel_container" 2>&1 || true)"
    candidate="$(printf '%s\n' "$logs" | grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' | grep -v '^https://api\.trycloudflare\.com$' | tail -n 1 || true)"
    if [[ -n "$candidate" ]]; then
      live_url="$candidate"
      break
    fi
    sleep 1
  done
  if [[ -z "$live_url" ]]; then
    echo "Timed out waiting for new Quick Tunnel URL from $tunnel_container." >&2
    exit 1
  fi
  ready=0
  for _ in $(seq 1 20); do
    if is_nakama_ok "${live_url}/healthcheck"; then
      ready=1
      break
    fi
    sleep 2
  done
  if [[ "$ready" -ne 1 ]]; then
    echo "New Quick Tunnel $live_url failed /healthcheck." >&2
    exit 1
  fi
fi

# 2. Sync the Worker with the live Quick Tunnel.
current_target="$(curl -fsS --max-time 10 "${permanent_url}/_status" 2>/dev/null \
  | python3 -c 'import json,sys; print(json.load(sys.stdin).get("target_url") or "")' 2>/dev/null || true)"
if [[ "$current_target" != "$live_url" ]]; then
  if [[ -z "${TUNNEL_UPDATE_SECRET:-}" ]]; then
    echo "The Worker route needs updating, but the Kali updater secret is missing." >&2
    exit 1
  fi
  payload="$(python3 -c 'import json,sys; print(json.dumps({"url": sys.argv[1]}))' "$live_url")"
  curl -fsS --max-time 15 -X POST "${permanent_url}/_update" \
    -H "Authorization: Bearer ${TUNNEL_UPDATE_SECRET}" \
    -H 'Content-Type: application/json' \
    -d "$payload" >/dev/null
  echo "Updated ${permanent_url} -> ${live_url}"
fi

# Allow time for the Worker route to propagate after an update.
for attempt in {1..12}; do
  if is_nakama_ok "${permanent_url}/healthcheck"; then
    echo "Verified public Nakama at ${permanent_url}"
    exit 0
  fi
  [[ "$attempt" -eq 12 ]] || sleep 5
done
echo "Public Nakama healthcheck failed at ${permanent_url}/healthcheck" >&2
exit 1
