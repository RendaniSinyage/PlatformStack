#!/bin/bash
cat /tmp/certdry.txt 2>/dev/null | tail -25
nohup docker exec platform-hub-cert-1 certbot renew --dry-run --cert-name mail.rokct.ai > /tmp/certdry.txt 2>&1 &
