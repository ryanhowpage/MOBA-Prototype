"""Builds one or more sculpted Voyager meshes (see README.md).

    python build.py <rig dir> <out dir> astronaut keel ...

Each Voyager's modeling lives in voyagers/<id>.py as build(b: vm.Build).
"""

import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vm  # noqa: E402


def main():
    args = vm.main_args()
    rig_dir, out_dir, ids = args[0], args[1], args[2:]
    os.makedirs(out_dir, exist_ok=True)
    for vid in ids:
        mod = importlib.import_module("voyagers." + vid)
        b = vm.Build(os.path.join(rig_dir, vid + ".json"))
        mod.build(b)
        b.save(os.path.join(out_dir, vid + ".json"))


if __name__ == "__main__":
    main()
