S="sudo -n"
echo "### BLOCKLIST"
$S cp -a /etc/exim4/conf.d/main/00_local_macros /etc/exim4/conf.d/main/00_local_macros.bak-20261207
$S grep -rn "CHECK_RCPT_LOCAL_ACL_FILE" /etc/exim4/conf.d/acl/30_exim4-config_check_rcpt | head -2
$S grep -q CHECK_RCPT_LOCAL_ACL_FILE /etc/exim4/conf.d/main/00_local_macros || echo "CHECK_RCPT_LOCAL_ACL_FILE = /etc/exim4/acl_rcpt_local" | $S tee -a /etc/exim4/conf.d/main/00_local_macros >/dev/null
$S tee /etc/exim4/acl_rcpt_local >/dev/null <<'EOF'
deny
  !authenticated = *
  !hosts = +relay_from_hosts
  dnslists = zen.spamhaus.org=127.0.0.2,127.0.0.3,127.0.0.4,127.0.0.9,127.0.0.10,127.0.0.11 : bl.spamcop.net=127.0.0.2
  message = Rejected: $sender_host_address is listed as a spam source at $dnslist_domain
EOF
$S update-exim4.conf && $S exim4 -bV >/dev/null && $S systemctl reload exim4 && systemctl is-active exim4
echo "-- test spamhaus test IP 127.0.0.2 lookup:"; host 2.0.0.127.zen.spamhaus.org 2>&1 | head -2
echo "### COPIES ON SERVER"
for f in /var/mail/*; do echo "-- $f"; $S grep -iE '^(From|Subject|Date):' "$f" | grep -iA2 -B1 "fetola\|close" | head -20; done
$S find /home -maxdepth 3 -name Maildir 2>/dev/null
echo "### QUEUE fetola"; for id in $($S exim4 -bp | awk '/^ *[0-9]+[mhd]/{print $3}'); do $S exim4 -Mvh $id | grep -il fetola && echo $id; done
echo "### ALL fetola in logs (incl rejects) last 10d"; $S zgrep -h -i "fetola" /var/log/exim4/mainlog* /var/log/exim4/rejectlog* | grep -E "<=|rejected|deferred" | cut -c1-120
