#!/bin/bash
M=platform-hub-mail-1
docker exec $M sh -c 'ls -laL /etc/exim4/tls/; id Debian-exim; grep -n "tls_certificate\|tls_privatekey" -r /etc/exim4 2>/dev/null | head' 
docker inspect $M --format '{{range .Mounts}}{{.Source}} -> {{.Destination}}{{"\n"}}{{end}}'
docker exec $M sh -c 'head -c 30 /etc/exim4/tls/fullchain.pem; echo; su -s /bin/sh Debian-exim -c "head -c 5 /etc/exim4/tls/privkey.pem >/dev/null && echo exim-can-read-key || echo exim-cannot-read-key"'
