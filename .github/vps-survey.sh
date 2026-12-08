#!/bin/bash
docker ps --format '{{.Names}} {{.Status}}' | grep -E 'gateway|engine|platform-app-1'
echo "== env"; docker exec platform-app-1 env | grep -E '^(IGNITION_ADMIN_EMAIL|STICKS_ENGINE_URL)=' | sed -E 's/=.+/=<set>/'
docker exec rokct-sticks-engine env | grep -E '^STICKS_GATEWAY' | sed -E 's/=.+/=<set>/'
echo "== status"; curl -s https://platform.usesticks.com/api/method/status; echo
echo "== gateway"
docker exec rokct-sticks-engine node -e '
const fs=require("fs");const cp=require("child_process");
let f=cp.execSync("find / -name gateway_key -not -path \"/proc/*\" 2>/dev/null|head -1").toString().trim();
const k=fs.readFileSync(f,"utf8").trim();const u=(process.env.STICKS_GATEWAY_URL||"http://model-gateway:8080")+"/anthropic/v1/messages";
fetch(u,{method:"POST",headers:{"x-api-key":k,"anthropic-version":"2023-06-01","content-type":"application/json"},body:JSON.stringify({model:"claude-haiku-4-5",max_tokens:20,messages:[{role:"user",content:"Say hi"}]})}).then(async r=>console.log(r.status,(await r.text()).slice(0,300))).catch(e=>console.log("ERR",e.message))'
echo "== login"
docker exec platform-app-1 python3 -c '
import os,urllib.request,urllib.parse
d=urllib.parse.urlencode({"usr":os.environ.get("IGNITION_ADMIN_EMAIL",""),"pwd":os.environ.get("IGNITION_ADMIN_PASSWORD","")}).encode()
r=urllib.request.Request("http://127.0.0.1:8000/api/method/login",data=d,headers={"Host":"platform.usesticks.com"})
try:
  x=urllib.request.urlopen(r);print(x.status,x.read()[:150])
except Exception as e: print("ERR",getattr(e,"code",""),getattr(e,"read",lambda:b"")()[:200])'
