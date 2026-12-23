#!/bin/bash
set -e

if [ -f /app/.env ]; then
  set -a
  source /app/.env
  set +a
fi

# ── Model: copy from the HDD into the container's tmpfs-backed dir ──
# The HDD is read ONCE at start, never while running (no mount, no mmap).
if [ ! -f /models/Nemotron-Labs-Dory2.0-4B-2.7G-DMix-Q4_K_M.gguf ]; then
  echo "📦 Copying model from /hdd ..."
  mkdir -p /models
  cp "/hdd/Nemotron-Labs-Dory2.0-4B-2.7GB-GGUF/Nemotron-Labs-Dory2.0-4B-2.7G-DMix-Q4_K_M.gguf" /models/
fi

# ── WireGuard tunnel ───────────────────────────────────────────────
if [ -n "$WG_PRIVATE_KEY" ] && [ -n "$WG_PEER_PUBLIC_KEY" ] && [ -n "$WG_PEER_ENDPOINT" ]; then
  echo "🔒 Bringing up WireGuard tunnel..."
  sed \
    -e "s|__WG_PRIVATE_KEY__|${WG_PRIVATE_KEY}|g" \
    -e "s|__WG_ADDRESS__|${WG_ADDRESS}|g" \
    -e "s|__WG_PEER_PUBLIC_KEY__|${WG_PEER_PUBLIC_KEY}|g" \
    -e "s|__WG_PEER_ALLOWEDIPS__|${WG_PEER_ALLOWEDIPS:-192.0.2.42/32}|g" \
    -e "s|__WG_PEER_ENDPOINT__|${WG_PEER_ENDPOINT}|g" \
    -e "s|__WG_PEER_PERSISTENT_KEEPALIVE__|${WG_PEER_PERSISTENT_KEEPALIVE:-25}|g" \
    /etc/wireguard/wg0.conf.template > /etc/wireguard/wg0.conf
  wg-quick up wg0
  echo "✅ WireGuard tunnel established"
else
  echo "⚠️  WireGuard env vars not set — skipping tunnel"
fi

# ── Start llama-server ─────────────────────────────────────────────
echo "🚀 Starting llama-server..."
if [ -n "$API_KEY" ]; then
  set -- "--api-key" "$API_KEY" "$@"
  echo "🔑 API key authentication enabled"
fi

exec /app/llama-server "$@"
