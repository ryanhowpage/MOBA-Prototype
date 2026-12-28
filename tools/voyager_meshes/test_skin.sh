#!/bin/bash
# Exercise skin.sh without starting Godot or Blender.
set -eu
cd "$(dirname "$0")"
WORK=$(mktemp -d)
export WORK PYTHON=fake_build
trap 'rm -rf -- "$WORK"' EXIT
mkdir -p "$WORK/out/skins" "$WORK/rigs/skins"
godot() {
    case "$*" in
        *export_rig*) echo rig > "$WORK/rigs/skins/a.json" ;;
        *import_mesh*) touch "$WORK/imported" ;;
    esac
}
fake_build() {
    echo fresh > "$WORK/out/skins/a.json"
    case "$MODE" in
        crash) echo "Error in second skin"; return 42 ;;
        quiet) echo fresh > "$WORK/out/skins/b.json" ;;
    esac
}
export -f godot fake_build
echo untouched > "$WORK/out/skins/other.json"
for mode in crash incomplete quiet; do
    echo stale > "$WORK/out/skins/b.json"
    status=0
    MODE=$mode bash skin.sh a b || status=$?
    case "$mode" in
        crash) [[ $status == 42 && ! -e "$WORK/imported" ]] ;;
        incomplete) [[ $status != 0 && ! -e "$WORK/imported" ]] ;;
        quiet) [[ $status == 0 && -e "$WORK/imported" ]] ;;
    esac
    [[ $(cat "$WORK/out/skins/other.json") == untouched ]]
done
