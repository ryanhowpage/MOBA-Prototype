"""Point each item .tres at art/items/<id>.png if that file exists."""
import os, re, sys
root = sys.argv[1]
for f in sorted(os.listdir(f"{root}/data/items")):
    if not f.endswith(".tres") or f == "shop_rules.tres":
        continue
    p = f"{root}/data/items/{f}"; s = open(p).read()
    m = re.search(r'^id = "(.*)"', s, re.M)
    if m is None or 'script_class="ItemData"' not in s:
        continue  # not an item (shop rules, champion builds)
    iid = m.group(1)
    if not os.path.exists(f"{root}/art/items/{iid}.png") or 'id="2_icon"' in s:
        continue
    s = s.replace("load_steps=2", "load_steps=3")
    s = s.replace('id="1_item"]\n', f'id="1_item"]\n[ext_resource type="Texture2D" path="res://art/items/{iid}.png" id="2_icon"]\n', 1)
    # The item's own display_name, after [resource] (an active's sub-resource has one too).
    s = re.sub(r'(^\[resource\]\n(?:.*\n)*?display_name = .*\n)', r'\1icon = ExtResource("2_icon")\n', s, count=1, flags=re.M)
    open(p, "w").write(s)
    print("icon ->", iid)
