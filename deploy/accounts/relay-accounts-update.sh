#!/bin/bash
set -euo pipefail
umask 077
exec 9>/run/relay-accounts-update.lock
flock -n 9 || exit 0
# The private storage address, once use-storage.sh has set it. Without it the
# GitHub release is used, which needs a public repository.
source=/etc/relay-accounts/update-source
release=https://github.com/ryanhowpage/MOBA-Prototype/releases/download/accounts
if [[ -s $source ]]; then release=$(head -1 "$source"); fi
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
cd "$stage"
fetch() { curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --max-time 120 "$release/$1" -o "$1"; }
fetch relay-accounts.sha256
fetch accounts.env
grep -Eq '^[[:xdigit:]]{64}  relay-accounts$' relay-accounts.sha256
test "$(wc -l < relay-accounts.sha256)" -eq 1
bin=/usr/local/bin/relay-accounts
envfile=/etc/relay-accounts/accounts.env
state=/var/lib/relay-accounts
changed=false
expected=$(cut -d' ' -f1 relay-accounts.sha256)
if [[ ! -x $bin || $(sha256sum "$bin" | cut -d' ' -f1) != "$expected" ]]; then
  fetch relay-accounts
  sha256sum --check --strict relay-accounts.sha256
  changed=true
fi
# Environment files are release data. Only documented keys are accepted.
if grep -Evq '^(#.*|[[:space:]]*|(ACCOUNTS_PUBLIC_URL|DISCORD_CLIENT_ID|DISCORD_FRIENDS|DISCORD_GUILD_ID|DEV_TESTER_ROLE_ID|ACCOUNTS_ADMIN_DISCORD_IDS|ACCOUNTS_SERVER_IPS|ACCOUNTS_STATE_DIR)=[A-Za-z0-9.:,/_-]*)$' accounts.env; then exit 1; fi
grep -Fxq 'ACCOUNTS_STATE_DIR=/var/lib/relay-accounts' accounts.env
url=$(sed -n 's/^ACCOUNTS_PUBLIC_URL=//p' accounts.env)
[[ $url =~ ^https://[a-zA-Z0-9.-]+$ ]]
if ! cmp -s accounts.env "$envfile"; then changed=true; fi
# A first release may intentionally omit the sealed envelope.
status=$(curl --proto '=https' --proto-redir '=https' -sSL --retry 3 --max-time 30 -w '%{http_code}' "$release/secrets.sealed" -o secrets.sealed)
sealed=false
case "$status" in
  200) if ! runuser -u relay-accounts -- cmp -s - "$state/secrets.sealed" < secrets.sealed; then
    runuser -u relay-accounts -- sh -c 'umask 077; tmp=$(mktemp "$1/.sealed.XXXXXX") && cat > "$tmp" && mv -T "$tmp" "$1/secrets.sealed"' sh "$state" < secrets.sealed
    sealed=true
  fi ;;
  403|404) ;; # the storage answers 403 for a file that isn't there
  *) exit 1 ;;
esac
if ! "$changed"; then
  if "$sealed"; then systemctl kill --kill-who=main -s HUP relay-accounts.service; fi
  exit 0
fi
if [[ -x $bin ]]; then cp -p "$bin" "$bin.previous"; fi
if [[ -f $envfile ]]; then cp -p "$envfile" "$envfile.previous"; fi
if [[ -f relay-accounts ]]; then install -m0755 relay-accounts "$bin.new"; mv -T "$bin.new" "$bin"; fi
install -m0644 accounts.env "$envfile.new"
mv -T "$envfile.new" "$envfile"
systemctl restart relay-accounts.service || true
for i in $(seq 1 15); do
  if curl --silent --fail --noproxy '*' --max-time 5 http://127.0.0.1/healthz | jq -e '.ok == true' >/dev/null; then exit 0; fi
  sleep 2
done
if [[ -x $bin.previous ]]; then
  install -m0755 "$bin.previous" "$bin.rollback"; mv -T "$bin.rollback" "$bin"
  if [[ -f $envfile.previous ]]; then cp -p "$envfile.previous" "$envfile.new"; mv -T "$envfile.new" "$envfile"; fi
  systemctl restart relay-accounts.service
fi
exit 1
