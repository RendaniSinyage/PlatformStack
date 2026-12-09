#!/bin/bash
G=sticks-engine-model-gateway-1
echo "== tools"; docker exec $G sh -c 'which curl wget python3 node 2>/dev/null'
B='{"model":"claude-haiku-4-5","max_tokens":5,"messages":[{"role":"user","content":"hi"}]}'
echo "== direct anthropic"; docker exec $G sh -c "curl -s -o /tmp/o -w '%{http_code}' https://api.anthropic.com/v1/messages -H \"x-api-key: \$GATEWAY_ANTHROPIC_KEY\" -H 'anthropic-version: 2023-06-01' -H 'content-type: application/json' -d '$B'; echo; head -c 300 /tmp/o | sed -E 's/sk-[A-Za-z0-9_-]+/[k]/g'; echo"
echo "== via gateway from engine"; docker exec rokct-sticks-engine sh -c "node -e '
fetch(process.env.STICKS_GATEWAY_URL.replace(/\/+\$/,\"\")+\"/anthropic/v1/messages\",{method:\"POST\",headers:{\"x-api-key\":process.env.STICKS_GATEWAY_KEY,\"authorization\":\"Bearer \"+process.env.STICKS_GATEWAY_KEY,\"anthropic-version\":\"2023-06-01\",\"content-type\":\"application/json\"},body:JSON.stringify({model:\"claude-haiku-4-5\",max_tokens:5,messages:[{role:\"user\",content:\"hi\"}]})}).then(async r=>console.log(r.status,(await r.text()).slice(0,300))).catch(e=>console.log(\"ERR\",e.message))'"
echo "== gateway url host"; docker exec rokct-sticks-engine sh -c 'echo $STICKS_GATEWAY_URL'
