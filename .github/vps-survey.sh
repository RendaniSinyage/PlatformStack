for a in random123@juvo.app random123@supacharge.school random123@usesticks.com; do echo "### $a"; sudo -n exim4 -bt -d+route $a 2>&1 | grep -E "considering|condition|routed|Unrouteable|undeliverable|skipped|declined|failed" | head -25; done
echo "### ROUTER"; sudo -n cat /etc/exim4/conf.d/router/150_exim4-config_catch_all_forward
