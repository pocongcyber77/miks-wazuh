#!/usr/bin/env bash
# Lab-only: simulate elevated HTTP load against web agent (NOT for production abuse)
set -euo pipefail

TARGET="${1:?Usage: $0 <agent_webserver_public_ip> [duration_seconds]}"
DURATION="${2:-60}"

echo "WARNING: Run only against YOUR lab VM. Target: $TARGET"
echo "Phase 1: baseline traffic (~10 req/s for 10s)"
for _ in $(seq 1 100); do
  curl -s -o /dev/null -w "." "http://${TARGET}/"
  sleep 0.1
done
echo ""

echo "Phase 2: high-rate HTTP (${DURATION}s) — may trigger rule 100001"
END=$((SECONDS + DURATION))
while [[ $SECONDS -lt $END ]]; do
  for _ in $(seq 1 20); do
    curl -s -o /dev/null "http://${TARGET}/" &
  done
  wait
done
echo ""
echo "Done. Check Wazuh Dashboard > Security Events for rules 100001–100004"
