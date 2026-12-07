S="sudo -n"
for c in platform-hub-mail-1 rokct-sticks-engine gravity-syncer; do echo "### LOGS $c"; $S docker logs --tail 25 $c 2>&1 | cut -c1-220; done
