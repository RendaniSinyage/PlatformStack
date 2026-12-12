#!/usr/bin/env bash
set +e
echo "== FC-E2E"
sudo docker exec rokct-sticks-engine node -e '
const s=require("net").createConnection("/run/sticks/sandbox.sock");let b="";const t=Date.now();
s.on("connect",()=>s.write(JSON.stringify({id:"1",op:"exec",stickId:"fc-selftest",command:"curl -sS -o /dev/null -w %{http_code} https://pypi.org/simple/ ; echo; uname -r",timeoutMs:60000})+"\n"));
s.on("data",d=>{b+=d;if(b.includes("\n")){console.log(b.trim().slice(0,600));console.log("ms="+(Date.now()-t));s.end();}});
s.on("error",e=>console.log("err "+e.message));'
sudo docker exec rokct-sticks-engine rm -rf /data/home/sticks/fc-selftest
