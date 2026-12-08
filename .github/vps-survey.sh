#!/bin/bash
docker exec platform-hub-mail-1 sh -c 'ls /etc/exim4/dkim; for d in usesticks.com; do cat /etc/exim4/dkim/$d/*.txt 2>/dev/null || cat /etc/exim4/dkim/$d/dns* 2>/dev/null; done; cut -d: -f1 /etc/exim4/passwd'
dig +short TXT dkim._domainkey.usesticks.com @1.1.1.1; dig +short TXT usesticks.com @1.1.1.1 | grep spf; dig +short TXT _dmarc.usesticks.com @1.1.1.1
