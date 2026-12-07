S="sudo -n"; F=/etc/exim4/conf.d/router/150_exim4-config_catch_all_forward
echo "### FIX"; $S sed -i '/^ *unseen *$/d' $F && $S cat $F && $S update-exim4.conf && $S systemctl reload exim4 && systemctl is-active exim4
echo "### TEST"; $S exim4 -bt random123@usesticks.com 2>&1 | tail -3
echo "### OLD FROZEN BOUNCES"; $S exim4 -bp | grep -c frozen
