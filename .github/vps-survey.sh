#!/bin/bash
echo "== engine env names"; docker exec rokct-sticks-engine env | cut -d= -f1 | grep -iE 'KEY|ANTHROPIC|OPENAI|GEMINI|MODEL|SECRET' | sort
echo "== engine env set?"; docker exec rokct-sticks-engine sh -c 'for v in ANTHROPIC_API_KEY OPENAI_API_KEY GEMINI_API_KEY OPENROUTER_API_KEY; do eval x=\${$v:-}; [ -n "$x" ] && echo "$v set" || echo "$v empty"; done'
echo "== secret files"; docker inspect -f '{{range .Mounts}}{{.Destination}} {{end}}' rokct-sticks-engine
docker exec rokct-sticks-engine sh -c 'for d in /run/secrets /secrets /data/secrets /app/secrets; do [ -d $d ] && ls -l $d | awk "{print \$5, \$9}"; done'
echo "== engine log key hints"; docker logs --since 6h rokct-sticks-engine 2>&1 | grep -iE 'api.?key|no model|anthropic|unauthor' | tail -5 | cut -c1-200
echo "== cert dry"; for c in mail.rokct.ai mail.juvo.app; do timeout 80 docker exec platform-hub-cert-1 certbot renew --dry-run --cert-name $c 2>&1 | grep -iE 'success|fail|detail|error' | head -4; done
