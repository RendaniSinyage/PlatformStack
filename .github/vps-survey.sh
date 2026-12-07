s(){ echo; echo "### $1"; }
s QUEUE; sudo -n exim4 -bp 2>&1
for id in $(sudo -n exim4 -bp | awk '/^ *[0-9]+[mhd]/{print $3}'); do
  echo "--- $id"; sudo -n exim4 -Mvh $id 2>/dev/null | grep -iE '^[0-9]+[ *](From|To|Subject|Date):' | cut -c1-200
  sudo -n exim4 -Mvb $id 2>/dev/null | grep -v '^\s*$' | head -25 | cut -c1-200
done
s LOCAL_MAILBOXES; sudo -n ls -la /var/mail/ 2>&1
for f in /var/mail/*; do echo "--- $f"; sudo -n grep -E '^(From:|Subject:|Date:)' "$f" | tail -30; done
