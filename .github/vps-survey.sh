#!/usr/bin/env bash
set +e
echo "started: $(sudo docker inspect -f '{{.State.StartedAt}}' rokct-sticks-engine)"
sudo docker logs rokct-sticks-engine 2>&1 | grep -i "firecracker" | tail -3 | cut -c1-200
echo "== errors"; sudo docker logs rokct-sticks-engine 2>&1 | grep -E " ERROR " | grep -v runAsTenant | sed -E 's/request.id=\S+ trace.id=\S+ span.id=\S+ //' | cut -c1-250 | tail -8
J='const n=require("net");const s=n.connect(process.env.STICKS_SANDBOX_SOCKET||"/run/sticks/sandbox.sock");let b="";s.on("data",d=>{b+=d;if(b.includes("\n")){console.log(b.trim().slice(0,600));process.exit(0)}});s.on("error",e=>{console.log("sockerr",e.message);process.exit(1)});s.write(JSON.stringify({id:"t1",op:"exec",stickId:"789f287e-8954-427d-baba-7a3d6bb5d8a8",command:"curl -sS -m 15 -o /dev/null -w %{http_code} https://example.com; echo; getent hosts example.com | head -1",timeoutMs:30000})+"\n");setTimeout(()=>{console.log("timeout");process.exit(1)},40000)'
echo "== vm curl"; sudo docker exec rokct-sticks-engine node -e "$J" 2>&1 | cut -c1-700
echo "== tun"; sudo docker exec rokct-sticks-engine ls -l /dev/net/tun 2>&1
sudo docker inspect rokct-sticks-engine --format 'Devices={{.HostConfig.Devices}} CapAdd={{.HostConfig.CapAdd}}'
