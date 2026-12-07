S="sudo -n"
echo "### LOG RANGE"; $S ls -la /var/log/exim4/; $S head -1 /var/log/exim4/mainlog | cut -c1-20
echo "### FETOLA MAIN"; $S zgrep -h -i "fetola" /var/log/exim4/mainlog* 2>/dev/null | cut -c1-260 | tail -40
echo "### FETOLA REJECT"; $S zgrep -h -i "fetola" /var/log/exim4/rejectlog* 2>/dev/null | grep -v "^ " | cut -c1-260 | tail -20
echo "### FAIL2BAN"; $S fail2ban-client status 2>&1 | tail -2; $S zgrep -h -i "ban" /var/log/fail2ban.log* 2>/dev/null | grep -v sshd | tail -5
