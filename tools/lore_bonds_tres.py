"""Writes data/synergies/<bond_id>.tres for the lore bonds from a spec JSON
(relay-mailbox agents/specs/lore-bonds.json; copy at tools/lore_bonds.json).
Usage: python3 tools/lore_bonds_tres.py [repo root] [spec json]"""
import json, os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..")
spec = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "tools", "lore_bonds.json")
data = os.path.join(root, "data")
paths = {}
for f in os.listdir(data):
    if f.endswith(".tres"):
        t = open(os.path.join(data, f), encoding="utf-8").read()
        if "ChampionData" not in t:
            continue
        m = re.search(r'^display_name = "(.*)"', t.split("\n[resource]", 1)[-1], re.M)
        if m:
            paths[m.group(1)] = "res://data/" + f
paths.setdefault("Q.U.I.N.N.", paths.get("Rover", "res://data/rover.tres"))
paths["The Drone Druid"] = paths.get("The Drone Druid") or paths.get("Drone Druid", "res://data/drone_druid.tres")


def key(label):
    k = label.lower().replace("(%)", "pct").replace("(s)", "s").replace("(m)", "m").replace("(% max health/s)", "pct_max_health_per_s").replace("(% of damage)", "pct_of_damage")
    return re.sub(r"[^a-z0-9]+", "_", k).strip("_")


def num(v):
    return repr(float(v))


def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


spec_d = json.load(open(spec, encoding="utf-8"))
out = os.path.join(data, "synergies")
for b in spec_d["bonds"]:
    ext = ['[ext_resource type="Script" path="res://data/synergy_data.gd" id="1_syn"]']
    lines = []
    if b["template"] != "squad":
        ext.append(f'[ext_resource type="Resource" path="{paths[b["a"]]}" id="2_a"]')
        ext.append(f'[ext_resource type="Resource" path="{paths[b["b"]]}" id="3_b"]')
    params = "{" + ", ".join(f'"{key(l)}": {num(v)}' for l, v in b["nums"]) + "}"
    desc = f'{b["lore"]} {b["trigger"]} {b["effect"]}'
    lines += ['script = ExtResource("1_syn")', f'bond_id = "{b["id"]}"', f'display_name = "{esc(b["name"])}"',
              f'description = "{esc(desc)}"']
    if b["template"] != "squad":
        lines += ['champion_a = ExtResource("2_a")', 'champion_b = ExtResource("3_b")']
    lines += [f'trigger = "{b["template"]}"', f'faction = "{esc(b["faction"])}"', f'params = {params}']
    body = f'[gd_resource type="Resource" script_class="SynergyData" load_steps={len(ext) + 1} format=3]\n\n' + "\n".join(ext) + "\n\n[resource]\n" + "\n".join(lines) + "\n"
    open(os.path.join(out, b["id"] + ".tres"), "w", encoding="utf-8").write(body)
print("wrote", len(spec_d["bonds"]))
