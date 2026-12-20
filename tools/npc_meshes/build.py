"""Builds one or more sculpted NPC mesh sets (see README.md).

    python build.py <rig dir> <out dir> minion_melee tower ...

Each model's modeling lives in npcs/<id>.py as build(b: vm.Build), using the
Voyager mesh kit (tools/voyager_meshes/vm.py). Pieces are rigid: give each
one a single bone (b.bone("Body")), never a blend.
"""

import importlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "voyager_meshes"))
import vm  # noqa: E402


def main():
    args = vm.main_args()
    rig_dir, out_dir, ids = args[0], args[1], args[2:]
    os.makedirs(out_dir, exist_ok=True)
    for nid in ids:
        mod = importlib.import_module("npcs." + nid)
        b = vm.Build(os.path.join(rig_dir, nid + ".json"))
        mod.build(b)
        b.save(os.path.join(out_dir, nid + ".json"))


if __name__ == "__main__":
    main()
