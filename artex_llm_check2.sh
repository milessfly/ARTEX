#!/usr/bin/env bash
# ARTEX official LLM connection test — real round-trip through the zai bridge.
set -e
JWT=$(cat ~/artex_jwt)
KEY=$(cat ~/bridge_key)
echo "LLM-TEST: $(curl -s --max-time 90 -X POST http://localhost:8787/api/llm/test -H "Authorization: Bearer $JWT" -H 'content-type: application/json' -d "{\"streaming\":false,\"provider\":\"openai\",\"model\":\"zai-bridge\",\"base_url\":\"http://172.17.0.1:8899/v1\",\"api_key\":\"$KEY\"}" | head -c 400)"
