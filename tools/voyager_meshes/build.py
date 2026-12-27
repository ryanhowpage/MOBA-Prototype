"""Builds one or more sculpted Voyager meshes (see README.md).

    python build.py <rig dir> <out dir> astronaut keel ...

Each Voyager's modeling lives in voyagers/<id>.py as build(b: vm.Build). A
higher tier skin is built as skins/<skin id>, from skins/<skin id>.py; its later
forms are skins/<skin id>_2 and _3, from the same file as build(b, form).
"""

import importlib
import inspect
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vm  # noqa: E402  (first: it loads Blender)
import skinkit  # noqa: E402


def main():
    args = vm.main_args()
    rig_dir, out_dir, ids = args[0], args[1], args[2:]
    os.makedirs(out_dir, exist_ok=True)
    for vid in ids:
        name, form = vid, 0
        if vid.startswith("skins/"):
            name = vid[:-2] if vid[-2:] in ("_2", "_3") else vid
            form = int(vid[-1]) if name != vid else 1
        else:
            name = "voyagers/" + vid
        mod = importlib.import_module(name.replace("/", "."))
        b = vm.Build(os.path.join(rig_dir, vid + ".json"))
        if form and "form" in inspect.signature(mod.build).parameters:
            mod.build(b, form)
        else:
            mod.build(b)
        if form:
            skinkit.hollow(b)
        os.makedirs(os.path.dirname(os.path.join(out_dir, vid)), exist_ok=True)
        b.save(os.path.join(out_dir, vid + ".json"))


if __name__ == "__main__":
    main()
