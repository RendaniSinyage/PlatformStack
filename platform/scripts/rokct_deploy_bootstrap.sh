#!/usr/bin/env bash
# One-time, idempotent setup of the rokct-deploy account on the Master VPS. Run as root over the admin login by
# vps_ssh.sh, with a directory argument holding rokct_deploy.pub, rokct_deploy_run.sh and
# deploy_master_control_plane.sh (the directory is removed on exit). Does:
#   - creates the rokct-deploy user, password locked (password login can never succeed);
#   - installs its public key with the "restrict" option (no port forwarding, agent forwarding or pty);
#   - installs the wrapper /usr/local/sbin/rokct-deploy-run and the control-plane script under
#     /usr/local/lib/rokct-deploy, both root-owned, copied from the repo;
#   - installs the one sudoers line, checked with visudo first.
# It does NOT disable the admin account's password login; that is a later step, after key deploys have worked.
set -euo pipefail

SRC=${1:?usage: rokct_deploy_bootstrap.sh <dir>}
trap 'rm -rf "$SRC"' EXIT

DEPLOY_USER=rokct-deploy
SUDOERS_LINE='rokct-deploy ALL=(root) NOPASSWD: /usr/local/sbin/rokct-deploy-run *'
WRAPPER=/usr/local/sbin/rokct-deploy-run
LIB_DIR=/usr/local/lib/rokct-deploy

ssh-keygen -l -f "$SRC/rokct_deploy.pub" >/dev/null

id -u "$DEPLOY_USER" >/dev/null 2>&1 || useradd --create-home --shell /bin/bash "$DEPLOY_USER"
usermod -p '!' "$DEPLOY_USER"
HOME_DIR=$(getent passwd "$DEPLOY_USER" | cut -d: -f6)
install -d -m 0700 -o "$DEPLOY_USER" -g "$DEPLOY_USER" "$HOME_DIR/.ssh"
printf 'restrict %s\n' "$(head -1 "$SRC/rokct_deploy.pub")" > "$SRC/authorized_keys"
install -m 0600 -o "$DEPLOY_USER" -g "$DEPLOY_USER" "$SRC/authorized_keys" "$HOME_DIR/.ssh/authorized_keys"

install -m 0755 -o root -g root "$SRC/rokct_deploy_run.sh" "$WRAPPER"
install -d -m 0755 -o root -g root "$LIB_DIR"
install -m 0755 -o root -g root "$SRC/deploy_master_control_plane.sh" "$LIB_DIR/control-plane.sh"

printf '%s\n' "$SUDOERS_LINE" > "$SRC/sudoers"
visudo -cf "$SRC/sudoers" >/dev/null
install -m 0440 -o root -g root "$SRC/sudoers" /etc/sudoers.d/rokct-deploy

echo "rokct-deploy account ready (key login, restricted wrapper)"
