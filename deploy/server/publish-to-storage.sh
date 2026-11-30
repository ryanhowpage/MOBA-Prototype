#!/usr/bin/env bash
# Publishes server files to the public-read launcher bucket (Vultr Object
# Storage), so the game servers can fetch them without a GitHub login. That
# keeps the servers working while the GitHub repository is private.
#   publish-to-storage.sh build <main|beta> <dir with MOBA.x86_64>
#   publish-to-storage.sh setup            (uploads deploy/server/* from main)
# Layout under the bucket:
#   server/<main|beta>/MOBA.x86_64 and MOBA.x86_64.sha256  (read by update-instance.sh)
#   server/setup/<file>                                     (read by cloud-init*.sh)
# Needs RELAY_S3_ENDPOINT, RELAY_S3_BUCKET, RELAY_S3_ACCESS_KEY and
# RELAY_S3_SECRET_KEY (repository Actions secrets). Uses the AWS CLI that
# GitHub's ubuntu runners ship with.
set -euo pipefail
: "${RELAY_S3_ENDPOINT:?missing}" "${RELAY_S3_BUCKET:?missing}" "${RELAY_S3_ACCESS_KEY:?missing}" "${RELAY_S3_SECRET_KEY:?missing}"
export AWS_ACCESS_KEY_ID="$RELAY_S3_ACCESS_KEY" AWS_SECRET_ACCESS_KEY="$RELAY_S3_SECRET_KEY" AWS_DEFAULT_REGION=us-east-1
ep="$RELAY_S3_ENDPOINT"; case "$ep" in http*) ;; *) ep="https://$ep";; esac
s3() { aws --endpoint-url "$ep" s3 cp --only-show-errors --acl public-read "$@"; }
dest="s3://$RELAY_S3_BUCKET/server"
case "${1:-}" in
build)
	inst="$2"; dir="$3"
	case "$inst" in main|beta) ;; *) echo "instance must be main or beta"; exit 2;; esac
	# Binary first, checksum last: a server only downloads once the checksum
	# changes, so it never sees a new checksum before the matching binary.
	s3 "$dir/MOBA.x86_64" "$dest/$inst/MOBA.x86_64" --content-type application/octet-stream
	s3 "$dir/MOBA.x86_64.sha256" "$dest/$inst/MOBA.x86_64.sha256" --content-type text/plain --cache-control no-cache
	echo "Published server build to server/$inst/"
	;;
setup)
	here="$(cd "$(dirname "$0")" && pwd)"
	for f in setup-vps.sh deploy-instance.sh update-instance.sh moba-server@.service \
			moba-update@.service moba-update@.timer main.env beta.env playtest-monitor.sh \
			moba-setup-refresh.sh moba-setup-refresh.service moba-setup-refresh.path \
			cloud-init.sh cloud-init-beta.sh beta-host.txt; do
		s3 "$here/$f" "$dest/setup/$f" --content-type text/plain --cache-control no-cache
	done
	echo "Published server setup files to server/setup/"
	;;
*) echo "usage: $0 build <main|beta> <dir> | setup"; exit 2;;
esac
