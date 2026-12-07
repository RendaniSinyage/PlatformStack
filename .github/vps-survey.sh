s(){ echo; echo "### $1"; }
s SWAP_CREATE
if ! swapon --show | grep -q /swapfile; then
  sudo -n fallocate -l 4G /swapfile && sudo -n chmod 600 /swapfile && sudo -n mkswap /swapfile >/dev/null && sudo -n swapon /swapfile && echo created
fi
grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo -n tee -a /etc/fstab >/dev/null
echo 'vm.swappiness=10' | sudo -n tee /etc/sysctl.d/99-swap.conf >/dev/null && sudo -n sysctl -q -p /etc/sysctl.d/99-swap.conf
swapon --show; grep swapfile /etc/fstab; free -h | grep Swap
s EXIM_VERSION; exim4 -bV 2>/dev/null | head -1; dpkg -l | grep -E 'exim4|opendkim|spamassassin|dovecot' | awk '{print $2,$3}'
s EXIM_FILES; sudo -n ls -la /etc/exim4 /etc/exim4/conf.d 2>&1 | head -40
s EXIM_UPDATE_CONF; sudo -n grep -v '^#' /etc/exim4/update-exim4.conf.conf 2>&1 | grep -v '^$'
s EXIM_CUSTOM; sudo -n grep -rnE 'DKIM|dkim|tls_|AUTH|auth_|MAIN_|domainlist|relay' /etc/exim4/exim4.conf.localmacros /etc/exim4/conf.d/main/00_local* /etc/exim4/conf.d/auth/* 2>/dev/null | grep -v '^\S*:[0-9]*:#' | grep -viE 'pass(word)?\s*=' | head -40
s EXIM_DOMAINS_FILES; for f in /etc/exim4/virtual_domains /etc/exim4/domains /etc/exim4/dkim /etc/mailname; do sudo -n ls -la $f 2>/dev/null; done; cat /etc/mailname
s DKIM_KEYS; sudo -n find /etc/exim4 /etc/opendkim -name '*.key' -o -name '*.pem' -o -name '*.private' 2>/dev/null | head
s EXIM_QUEUE; sudo -n exim4 -bpc 2>&1
s EXIM_LOG_RECENT; sudo -n tail -5 /var/log/exim4/mainlog 2>&1 | cut -c1-160
