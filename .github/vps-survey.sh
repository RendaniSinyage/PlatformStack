#!/bin/bash
docker exec platform-hub-cert-1 certbot renew --dry-run --cert-name mail.rokct.ai 2>&1 | grep -vE 'Saving|^-+$' | tail -8
docker exec platform-hub-cert-1 certbot renew --dry-run --cert-name mail.juvo.app 2>&1 | grep -vE 'Saving|^-+$' | tail -8
