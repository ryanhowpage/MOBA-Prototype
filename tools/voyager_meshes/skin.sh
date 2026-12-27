#!/bin/bash
# Builds higher tier skins and loads them into the game:
#   tools/voyager_meshes/skin.sh drydock_rubber_duck corona_sun_king_2
# PYTHON is the Python that has Blender's bpy. Pictures: skin_stage.tscn.
set -e
cd "$(dirname "$0")/../.."
W=${WORK:-/tmp/skin-build}
IDS=$(printf ',skins/%s' "$@"); IDS=${IDS:1}
mkdir -p "$W"
godot --headless --audio-driver Dummy --path . res://tools/voyager_meshes/export_rig.tscn -- ids="$IDS" out="$W/rigs" | grep -a "rig "
"${PYTHON:-python3}" tools/voyager_meshes/build.py "$W/rigs" "$W/out" ${IDS//,/ } | grep -aE "Error|error|tri|surf|warn" || true
godot --headless --audio-driver Dummy --path . res://tools/voyager_meshes/import_mesh.tscn -- in="$W/out" ids="$IDS" 2>&1 | grep -aE "mesh |ERROR"
godot --headless --audio-driver Dummy --path . --import > /dev/null 2>&1
