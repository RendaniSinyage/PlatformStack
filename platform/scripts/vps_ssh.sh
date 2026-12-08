# Sourced by deploy jobs (build.yml deploy-master, deploy-site.yml). Needs SECRET_SSH_KEY, SECRET_SSH_HOST and
# Occultation checked out at overrides/occultation. Sets ENV_FILE, SSH, SSH_USER, SSH_HOST and defines RUN
# (runs a command on the Master VPS as root; stdin passed through). Never prints a secret.
SSH_KEY="$SECRET_SSH_KEY"
SSH_USER=root
SSHPASS=""
SSH_HOST="$SECRET_SSH_HOST"

# Read from .env/production.env inside checked out overrides/occultation if present
ENV_FILE="overrides/occultation/.env/production.env"
if [ -f "$ENV_FILE" ]; then
  echo "🔍 Scanning $ENV_FILE for Host and SSH Key credentials..."
  
  FILE_HOST=$(grep -E "^(MASTER_VPS_HOST|CONTROL_VPS_IP|VPS_HOST|VPS_IP)=" "$ENV_FILE" | head -1 | cut -d'=' -f2- | tr -d "'\"\r")
  case "$FILE_HOST" in your_*) FILE_HOST="" ;; esac  # template placeholder, not a host
  if [ -n "$FILE_HOST" ]; then
    SSH_HOST="$FILE_HOST"
    echo "✅ Found Host IP in production.env"
  fi
  
  FILE_KEY=$(grep -E "^(MASTER_VPS_SSH_KEY|CONTROL_VPS_SSH_KEY|VPS_SSH_KEY|SSH_KEY)=" "$ENV_FILE" | head -1 | cut -d'=' -f2- | tr -d "'\"\r")
  # MASTER_VPS_SSH_KEY_B64: the whole key file as one line of base64 (base64 -w0 <keyfile>); wins when set.
  FILE_KEY_B64=$(grep -E "^MASTER_VPS_SSH_KEY_B64=" "$ENV_FILE" | head -1 | cut -d'=' -f2- | tr -d "'\"\r ")
  if [ -n "$FILE_KEY_B64" ]; then
    FILE_KEY=$(printf '%s' "$FILE_KEY_B64" | base64 -d 2>/dev/null || true)
    [ -n "$FILE_KEY" ] || echo "::warning title=Master VPS SSH key::MASTER_VPS_SSH_KEY_B64 is not valid base64."
  fi
  # Only a real private key in the file wins; a placeholder or fingerprint there must
  # not hide a valid MASTER_VPS_SSH_KEY Actions secret.
  if printf '%s' "$FILE_KEY" | grep -q "PRIVATE KEY"; then
    SSH_KEY="$FILE_KEY"
    echo "✅ Found SSH Key in production.env"
  elif [ -n "$FILE_KEY" ]; then
    echo "::warning title=Master VPS SSH key::The SSH key in production.env is not a private key; using the MASTER_VPS_SSH_KEY Actions secret instead."
  fi
  # Password login (Ray's usual way in): MASTER_VPS_USER (default root) + MASTER_VPS_PASSWORD.
  FILE_USER=$(grep -E "^MASTER_VPS_USER=" "$ENV_FILE" | head -1 | cut -d'=' -f2- | tr -d "'\"\r ")
  [ -n "$FILE_USER" ] && SSH_USER="$FILE_USER"
  SSHPASS=$(grep -E "^MASTER_VPS_PASSWORD=" "$ENV_FILE" | head -1 | cut -d'=' -f2- | sed "s/\r$//; s/^'\(.*\)'$/\1/; s/^\"\(.*\)\"$/\1/")
  export SSHPASS
  [ -n "$SSHPASS" ] && echo "::add-mask::$SSHPASS"
fi

# --- Honest gate: missing/invalid credentials FAIL the job loudly. ---
# (Never print key or host values here — names only.)
MISSING=""
if [ -z "$SSH_HOST" ]; then
  MISSING="MASTER_VPS_HOST"
fi
if [ -z "$SSH_KEY" ] && [ -z "$SSHPASS" ]; then
  MISSING="${MISSING:+$MISSING and }MASTER_VPS_SSH_KEY_B64 or MASTER_VPS_PASSWORD"
fi
if [ -n "$MISSING" ]; then
  echo "::error title=Master VPS deploy cannot run::$MISSING not found in Actions secrets or Occultation .env/production.env. Set the missing value(s) so merges to main actually deploy. This job fails RED on purpose until then."
  exit 1
fi

echo "🔐 Setting up SSH connection key..."
if [ -n "$SSH_KEY" ]; then
  SSH="ssh -o StrictHostKeyChecking=no"
  mkdir -p ~/.ssh
  # Support single-line env-file storage: expand literal \n sequences into newlines.
  printf '%b\n' "$SSH_KEY" > ~/.ssh/id_rsa
  chmod 600 ~/.ssh/id_rsa

  if ! grep -q "PRIVATE KEY" ~/.ssh/id_rsa; then
    printf '%s\n' "::error title=Master VPS deploy cannot run::MASTER_VPS_SSH_KEY is not valid private key material (no PEM 'PRIVATE KEY' header found). Store the full private key (multiline, or single-line with \\n escapes) in the Actions secret or in Occultation .env/production.env."
    exit 1
  fi
  if ! ssh-keygen -y -f ~/.ssh/id_rsa >/dev/null 2>&1; then
    echo "::error title=Master VPS deploy cannot run::MASTER_VPS_SSH_KEY is not valid private key material (ssh-keygen could not parse it). Check for truncation, wrong quoting, or a passphrase-protected key."
    exit 1
  fi
else
  # No key: log in with the password (never printed; sshpass reads it from $SSHPASS).
  sudo apt-get install -y -qq sshpass >/dev/null
  SSH="sshpass -e ssh -o StrictHostKeyChecking=no -o PubkeyAuthentication=no"
  echo "🔑 Using password login for the Master VPS"
fi
# Host key: trusted on first use, then checked on every deploy.
KH="$GITHUB_WORKSPACE/.vps-known-hosts/master"
mkdir -p "$(dirname "$KH")"
touch "$KH"
if ! ssh-keygen -F "$SSH_HOST" -f "$KH" >/dev/null 2>&1; then
  ssh-keyscan -T 15 -t ed25519,ecdsa,rsa "$SSH_HOST" 2>/dev/null >> "$KH"
  if ! ssh-keygen -F "$SSH_HOST" -f "$KH" >/dev/null 2>&1; then
    echo "::error title=Master VPS host key::Could not read the VPS host key (ssh-keyscan). Is the host reachable on port 22?"
    exit 1
  fi
  echo "🆕 Master VPS host key saved (first deploy to this host); later deploys check it."
fi
SSH="${SSH/StrictHostKeyChecking=no/StrictHostKeyChecking=yes -o UserKnownHostsFile=$KH}"
# Every remote command runs as root: directly when SSH_USER is root, else through sudo -n (the deploy
# writes /etc, /home/frappe and runs systemctl). printf %q quotes the command once for the remote shell;
# stdin is passed through.
RUN() {
  if [ "$SSH_USER" = root ]; then $SSH "$SSH_USER@$SSH_HOST" "$1"
  else $SSH "$SSH_USER@$SSH_HOST" "sudo -n bash -c $(printf %q "$1")"; fi
}
