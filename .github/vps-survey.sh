#!/bin/bash
M=platform-hub-mail-1
docker exec $M sh -c 'chgrp Debian-exim /etc/exim4/tls && chmod 750 /etc/exim4/tls && ls -ld /etc/exim4/tls'
docker exec $M su -s /bin/sh Debian-exim -c "head -c 5 /etc/exim4/tls/privkey.pem >/dev/null && echo exim-can-read-key"
