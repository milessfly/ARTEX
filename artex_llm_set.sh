#!/usr/bin/env bash
# ARTEX LLM brain (re)config — uses the owner JWT saved by artex_init_owner.sh.
set -e
KEY=$(cat ~/bridge_key)
JWT=$(cat ~/artex_jwt)
RESP=$(curl -s -X POST http://localhost:8787/api/llm -H "Authorization: Bearer $JWT" -H 'content-type: application/json' \
  -d "{\"provider\":\"openai\",\"model\":\"zai-bridge\",\"base_url\":\"http://172.17.0.1:8899/v1\",\"api_key\":\"$KEY\",\"context_window_k\":128}")
echo "LLM-SAVE: $(echo "$RESP" | head -c 120)"
echo "LLM-GET: $(curl -s http://localhost:8787/api/llm -H "Authorization: Bearer $JWT" | head -c 160)"
