#!/bin/bash
# Builds higher tier skins and loads them into the game:
#   tools/voyager_meshes/skin.sh drydock_rubber_duck corona_sun_king_2
# PYTHON is the Python that has Blender's bpy. Pictures: skin_stage.tscn.
set -eo pipefail

# grep returns 1 for quiet builds. Keep real errors from either pipeline stage.
filter_log() {
    grep -aE "$1" || [[ $? == 1 ]]
}
cd "$(dirname "$0")/../.."
W=${WORK:-/tmp/skin-build}
(( $# )) || { echo "Pass one or more skin IDs" >&2; exit 1; }
IDS=$(printf ',skins/%s' "$@"); IDS=${IDS:1}
for skin in "$@"; do
    [[ $skin =~ ^[a-zA-Z0-9_]+$ ]] || { echo "Invalid skin ID: $skin" >&2; exit 1; }
done
mkdir -p "$W"
for skin in "$@"; do
    rm -f -- "$W/rigs/skins/$skin.json" "$W/out/skins/$skin.json"
done
godot --headless --audio-driver Dummy --path . res://tools/voyager_meshes/export_rig.tscn -- ids="$IDS" out="$W/rigs" | filter_log "rig "
"${PYTHON:-python3}" tools/voyager_meshes/build.py "$W/rigs" "$W/out" ${IDS//,/ } | filter_log "Error|error|tri|surf|warn"
for skin in "$@"; do
    [[ -s "$W/out/skins/$skin.json" ]] || { echo "Missing mesh for $skin" >&2; exit 1; }
done
godot --headless --audio-driver Dummy --path . res://tools/voyager_meshes/import_mesh.tscn -- in="$W/out" ids="$IDS" 2>&1 | filter_log "mesh |ERROR"
godot --headless --audio-driver Dummy --path . --import > /dev/null 2>&1
