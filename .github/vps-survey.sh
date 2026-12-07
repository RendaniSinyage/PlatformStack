S="sudo -n"
echo "### PORTS"; $S ss -Hltnp 'sport = :25 or sport = :587' | awk '{print $4, $6}'; echo "exim4 host: $(systemctl is-active exim4)"
$S docker ps -a --format '{{.Names}} | {{.Status}}' | grep -E "hub-mail|sticks-engine|gravity|ingress|app-1"
for c in platform-hub-mail-1 rokct-sticks-engine; do echo "### $c"; $S docker logs --tail 8 $c 2>&1 | cut -c1-220; done
echo "### DKIM"; $S docker exec platform-hub-mail-1 ls /etc/exim4/dkim 2>&1 | head -5
echo "### banner"; timeout 5 bash -c 'exec 3<>/dev/tcp/127.0.0.1/25; head -1 <&3'
