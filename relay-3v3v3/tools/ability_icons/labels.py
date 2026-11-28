"""Print the contact sheet layout (JSON) for the icons present in <pngdir>."""
import sys, os, re, json
root, pngdir = sys.argv[1], sys.argv[2]
have = set(os.listdir(pngdir))
rows = []
for f in sorted(os.listdir(f"{root}/data")):
    s = open(f"{root}/data/{f}").read() if f.endswith(".tres") else ""
    if 'script_class="ChampionData"' not in s:
        continue
    cid = f[:-5]
    name = re.search(r'^display_name = "(.*)"', s.split("[resource]")[1], re.M).group(1)
    items = []
    for sub in s.split("[sub_resource")[1:]:
        k = re.search(r'^key = "(.)"', sub, re.M)
        dn = re.search(r'^display_name = "(.*)"', sub, re.M)
        if not k and not re.search(r'^trigger = ', sub, re.M):
            continue
        slot = k.group(1).lower() if k else "passive"
        items.append((0 if slot == "passive" else 1 + "qwer".index(slot), {"file": f"{cid}_{slot}.png", "label": f"{'P' if slot == 'passive' else slot.upper()} · {dn.group(1)}"}))
    items = [i for _, i in sorted(items, key=lambda t: t[0]) if i["file"] in have]
    if items:
        rows.append({"title": name, "items": items})
sp = []
for f in sorted(os.listdir(f"{root}/data/spells")):
    s = open(f"{root}/data/spells/{f}").read()
    sid = re.search(r'^id = "(.*)"', s, re.M).group(1)
    dn = re.search(r'^display_name = "(.*)"', s, re.M).group(1)
    if f"spell_{sid}.png" in have:
        sp.append({"file": f"spell_{sid}.png", "label": dn})
for i in range(0, len(sp), 5):
    rows.append({"title": "Spells" if i == 0 else "", "items": sp[i:i + 5]})
print(json.dumps(rows))
