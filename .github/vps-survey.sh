#!/usr/bin/env bash
set +e
sudo docker exec platform-hub-mail-1 sh -c 'chmod 640 /etc/exim4/tls/sni/*/fullchain.pem'
for h in mail.juvo.app mail.rokct.ai mail.usesticks.com; do echo "$h $(echo | timeout 10 openssl s_client -connect 127.0.0.1:587 -starttls smtp -servername $h 2>/dev/null | openssl x509 -noout -subject 2>&1 | head -1)"; done
