#!/usr/bin/env bash
set +e
c=platform-hub-mail-1
sudo docker exec $c sh -c 'cat /etc/exim4/dkim_keys; ls -la /etc/exim4/dkim/*/'
echo "== PUBKEYS"
sudo docker exec $c sh -c 'for d in /etc/exim4/dkim/*/; do for k in $d*; do case "$k" in *.pub|*.txt) continue;; esac; p=$(openssl rsa -in "$k" -pubout 2>/dev/null | grep -v -- "-----" | tr -d "\n"); [ -n "$p" ] && echo "PUB $(basename $d) $(basename $k) $p"; done; done'
echo "== CAA/frontend"; 
