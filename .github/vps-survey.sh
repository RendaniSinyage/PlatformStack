#!/usr/bin/env bash
set +e
echo "== FC-E2E2"
sudo docker exec rokct-sticks-engine node -e '
const run=(cmd,tm)=>new Promise(r=>{const s=require("net").createConnection("/run/sticks/sandbox.sock");let b="";const t=Date.now();
s.on("connect",()=>s.write(JSON.stringify({id:"1",op:"exec",stickId:"fc-selftest",command:cmd,timeoutMs:tm})+"\n"));
s.on("data",d=>{b+=d;if(b.includes("\n")){console.log(tm,cmd.slice(0,40),"->",b.trim().slice(0,300),"ms="+(Date.now()-t));s.end();r();}});});
(async()=>{await run("curl -sS -o /dev/null -w %{http_code} https://example.com",undefined);await run("curl -sS -o /dev/null -w %{http_code} https://example.com",15000);await run("echo hi",5000);await run("curl -s https://example.com | head -c 50",30000);})();'
sudo docker exec rokct-sticks-engine rm -rf /data/home/sticks/fc-selftest
sudo docker logs --since 20m rokct-sticks-engine 2>&1 | grep -iE "VM network|Killed" | tail -3
