extends Node
## Lists the parts of every Voyager and skin that hang loose, for LooseParts:
##   godot --headless --path . res://tools/loose_parts/bake.tscn
## Takes about a minute and writes data/loose_parts.json. Run it after a model gets a
## new pivot that should swing, or after a mesh is rebuilt with one moved.
##
## A part is found by the name of its pivot in the model script (KINDS). SKIP
## holds pivots with such a name that don't hang: weapons, wings, machinery.
## Add `-- list` to print what was found.

const OUT := "res://data/loose_parts.json"
## Kind -> what its pivots are called, tried in this order.
const KINDS := [
	["robe", "^(robe|_robe|_skirt|_skirt_top|_skirt_mid|_skirt_low|_skirts|_gown|_robe_top|_robe_low|_hoops)$"],
	["whip", "^(_antenna|_mast|_mast_top|_whip(_l|_r)?|_plume|_feeler(s|_l|_r|_tip_l|_tip_r)?|_whisker_(l|r)|_crest_(l|r))$"],
	["tail", "^(_tail|_tail_(a|b|c|mid|tip|end)|_tails|_trunk(_mid|_tip|_end)?|_ear_(l|r)|_ear_tip_(l|r)|_beard(_tip)?|_scarf_links)$"],
	["strand", "^(_scarf(_end)?|_sash(_l|_r)?|_?tail_(l|r)|_ribbons?(2|3|_l|_r)?|_pennants?|_pennant_ends|_flags?(_l|_r|_cloth)?|_hair(_l|_r)?|_braid|_stole_(l|r)|_hood_tip|_hood_tail|_cone|_hat_tail|_cap|_sock|_kelp_(l|r|b)|_ivy|_vines?|_moss|_weed|_cords?|_film_(l|r)(_end)?|_trail(_l|_r|_tip)?|_stream_(l|r)(_low)?|_tape_(l|r)|_thread_(l|r)2?|_silk(_end)?|_whip_(l|r)|_streamers?|_bandana|_neckerchief|_tassel_(l|r)|_mane|_loose|_ticks|_strips_(f|b))$"],
	["hang", "^(_tags?|_loan_tag|_chains?|_chain_(l|r)(2|3)?|_chain_(neck|tips)|_charms?|_keys|_hooks?|_lantern(_l|_r)?|_bell(_l|_r)?|_chimes|_hoses|_hose(_b|_c)?|_cables|_straps?|_strap_(l|r)|_tow|_tether|_umbilical|_sack|_canteen|_scale|_sextant|_tongs|_jar|_handset|_logbook|_fob|_compass|_charter|_badge|_rope|_rope_end|_lasso|_target|_tie|_pendulum|_sling|_rag|_cloth|_pan_(l|r)|_weights|_key_hip|_satchel|_chits|_coil|_cards|_pages|_tools|_pick|_hand_lamp|_hand_mirror|_plumb|_ledger|_hang|_buffers|_beads|_haul|_dial|_towel(_l|_r)?|_post|_flap(s|_l|_r)?|_kettle|_label|_bolt|_sleeve_(l|r)(_low)?|_icicles|_lamps|_case|_number)$"],
	["cloth", "^(_cape(_l|_r|_low|_end|_l_low|_r_low)?|_cloak(_l|_r|_b|_low|_low_l|_low_r|_strips)?|_coat(_l|_r|_b|_back|_l_low|_r_low|_low_l|_low_r)?|_robe_(l|r|f|b|back)|_gown_(l|r)|_skirt_(f|b)|_apron(_l|_r|_f|_b)?|_tabard(_f|_b)?|_mantle(_l|_r|_b|_low)?|_train(_mid|_tip|_end|_low)?|_drape|_poncho|_jacket|_foil(_l|_r|_b)?|_panel_(f|b)|_veil(_end)?|_head_veil|_sail(_low)?|_tarp|_banner(_l|_r|_end)?|_big_banner(_end)?|_wrap|_flap|_tab_(l|r)|_low|_(day|night)_(back|front)|_sode_(l|r)|_wool_(f|b|l|r)|_fins|_awning)$"],
]
## "voyager:pivot" (or "skin:pivot") that only sound loose.
const SKIP := [
	"salvor:_hook", "goobler:_hook", "hawser:_cable", "rover:_mast", "klaxon:_mast", "chorus:_mast",
	"torque:_lever", "cinder:_fins", "lumen:_fins", "sable:_cloak_strips", "chorus:_trunk", "quasar:_dial", "tachyon:_dial", "cordon:_hook",
	"magnetar:_chains", "oort:_chains", "glass:_wrap", "regolith:_chain", "vesper:_coil", "summit:_coil",
	"parsec:_flap_l", "parsec:_flap_r", "geyser:_flaps", "drogue:_tarp", "coupler:_buffers",
	"comet:_tail", "sharkbite:_tail", "crucible:_hoops", "epoch:_dial", "meridian:_flag_pole",
	"vela:_sail", "salvor_davys_locker:_sail", "keel_ghost_fleet:_sail", "keel_ghost_fleet:_sail_low",
	"solstice:_dial", "solstice_longest_day:_dial", "equinox:_post", "coil_heavyweight:_post",
	"ansible_twin_oracles:_loose", "spall_mother_lode:_cap", "magnetar_black_heart:_cap",
]
const JOINTS := ["hips", "torso", "head", "leg_l", "leg_r", "arm_l", "arm_r", "hand_l", "hand_r", "motion_body"]


func _ready() -> void:
	var looks: Array = []
	for f in DirAccess.get_files_at(ChampionModel.MODEL_DIR):
		if f.ends_with(".gd") and ResourceLoader.exists("res://data/%s.tres" % f.get_basename()):
			looks.append([f.get_basename(), ""])
	for s in VoyagerSkins.every():
		looks.append([VoyagerSkins.every()[s]["voyager"], s])
	var rules: Array = []
	for k in KINDS:
		rules.append([k[0], RegEx.create_from_string(k[1])])
	var out := {}
	for look in looks:
		var m := ChampionModel.create(load("res://data/%s.tres" % look[0]), Color.BLUE, look[1])
		if m == null:
			continue
		add_child(m)
		var kit := SkinKit.of(look[1])
		for form in range(1, (kit.forms if kit != null else 1) + 1):
			if form > 1:
				m.set_form(form)
			var id := VoyagerSkins.mesh_of(look[0], look[1], form)
			if m.form == form and m.sculpted != null and not out.has(id):
				var rows := _rows(m, look, rules)
				if not rows.is_empty():
					out[id] = rows
		m.free()
	var ids := out.keys()
	ids.sort()
	var lines := PackedStringArray()
	for id in ids:
		lines.append("%s: %s" % [JSON.stringify(id), JSON.stringify(out[id])])
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string("{\n" + ",\n".join(lines) + "\n}\n")
	file.close()
	if "list" in OS.get_cmdline_user_args():
		for id in ids:
			var said := PackedStringArray()
			for r in out[id]:
				said.append("%s=%s %.2f" % [r[0], r[1], Vector3(r[2], r[3], r[4]).length()])
			print("%s  %s" % [id, ", ".join(said)])
	print("%d looks written to %s" % [out.size(), OUT])
	get_tree().quit()


## One row per loose pivot, each after the one it hangs on: [name, kind, the
## way it hangs to its far end (x, y, z), the way out from the body (x, y, z)],
## both in the pivot's own space at rest.
func _rows(m: ChampionModel, look: Array, rules: Array) -> Array:
	var mesh := m.sculpted.body.mesh as ArrayMesh
	var bones: Array = mesh.get_meta("bones", [])
	# The points each bone carries most of.
	var held := {}
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bone = a[Mesh.ARRAY_BONES]
		var share = a[Mesh.ARRAY_WEIGHTS]
		var per: int = bone.size() / at.size()
		for i in at.size():
			var best := i * per
			for j in range(i * per, i * per + per):
				if share[j] > share[best]:
					best = j
			if not held.has(bone[best]):
				held[bone[best]] = PackedVector3Array()
			held[bone[best]].append(at[i])
	var found: Array = []
	for p in m.get_property_list():
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or p.name in JOINTS:
			continue
		var kind := ""
		for r in rules:
			if kind == "" and r[1].search(p.name) != null:
				kind = r[0]
		if kind == "" or "%s:%s" % [look[0], p.name] in SKIP or "%s:%s" % [look[1], p.name] in SKIP:
			continue
		var v = m.get(p.name)
		if v is Node3D:
			_add(m, found, v, p.name, kind, bones, held)
		elif v is Array:
			for i in v.size():
				if v[i] is Node3D:
					_add(m, found, v[i], "%s/%d" % [p.name, i], kind, bones, held)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return found.map(func(f: Array) -> Array: return f[0])


func _add(m: ChampionModel, found: Array, n: Node3D, called: String, kind: String, bones: Array, held: Dictionary) -> void:
	if n == null or not m.is_ancestor_of(n):
		return
	var bind := Transform3D()
	var own := false
	var points := PackedVector3Array()
	for i in bones.size():
		var d: Node3D = m.sculpted.drivers[i]
		if d == n:
			bind = bones[i]["bind"]
			own = true
		if d == n or n.is_ancestor_of(d):
			points.append_array(held.get(i, PackedVector3Array()))
	# Two names for one pivot (robe, _robe) are one part.
	if not own or points.is_empty() or found.any(func(f: Array) -> bool: return f[2] == n):
		return
	var mid := Vector3.ZERO
	for p in points:
		mid += p
	mid /= points.size()
	var inv := bind.affine_inverse()
	var way := inv * mid
	# Held by its middle, it has nothing to swing.
	if way.length() < 0.03:
		return
	var far := 0.0
	for p in points:
		far = maxf(far, (inv * p).dot(way.normalized()))
	if far < 0.08:
		return
	var tip := way.normalized() * far
	var out := Vector3(mid.x, 0, mid.z)
	if out.length() > 0.06:
		# A body is wider than it is deep, so what hangs at its back or front
		# mostly faces that way, even off to one side.
		out = (inv.basis * Vector3(out.x / 0.0625, 0, out.z / 0.0225).normalized()).normalized()
	else:
		out = Vector3.ZERO
	var deep := 0
	var up: Node = n
	while up != m:
		deep += 1
		up = up.get_parent()
	# What lies on a robe may hardly press into it.
	if m.robe != null and m.robe != n and m.robe.is_ancestor_of(n) and kind in ["cloth", "strand"]:
		kind = "panel" if out != Vector3.ZERO else "robe"
	var row: Array = [called, kind]
	for x in [tip.x, tip.y, tip.z, out.x, out.y, out.z]:
		row.append(snappedf(x, 0.001))
	found.append([row, deep * 1000 + found.size(), n])
