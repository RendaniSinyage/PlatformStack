#!/bin/bash
timeout 90 docker exec platform-hub-cert-1 certbot renew --dry-run --cert-name mail.rokct.ai -v 2>&1 | grep -iE 'detail|type:|status|addressesResolved|hostname|url' | head -12
