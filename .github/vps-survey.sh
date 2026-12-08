S="sudo -n"
echo "### PORTS"; $S ss -Hltnp 'sport = :25 or sport = :587' | awk '{print $4, $6}'; echo "exim4 host: $(systemctl is-active exim4)"
$S docker ps -a --format '{{.Names}} | {{.Status}}' | grep -E "hub-mail"
$S docker logs --tail 8 platform-hub-mail-1 2>&1 | cut -c1-200
echo "### DKIM"; $S docker exec platform-hub-mail-1 ls /etc/exim4/dkim 2>&1 | head -5
echo "### banner"; timeout 5 bash -c 'exec 3<>/dev/tcp/127.0.0.1/25; head -1 <&3'
