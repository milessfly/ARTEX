#!/usr/bin/env bash
# ARTEX zai-bridge relay bootstrap — runs INSIDE the user's codespace.
# Fetches relay.js from the ops branch, waits for the bridge key on a hidden
# read (read -s), starts the relay, installs a .bashrc self-heal hook.
set -e
curl -sL https://raw.githubusercontent.com/milessfly/ARTEX/ops/artex_relay.js -o ~/artex_relay.js
node --check ~/artex_relay.js && echo RELAY-FILE-OK
echo "waiting for key (hidden input)..."
read -rs BK
export BRIDGE_KEY="$BK"
echo "$BK" > ~/bridge_key; chmod 600 ~/bridge_key
pkill -f artex_relay.js 2>/dev/null || true
(nohup env BRIDGE_KEY="$BK" node ~/artex_relay.js >/tmp/relay.log 2>&1 &)
sleep 1.5
echo "HEALTHZ: $(curl -s localhost:8899/healthz | head -c 60)"
HOOK='[ -f ~/bridge_key ] && ! (ss -tln 2>/dev/null | grep -q :8899) && (BRIDGE_KEY=$(cat ~/bridge_key) nohup node ~/artex_relay.js >/tmp/relay.log 2>&1 &) && true'
grep -qF 'artex_relay.js' ~/.bashrc || echo "$HOOK" >> ~/.bashrc
echo BASHRC-OK
echo "DOCKER:"; docker ps --format "{{.Names}} {{.Status}}" | head -5
