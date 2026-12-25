#!/usr/bin/env bash
# ARTEX official LLM connection test — real round-trip through the zai bridge.
set -e
JWT=$(cat ~/artex_jwt)
echo "LLM-TEST: $(curl -s --max-time 90 -X POST http://localhost:8787/api/llm/test -H "Authorization: Bearer $JWT" -H 'content-type: application/json' -d '{}' | head -c 400)"
