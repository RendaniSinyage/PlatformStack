s(){ echo; echo "### $1"; }
S="sudo -n"
s BEFORE; $S grep -h "^dc_other_hostnames" /etc/exim4/update-exim4.conf.conf; $S grep -rn "domains" /etc/exim4/conf.d/router/150_* 2>&1
s BACKUP; $S cp -a /etc/exim4/update-exim4.conf.conf /etc/exim4/update-exim4.conf.conf.bak-20261207 && $S cp -a /etc/exim4/conf.d/router /root/router.bak-20261207 && echo ok
s EDIT
for d in usesticks.com cortexagency.co; do
  $S grep -q "^dc_other_hostnames=.*$d" /etc/exim4/update-exim4.conf.conf || $S sed -i "s/^dc_other_hostnames='\(.*\)'/dc_other_hostnames='\1:$d'/" /etc/exim4/update-exim4.conf.conf
  for f in $($S grep -l "^ *domains = .*supacharge.school" /etc/exim4/conf.d/router/* 2>/dev/null); do
    $S grep -q "$d" "$f" || $S sed -i "s/^\( *domains = .*supacharge.school[^ ]*\)$/\1:$d/" "$f"
  done
done
s AFTER; $S grep -h "^dc_other_hostnames" /etc/exim4/update-exim4.conf.conf; $S grep -rn "^ *domains = " /etc/exim4/conf.d/router/150_* 2>&1
s APPLY; $S update-exim4.conf && $S exim4 -bV >/dev/null && $S systemctl reload exim4 && systemctl is-active exim4
s TEST; for a in hello@usesticks.com test@cortexagency.co x@supacharge.school; do echo "$a -> $($S exim4 -bt $a 2>&1 | tr '\n' ' ' | cut -c1-160)"; done
