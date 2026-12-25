#!/usr/bin/env bash
# ARTEX fresh-codespace env bootstrap — fills empty/placeholder .env vars
# with generated secrets, starts the compose stack, prints status.
set -e
cd /workspaces/ARTEX
[ -f .env ] || cp .env.example .env
python3 - <<'PY'
import re, secrets
p = '.env'
lines = open(p).read().splitlines()
out = []
filled = []
for ln in lines:
    m = re.match(r'^([A-Z0-9_]+)=(.*)$', ln)
    if m:
        k, v = m.group(1), m.group(2)
        if v.strip() == '' or 'CHANGE' in v.upper() or 'GENERATE' in v.upper():
            v = secrets.token_hex(24) if 'TOKEN' in k else secrets.token_hex(16)
            filled.append(k)
        out.append(f'{k}={v}')
    else:
        out.append(ln)
open(p, 'w').write('\n'.join(out) + '\n')
print('ENV-READY filled:', ','.join(filled) if filled else 'none')
PY
docker compose up -d 2>&1 | tail -3
sleep 3
docker compose ps --format "{{.Name}} {{.Status}}"
echo "=== setup token line ==="
docker compose logs artex 2>/dev/null | grep -iE "setup" | head -3
