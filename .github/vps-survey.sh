#!/bin/bash
timeout 100 docker exec platform-hub-cert-1 sh -c 'certbot renew --dry-run --cert-name mail.rokct.ai; grep -hE "\"detail\"|\"type\": \"urn|hostname|\"url\": \"http://" /var/log/letsencrypt/letsencrypt.log | tail -6' 2>&1 | tail -20
