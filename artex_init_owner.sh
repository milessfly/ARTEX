#!/usr/bin/env bash
# ARTEX owner init + zai-bridge brain config — runs INSIDE the codespace.
# Password arrives via hidden read; no secret is echoed or screenshotted.
set -e
cd /workspaces/ARTEX
TOKEN=$(docker compose logs artex 2>/dev/null | grep -oE '/setup page: ?[A-Za-z0-9]+' | head -1 | sed -E 's/.*page: ?//' | tr -d '[:space:]')
if [ -z "$TOKEN" ]; then
  TOKEN=$(docker logs artex-artex-1 2>&1 | grep -oE '/setup page: ?[A-Za-z0-9]+' | head -1 | sed -E 's/.*page: ?//' | tr -d '[:space:]')
fi
if [ -z "$TOKEN" ]; then echo NO-TOKEN; docker logs artex-artex-1 2>&1 | grep -i "setup" | head -3; exit 1; fi
echo "setup token captured (len ${#TOKEN})"
read -rs PASS
RESP=$(curl -s -X POST http://localhost:8787/api/auth/init -H 'content-type: application/json' -d "{\"setup_token\":\"$TOKEN\",\"password\":\"$PASS\"}")
JWT=$(echo "$RESP" | python3 -c "import json,sys;print(json.load(sys.stdin).get('token',''))" 2>/dev/null || true)
if [ -z "$JWT" ]; then echo "SETUP-FAILED: $(echo "$RESP" | head -c 150)"; exit 1; fi
echo SETUP-OK
echo "$JWT" > ~/artex_jwt; chmod 600 ~/artex_jwt
KEY=$(cat ~/bridge_key)
RESP2=$(curl -s -X POST http://localhost:8787/api/llm -H "Authorization: Bearer $JWT" -H 'content-type: application/json' \
  -d "{\"provider\":\"openai\",\"model\":\"zai-bridge\",\"base_url\":\"http://172.17.0.1:8899/v1\",\"api_key\":\"$KEY\",\"context_window_k\":128}")
echo "LLM-SAVE: $(echo "$RESP2" | head -c 150)"
echo "LLM-GET: $(curl -s http://localhost:8787/api/llm -H "Authorization: Bearer $JWT" | head -c 200)"
