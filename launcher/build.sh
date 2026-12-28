#!/bin/sh
# Builds the three Windows apps into launcher/build/. Each needs its own Windows
# resources (icon, name, version). Requires Go 1.26+ and windres.
set -eu
cd "$(dirname "$0")"
if command -v llvm-windres-18 >/dev/null 2>&1; then WINDRES=llvm-windres-18; else WINDRES=${WINDRES:-windres}; fi
mkdir -p build
export GOOS=windows GOARCH=amd64 CGO_ENABLED=0
resource=rsrc_windows_amd64.syso
trap 'rm -f "$resource"' EXIT
build_app() {
    name=$1 version=$2 flags=$3
    shift 3
    echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo "Invalid $name version" >&2; exit 1; }
    "$WINDRES" --target=pe-x86-64 -O coff "$@" \
        "-DVERSION_NUMBERS=$(echo "$version" | tr . ,),0" "-DAPP_VERSION=$version" \
        launcher.rc -o "$resource"
    go build -trimpath -ldflags "-H windowsgui -s -w $flags" -o "build/$name.exe" .
    ls -l "build/$name.exe"
}
build_app RelayLauncher "$(sed -n 's/^const Version = "\(.*\)"[[:space:]]*$/\1/p' app.go)" ""
build_app RelaySpectator "$(sed -n 's/^const SpectatorVersion = "\(.*\)"[[:space:]]*$/\1/p' flavor.go)" "-X main.flavor=spectator" -DSPECTATOR
# RelayReplays.exe: opens replays of past versions (replays/).
(cd replays && "$WINDRES" --target=pe-x86-64 -O coff replays.rc -o "$resource")
go build -trimpath -ldflags "-H windowsgui -s -w" -o build/RelayReplays.exe ./replays
ls -l build/RelayReplays.exe
