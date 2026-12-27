#!/bin/bash
# Moves the account server from the GitHub release to the private storage
# address, so its updates keep working once the repository is private. Run
# once, as root, on the account server:
#   A=<the address printed by: python tools/server_publish.py base>
#   curl -fsSL $A/accounts/use-storage.sh | bash -s -- $A
# It only replaces the update script and its source. The service isn't
# restarted, and it stops without changing anything if the storage doesn't
# hold the version this server runs. To go back while the repository is
# public: rm /etc/relay-accounts/update-source
set -euo pipefail
umask 077
base="${1:-}/accounts"
if [[ ! "$base" =~ ^https://[A-Za-z0-9./_-]+$ ]]; then echo "Usage: use-storage.sh <address>"; exit 2; fi
[[ -x /usr/local/sbin/relay-accounts-update ]] || { echo "This isn't the account server; nothing changed."; exit 1; }
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
fetch() { curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --max-time 60 "$base/$1" -o "$stage/$1"; }
fetch relay-accounts.sha256
fetch accounts.env
fetch relay-accounts-update.sh
bash -n "$stage/relay-accounts-update.sh"
want=$(cut -d' ' -f1 "$stage/relay-accounts.sha256")
have=$(sha256sum /usr/local/bin/relay-accounts | cut -d' ' -f1)
if [[ "$want" != "$have" ]] || ! cmp -s "$stage/accounts.env" /etc/relay-accounts/accounts.env; then
	echo "The storage holds a different version (${want:0:12}) or settings than this server runs (${have:0:12})."
	echo "Nothing changed. Let the server finish updating, then run this again."
	exit 1
fi
install -m0755 "$stage/relay-accounts-update.sh" /usr/local/sbin/relay-accounts-update.new
mv -T /usr/local/sbin/relay-accounts-update.new /usr/local/sbin/relay-accounts-update
echo "$base" > "$stage/update-source"
install -m0600 "$stage/update-source" /etc/relay-accounts/update-source
/usr/local/sbin/relay-accounts-update
echo "Done: the account server now gets its updates from the storage."
