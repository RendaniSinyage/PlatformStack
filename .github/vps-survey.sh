#!/usr/bin/env bash
set +e
for h in mail.juvo.app mail.rokct.ai mail.usesticks.com; do for p in 587 25; do echo "$h:$p $(echo | timeout 10 openssl s_client -connect 127.0.0.1:$p -starttls smtp -servername $h 2>/dev/null | openssl x509 -noout -subject 2>&1)"; done; done
sudo docker ps --format '{{.Names}} {{.Status}}' | grep hub-mail
