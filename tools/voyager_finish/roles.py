"""Lists what each sculpted Voyager's painted surfaces are made of, read from
the names in the model scripts (tools/voyager_meshes): LEATHER = "rgb:2A231F+ink"
is leather. Writes data/voyager_finishes.json, which visuals/voyager_finish.gd
reads; a surface that isn't listed is judged by its color there.

  python3 -I tools/voyager_finish/roles.py      (from the repository root)
"""
import glob
import json
import os
import re

ROLE = r'(?:rgb:[0-9A-Fa-f]{6}|hull|trim|paint2|accent|var:\w+)(?:\+\w+)*'
NAMES = {
    "canvas": "CLOTH CLOTH_FLAT CANVAS SAND TAN PATCH ROPE CRATE",
    "linen": "LINEN ROBE SHIRT VEIL LINING COAT_IN CREAM_CLOTH",
    "twill": "SUIT COAT JACKET PANTS SOFT",
    "leather": "LEATHER STRAP BOOT GLOVE GRIP WALNUT WALNUT_IN HIDE HAND",
    "rubber": "RUBBER BLACK HOSE",
    "glass": "VISOR GLASS LENS PANE MIRROR SCOPE",
}
KIND = {n: k for k, names in NAMES.items() for n in names.split()}

# What the names don't say. "white" is the paint laid on corner by corner: black
# corners are still rubber and brown ones leather, unless the kind ends in "!".
HULL = {
    "linen": "corona drone_druid epoch ion mirage quasar solstice stowaway",
    "twill": "capcom gyre keel magnetar meridian photon salvor strafe vela",
    "canvas": "drogue goobler roche spall summit vesper",
    "leather": "crucible",
}
WHITE = {
    "linen": "corona drone_druid hush ion quasar solstice stowaway wane",
    "linen!": "mirage",
    "canvas!": "sable",
    "twill": "bloom capcom gyre meridian strafe",
    "canvas": "bivouac drogue goobler hawser roche shear",
    "quilt": "oort",
    "leather": "crucible",
    "frost": "comet geyser",
    "paint": "accretor ansible chorus cordon coupler drydock klaxon lagrange lodestar lumen monolith orrery "
             "pickler regolith rover torque umbra vigil",
}
MORE = {
    "crucible": {"rgb:7A6E63+ink": "leather"},
    "epoch": {"rgb:EFE2C4+ink": "linen", "rgb:1F6F6A+ink": "linen"},
    "keel": {"rgb:2F8079+ink": "twill", "rgb:DDD6C4+ink": "twill"},
    "magnetar": {"rgb:C6CCDA+ink": "twill"},
    "summit": {"rgb:EAD9B2+ink": "canvas"},
}

out = {}
for path in sorted(glob.glob("tools/voyager_meshes/voyagers/*.py") + glob.glob("tools/voyager_meshes/skins/*.py")):
    name = os.path.basename(path)[:-3]
    if name.startswith("_") or name == "o6kit":
        continue
    text = open(path, encoding="utf-8").read()
    rows = {}
    for const, role in re.findall(r'^([A-Z][A-Z0-9_]*)\s*=\s*"(%s)"' % ROLE, text, re.M):
        kind = KIND.get(const)
        # White surfaces are painted corner by corner, so one name doesn't
        # cover them; metal paint is metal unless it is a visor.
        if kind is None or role.startswith("rgb:FFFFFF") or ("+metal" in role and kind != "glass"):
            continue
        rows[role] = kind
    # A visor is a pane merged with its back, or drawn as VISOR.
    for role in re.findall(r'merge\(glass[^"\n]*"(%s)"' % ROLE, text):
        rows[role] = "glass"
    for kind, ids in HULL.items():
        if name in ids.split():
            rows["hull+ink"] = rows["hull"] = kind
    for kind, ids in WHITE.items():
        if name in ids.split():
            rows["white"] = kind
    rows.update(MORE.get(name, {}))
    if rows:
        out[name] = rows
with open("data/voyager_finishes.json", "w", encoding="utf-8", newline="\n") as f:
    json.dump(out, f, indent="\t", sort_keys=True)
    f.write("\n")
print(len(out), "models,", sum(map(len, out.values())), "surfaces")
