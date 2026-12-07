S="sudo -n"
echo "### RESTORE HOST MAIL (Ray yes, until hub-mail fix deploys)"
$S docker update --restart=no platform-hub-mail-1 >/dev/null; $S docker stop platform-hub-mail-1 >/dev/null
$S systemctl enable --now exim4 2>&1 | tail -1; systemctl is-active exim4
$S ss -Hltnp 'sport = :25 or sport = :587' | awk '{print $4, $6}'
