class_name NpcModels
extends RefCounted
## Visual models for everything that is not a champion: lane creeps, neutral
## jungle monsters and the objectives (Salvage drones, the Relay Gate and its
## beast, tower ruins). Presentation only: each builder returns a Node3D to add
## under a unit in its `_build_visual()`. Nothing here touches the simulation.
##
## Conventions every builder follows:
## - Unit models are built for radius 1.0, standing at the origin and facing +Z
##   (the way Unit.face_point turns a unit). Scale the returned node by the
##   unit's radius.
## - Ruins are built in real meters, to fit TowerRuin's 1.5 m pad.
## - The root animates itself (idle bob, spin, sway). A child named "Body" holds
##   the main shape; glow parts are named "Eye" or "Core" so gameplay can flash
##   them on a hit.
## - Each model carries its idle particles (see NpcFx); call NpcFx.hit and
##   NpcFx.death from gameplay for the one-shot bursts.
## - Team units glow in their team color. Neutrals glow in DarkRelay.NEBULA, so
##   they never read as either team. Salvage loot glows in LOOT.

## Gold glow of the Salvage drone that carries the payout.
const LOOT := Color("FFC857")
## Hot white-cyan of the Relay Gate's field.
const RELAY := Color("8FF3FF")
## Hull tint of neutral creatures: the hull pushed toward the nebula.
const WILD_HULL := Color("221B36")
## The drift jelly's soft parts (skirt, arms), painted darker per vertex on
## its sculpted mesh.
const JELLY_FLESH := Color("E4DCF2")
## The gate field's swirl.
const GATE_FIELD := preload("res://visuals/shaders/fx_gate_field.gdshader")


# Store the finished geometry, never a live node. PackedScene shares meshes and
# materials but instantiates fresh transforms, particles and animation scripts.
# Rig's runtime references aren't serialized, so record paths to the parts.
static var _models := {}
## Off keeps every part a node of its own (tools/npc_meshes exports models
## part by part).
static var batching := true


static func _remember(key: Array, rig: Rig) -> void:
	_batch(rig)
	var scene := PackedScene.new()
	var nodes := rig.find_children("*", "", true, false)
	for child in nodes:
		child.owner = rig
	var result := scene.pack(rig)
	for child in nodes:
		child.owner = null
	if result != OK:
		return
	var anims := rig._anims.duplicate(true)
	for a in anims:
		a[0] = rig.get_path_to(a[0])
	var parts := {}
	for k in rig.parts:
		parts[k] = rig.get_path_to(rig.parts[k])
	_models[key] = [scene, anims, parts]


static func _instance(key: Array) -> Rig:
	if not _models.has(key):
		return null
	var entry: Array = _models[key]
	var rig: Rig = entry[0].instantiate()
	rig._anims = entry[1].duplicate(true)
	for a in rig._anims:
		a[0] = rig.get_node(a[0])
	for k in entry[2]:
		rig.parts[k] = rig.get_node(entry[2][k])
	return rig


# ------------------------------------------------------------------ lane creeps

## Mesh set endings of the looks a lane creep can wear, by Minion.look: as
## built, Armored, Heavy and super minion. Every look hangs on the same parts
## and draws as many surfaces, so animations and draw calls stay the same.
const CREEP_LOOKS := ["", "_armored", "_heavy", "_super"]


## A lane creep. `kind` matches Minion.kind: "melee", "caster" or "cannon";
## `look` is an index into CREEP_LOOKS.
static func lane_creep(kind: String, team_color: Color, look := 0) -> Node3D:
	if kind not in ["caster", "cannon"]:
		kind = "melee"
	look = clampi(look, 0, CREEP_LOOKS.size() - 1)
	# A super minion really is stronger, so its look is never switched off.
	if look != CREEP_LOOKS.size() - 1 and not Display.effect("minion_looks"):
		look = 0
	var key := [&"lane", kind, team_color, look]
	var m := _instance(key)
	if m == null:
		match kind:
			"caster":
				m = _lancet(team_color)
			"cannon":
				m = _siege_crawler(team_color)
			_:
				m = _bulwark(team_color)
		NpcLook.restyle(m, NpcLook.MINION, team_color)
		NpcSculpt.apply(m, "minion_" + kind + CREEP_LOOKS[look], NpcLook.MINION)
		_remember(key, m)
	NpcFx.add_idle(m, kind, team_color)
	# Wind-up, strike, walk and death poses (visuals/creep_anim.gd).
	var anim := CreepAnim.new()
	anim.name = "CreepAnim"
	anim.kind = kind
	anim.team_color = team_color
	m.add_child(anim)
	return m


## Melee: a hovering wedge with a heavy front shield and two forward blades.
static func _bulwark(tc: Color) -> Node3D:
	var rig := Rig.new()
	var body := _pivot(rig, "Body", Vector3(0, 1.15, 0))
	rig.anim(body, "bob", 0.08, 2.6)
	var hull := _hull(tc.darkened(0.7), tc, 0.04, 2.6)
	var dark := _hull(DarkRelay.HULL, tc, 0.035, 2.0)
	# Chassis, slightly tapered toward the back.
	_mi(body, _cyl(0.55, 0.75, 1.0, 4), hull, Vector3(0, 0, -0.05), Vector3(0, 45, 0), Vector3(1.0, 1.0, 1.15))
	# Front shield: a tall slab leaning back, with a lit slit.
	_mi(body, _box(1.5, 1.25, 0.18), dark, Vector3(0, 0.05, 0.62), Vector3(-14, 0, 0))
	_mi(body, _box(1.6, 0.16, 0.24), dark, Vector3(0, 0.72, 0.5), Vector3(-14, 0, 0))
	var eye := _mi(body, _box(0.8, 0.09, 0.05), DarkRelay.glow_mat(tc, 3.5), Vector3(0, 0.28, 0.74), Vector3(-14, 0, 0))
	eye.name = "Eye"
	# Side blades jutting forward, hinged near the back so they can sweep
	# in for a scissor slash (CreepAnim).
	for s in [-1.0, 1.0]:
		var blade := _pivot(body, "", Vector3(s * 0.85, -0.25, -0.1))
		_mi(blade, _box(0.12, 0.3, 1.1), dark, Vector3(0, 0, 0.55), Vector3(0, s * -8.0, 0))
		_mi(blade, _box(0.08, 0.06, 0.9), DarkRelay.glow_mat(tc, 2.5), Vector3(0, -0.17, 0.6), Vector3(0, s * -8.0, 0))
		rig.pose_part("blade_r" if s > 0.0 else "blade_l", blade)
	# Thruster glow under the belly.
	_thruster(body, tc, Vector3(0, -0.55, -0.1), 0.35)
	rig.pose_part("body", body)
	return rig


## Caster: a slim diamond spindle with a spinning emitter ring and a lens.
static func _lancet(tc: Color) -> Node3D:
	var rig := Rig.new()
	var body := _pivot(rig, "Body", Vector3(0, 1.45, 0))
	rig.anim(body, "bob", 0.12, 2.0)
	var hull := _hull(tc.darkened(0.7), tc, 0.035, 2.8)
	_mi(body, _cyl(0.0, 0.5, 1.1, 6), hull, Vector3(0, 0.55, 0))
	_mi(body, _cyl(0.5, 0.0, 0.9, 6), hull, Vector3(0, -0.45, 0))
	# Two swept fins.
	var dark := _hull(DarkRelay.HULL, tc, 0.03, 2.0)
	for s in [-1.0, 1.0]:
		_mi(body, _box(0.7, 0.08, 0.35), dark, Vector3(s * 0.55, 0.05, -0.2), Vector3(0, s * 25.0, s * -20.0))
	var ring_node := _pivot(body, "Ring", Vector3.ZERO)
	_mi(ring_node, _torus(0.66, 0.76), DarkRelay.glow_mat(tc, 2.2), Vector3.ZERO, Vector3(78, 0, 0))
	for i in 3:
		var a := TAU * i / 3.0
		_mi(ring_node, _box(0.12, 0.12, 0.12), DarkRelay.glow_mat(DarkRelay.SIGNAL, 2.0), Vector3(cos(a) * 0.71, sin(a) * 0.71 * 0.2, sin(a) * 0.71))
	rig.anim(ring_node, "spin", 0.0, 2.2)
	var eye := _mi(body, _sph(0.2), DarkRelay.glow_mat(tc, 4.0), Vector3(0, 0.1, 0.42))
	eye.name = "Eye"
	_thruster(body, tc, Vector3(0, -0.95, 0), 0.2)
	rig.pose_part("body", body)
	rig.pose_part("ring", ring_node)
	rig.pose_part("eye", eye)
	return rig


## Cannon: a low four-legged crawler with a long-barreled turret.
static func _siege_crawler(tc: Color) -> Node3D:
	var rig := Rig.new()
	var body := _pivot(rig, "Body", Vector3(0, 0.75, 0))
	rig.anim(body, "bob", 0.03, 5.0)
	var hull := _hull(tc.darkened(0.7), tc, 0.04, 2.4)
	var dark := _hull(DarkRelay.HULL, tc, 0.035, 1.8)
	# Chassis with an armored nose.
	_mi(body, _box(1.3, 0.5, 1.6), hull)
	_mi(body, _box(1.1, 0.35, 0.5), dark, Vector3(0, -0.05, 0.9), Vector3(20, 0, 0))
	# Legs: hip blocks and feet splayed to the corners.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var hip := _pivot(body, "", Vector3(sx * 0.62, -0.05, sz * 0.6))
			_mi(hip, _box(0.18, 0.18, 0.6), dark, Vector3(sx * 0.18, -0.2, sz * 0.12), Vector3(sz * 20.0, 0, sx * 50.0))
			_mi(hip, _box(0.25, 0.08, 0.3), dark, Vector3(sx * 0.42, -0.68, sz * 0.2))
			# Legs step in diagonal pairs while it walks (CreepAnim).
			rig.pose_part("leg_%s%s" % ["r" if sx > 0.0 else "l", "f" if sz > 0.0 else "b"], hip)
	# Turret and barrel.
	var turret := _pivot(body, "Turret", Vector3(0, 0.45, -0.1))
	_mi(turret, _cyl(0.42, 0.5, 0.4, 8), hull)
	# The barrel elevates on the wind-up and kicks back when it fires.
	var barrel := _pivot(turret, "Barrel", Vector3(0, 0.08, 0.1))
	_mi(barrel, _cyl(0.11, 0.14, 1.5, 10), dark, Vector3(0, 0, 0.75), Vector3(90, 0, 0))
	_mi(barrel, _torus(0.12, 0.2), DarkRelay.glow_mat(tc, 3.0), Vector3(0, 0, 1.48), Vector3(90, 0, 0))
	var muzzle := _pivot(barrel, "Muzzle", Vector3(0, 0, 1.6))
	# Power cells on the back.
	var core := _mi(body, _box(0.8, 0.22, 0.22), DarkRelay.glow_mat(tc, 3.0), Vector3(0, 0.12, -0.85))
	core.name = "Core"
	var eye := _mi(body, _box(0.5, 0.07, 0.05), DarkRelay.glow_mat(DarkRelay.SIGNAL, 2.5), Vector3(0, 0.12, 1.06), Vector3(20, 0, 0))
	eye.name = "Eye"
	rig.pose_part("body", body)
	rig.pose_part("turret", turret)
	rig.pose_part("barrel", barrel)
	rig.pose_part("muzzle", muzzle)
	rig.pose_part("core", core)
	# Joints of the sculpted model (no part of their own): the knees and the
	# recoil spade under the tail.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var leg := "%s%s" % ["r" if sx > 0.0 else "l", "f" if sz > 0.0 else "b"]
			rig.pose_part("knee_" + leg, _pivot(rig.parts["leg_" + leg], "", Vector3(sx * 0.33, 0.16, sz * 0.14)))
	rig.pose_part("spade", _pivot(body, "Spade", Vector3(0, -0.12, -0.80)))
	return rig


# ------------------------------------------------------------------ jungle

## A neutral jungle monster. `model_id` comes from CampData.model_id:
## "minor_a" (shardback mites), "minor_b" (drift jellies), "minor_c" (scrap
## hounds), "major" (the hollow warden), "raider" (the Raider Pack,
## visuals/raider_model.gd) or "sentinel" (the Overclock Sentinel buff camp,
## visuals/sentinel_model.gd). `leader` is the big first monster of
## a minor camp: same creature, more crystal and armor.
static func jungle(model_id: String, leader := false) -> Node3D:
	if model_id not in ["minor_b", "minor_c", "prism_koi", "scrap_scout", "major", "raider", "sentinel", "salvage_hauler", "relay_beast"]:
		model_id = "minor_a"
	var key := [&"jungle", model_id, leader]
	var m := _instance(key)
	if m == null:
		match model_id:
			"minor_b":
				m = _drift_jelly(leader)
			"minor_c":
				m = _scrap_hound(leader)
			"prism_koi":
				m = PrismKoiModel.build()
			"scrap_scout":
				m = ScrapScoutModel.build(leader)
			"major":
				m = _hollow_warden()
			"raider":
				m = RaiderModel.build(leader)
			"sentinel":
				m = SentinelModel.build()
			"salvage_hauler":
				m = salvage_hauler(LOOT)
			"relay_beast":
				# The Relay leviathan (online its puppet is a plain Monster).
				m = relay_beast()
			_:
				m = _shardback(leader)
		if model_id not in ["salvage_hauler", "relay_beast"]:  # those restyle themselves
			NpcLook.restyle(m, NpcLook.wild(model_id))
			NpcSculpt.apply(m, sculpt_id(model_id, leader), NpcLook.wild(model_id))
		_remember(key, m)
	if model_id != "relay_beast":  # relay_beast() adds its own idle glow
		NpcFx.add_idle(m, model_id, DarkRelay.NEBULA)
	# Attack and death poses (visuals/monster_anim.gd). A creature with its
	# own moves adds its MonsterAnim subclass in its builder; the rest get
	# the generic lunge and slump.
	var anim := m.get_node_or_null("MonsterAnim") as MonsterAnim
	if anim == null:
		anim = MonsterAnim.new()
		m.add_child(anim)
	anim.model_id = model_id
	return m


## The sculpted mesh set (NpcSculpt, tools/npc_meshes) for jungle model
## `model_id`: leaders of the minor camps, the scouts and the Raiders carry
## more armor, so they have their own set.
static func sculpt_id(model_id: String, leader: bool) -> String:
	if leader and model_id in ["minor_a", "minor_b", "minor_c", "scrap_scout", "raider"]:
		return model_id + "_leader"
	return model_id


## Minor A: a flat crab-like crawler with glowing crystal shards on its back.
static func _shardback(leader: bool) -> Node3D:
	var rig := Rig.new()
	var nc := DarkRelay.NEBULA
	var body := _pivot(rig, "Body", Vector3(0, 0.55, 0))
	rig.anim(body, "bob", 0.03, 4.0)
	var hull := _hull(WILD_HULL, nc, 0.04, 2.2)
	_mi(body, _sph(0.75), hull, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.45, 1.15))
	_mi(body, _sph(0.32), hull, Vector3(0, 0.02, 0.72), Vector3.ZERO, Vector3(1.0, 0.6, 0.8))
	var eye := _pivot(body, "Eye", Vector3(0, 0.12, 0.92))
	for s in [-1.0, 1.0]:
		_mi(eye, _sph(0.07), DarkRelay.glow_mat(nc.lightened(0.4), 4.0), Vector3(s * 0.12, 0, 0))
	# Legs: three a side, thin and bent.
	for s in [-1.0, 1.0]:
		for i in 3:
			var z := 0.35 - i * 0.4
			# MonsterAnim walks them: the hip swings, the knee lifts.
			var leg := _pivot(body, "", Vector3(s * 0.55, -0.05, z))
			rig.pose_part("leg_%s%d" % ["r" if s > 0 else "l", i], leg)
			_mi(leg, _box(0.5, 0.07, 0.07), hull, Vector3(s * 0.22, 0.08, 0), Vector3(0, 0, s * 25.0))
			var knee := _pivot(leg, "", Vector3(s * 0.44, 0.08, 0))
			rig.pose_part("knee_%s%d" % ["r" if s > 0 else "l", i], knee)
			_mi(knee, _box(0.07, 0.5, 0.07), hull, Vector3(s * 0.01, -0.26, 0), Vector3(0, 0, s * -15.0))
		# Pincers: a fixed jaw and a hinged finger that opens and clacks shut.
		var pincer := _pivot(body, "", Vector3(s * 0.33, -0.05, 0.8))
		rig.pose_part("pincer_" + ("r" if s > 0 else "l"), pincer)
		_mi(pincer, _cyl(0.0, 0.12, 0.55, 5), hull, Vector3(s * 0.02, 0.0, 0.25), Vector3(80, s * -20.0, 0))
		var finger := _pivot(pincer, "", Vector3(s * 0.08, 0.03, 0.05))
		rig.pose_part("finger_" + ("r" if s > 0 else "l"), finger)
		_mi(finger, _cyl(0.0, 0.07, 0.42, 5), hull, Vector3(s * -0.04, 0.02, 0.2), Vector3(80, s * 15.0, 0))
	# Crystal shards.
	var crystal := DarkRelay.glow_mat(nc.lightened(0.15), 2.6)
	var shards := [Vector3(0, 0.3, -0.1), Vector3(-0.3, 0.22, 0.1), Vector3(0.28, 0.24, -0.3), Vector3(0.05, 0.22, 0.3)]
	if leader:
		shards.append_array([Vector3(-0.25, 0.2, -0.45), Vector3(0.35, 0.18, 0.2), Vector3(0, 0.26, -0.55)])
	for i in shards.size():
		var h := 0.5 + 0.2 * float(i % 3) + (0.25 if leader else 0.0)
		var tilt := Vector3(-20 + 12 * (i % 4), 30 * i, 18 * (1 - i % 3))
		_mi(body, _cyl(0.0, 0.11, h, 4), crystal, shards[i] + Vector3(0, h * 0.4, 0), tilt)
	var core := _mi(body, _sph(0.2), DarkRelay.glow_mat(nc, 2.0), Vector3(0, 0.2, -0.1))
	core.name = "Core"
	# Loose parts of the sculpted body, for the animations: three lapped back
	# plates hinged at their front edges (x tips one up and shows the glow
	# under it), the tail, the feelers and the mouth hooks. Last on purpose:
	# the parts above keep their places in the tree.
	for i in 3:
		rig.pose_part("plate_%d" % i, _pivot(body, "", [Vector3(0, 0.24, 0.3), Vector3(0, 0.26, 0.0), Vector3(0, 0.2, -0.3)][i]))
	rig.pose_part("tail", _pivot(body, "", Vector3(0, 0.02, -0.64)))
	for s in [-1.0, 1.0]:
		var side := "r" if s > 0 else "l"
		rig.pose_part("antenna_" + side, _pivot(body, "", Vector3(s * 0.2, 0.14, 0.8)))
		rig.pose_part("mandible_" + side, _pivot(body, "", Vector3(s * 0.1, -0.09, 0.86)))
	return rig


## Minor B: a floating bell-shaped jelly with a lit core and trailing tendrils.
static func _drift_jelly(leader: bool) -> Node3D:
	var rig := Rig.new()
	var nc := DarkRelay.NEBULA
	var body := _pivot(rig, "Body", Vector3(0, 1.3, 0))
	rig.anim(body, "bob", 0.15, 1.6)
	var shell := _hull(WILD_HULL, nc, 0.04, 2.4)
	shell.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell.albedo_color = Color(WILD_HULL.lightened(0.15), 0.68)
	# Bell: a squashed dome over a lit core.
	_mi(body, _sph(0.75, true), shell, Vector3(0, 0, 0), Vector3.ZERO, Vector3(1, 0.85, 1))
	_mi(body, _torus(0.62, 0.78), _hull(WILD_HULL, nc, 0.03, 2.0), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	var core := _mi(body, _sph(0.3), DarkRelay.glow_mat(nc.lightened(0.3), 3.5), Vector3(0, 0.25, 0))
	core.name = "Core"
	rig.anim(core, "pulse", 0.12, 3.0)
	var eye := _pivot(body, "Eye", Vector3(0, 0.25, 0.66))
	for s in [-1.0, 1.0]:
		_mi(eye, _sph(0.06), DarkRelay.glow_mat(DarkRelay.SIGNAL, 3.0), Vector3(s * 0.16, 0, 0))
	# Tendrils, each made of two swaying segments.
	var n := 8 if leader else 6
	var tendril := DarkRelay.glow_mat(nc, 1.6)
	for i in n:
		var a := TAU * i / n
		# MonsterAnim moves them: drifting, trailing behind, curling in and
		# lashing out.
		var root := _pivot(body, "", Vector3(cos(a) * 0.5, -0.05, sin(a) * 0.5))
		root.rotation.y = -a
		rig.pose_part("tendril%d" % i, root)
		_mi(root, _cyl(0.035, 0.05, 0.55, 5), tendril, Vector3(0, -0.27, 0))
		var tip := _pivot(root, "", Vector3(0, -0.55, 0))
		rig.pose_part("tip%d" % i, tip)
		_mi(tip, _cyl(0.0, 0.035, 0.45, 5), tendril, Vector3(0, -0.22, 0))
	if leader:
		var halo := _pivot(body, "Halo", Vector3(0, 0.75, 0))
		_mi(halo, _torus(0.45, 0.52), DarkRelay.glow_mat(nc.lightened(0.35), 2.5))
		for i in 4:
			var a := TAU * i / 4.0
			_mi(halo, _cyl(0.0, 0.06, 0.25, 4), DarkRelay.glow_mat(nc.lightened(0.35), 2.5), Vector3(cos(a) * 0.48, 0.1, sin(a) * 0.48))
		rig.anim(halo, "spin", 0.0, 0.8)
	# Loose parts of the sculpted mesh, for MonsterAnim to pose: the scalloped
	# skirt under the bell's edge and the frilled arms round its mouth.
	# Keep them last, so no pivot above changes its place in the tree. The
	# arms are bare pivots: only the sculpted mesh draws them.
	var flesh := ArtDirection.trim_mat(JELLY_FLESH)
	flesh.metallic = 0.05
	flesh.roughness = 0.6
	var skirt := _pivot(body, "Skirt", Vector3.ZERO)
	rig.pose_part("skirt", skirt)
	_mi(skirt, _torus(0.66, 0.74), flesh, Vector3(0, -0.04, 0))
	for i in 3:
		var a := TAU * (i + 0.25) / 3.0
		var arm := _pivot(body, "", Vector3(cos(a) * 0.13, -0.08, sin(a) * 0.13))
		arm.rotation.y = -a
		rig.pose_part("arm%d" % i, arm)
		var end := _pivot(arm, "", Vector3(0, -0.34, 0))
		rig.pose_part("armtip%d" % i, end)
	return rig


## Minor C: a feral derelict hound robot with a single cracked visor.
static func _scrap_hound(leader: bool) -> Node3D:
	var rig := Rig.new()
	var nc := DarkRelay.NEBULA
	var body := _pivot(rig, "Body", Vector3(0, 0.8, 0))
	rig.anim(body, "bob", 0.04, 3.2)
	var hull := _hull(WILD_HULL, nc, 0.04, 2.2)
	var dark := _hull(DarkRelay.HULL, nc, 0.035, 1.8)
	# Torso, hunched toward the head.
	_mi(body, _box(0.6, 0.5, 1.2), hull, Vector3.ZERO, Vector3(-8, 0, 0))
	_mi(body, _box(0.5, 0.2, 0.9), dark, Vector3(0, 0.3, -0.05), Vector3(-8, 0, 0))
	# Spine fins of scrap plate.
	for i in 3:
		_mi(body, _box(0.06, 0.22 - i * 0.04, 0.22), DarkRelay.glow_mat(nc, 1.8), Vector3(0, 0.48, 0.25 - i * 0.3), Vector3(-8, 0, 0))
	# Head with a jaw and a visor.
	var head := _pivot(body, "Head", Vector3(0, 0.18, 0.72))
	rig.anim(head, "sway", 0.15, 1.3)
	_mi(head, _box(0.45, 0.35, 0.5), hull, Vector3(0, 0, 0.15))
	# Jaw hinged at the back of the head: it gapes on the wind-up and bites shut.
	var jaw := _pivot(head, "Jaw", Vector3(0, -0.17, -0.05))
	rig.pose_part("jaw", jaw)
	_mi(jaw, _box(0.38, 0.12, 0.45), dark, Vector3(0, -0.07, 0.27), Vector3(12, 0, 0))
	for s in [-1.0, 1.0]:
		_mi(jaw, _cyl(0.0, 0.035, 0.1, 4), _hull(Color("C9C2B0")), Vector3(s * 0.12, 0.02, 0.43))
	var eye := _mi(head, _box(0.36, 0.08, 0.04), DarkRelay.glow_mat(nc.lightened(0.45), 4.0), Vector3(0, 0.04, 0.41))
	eye.name = "Eye"
	for s in [-1.0, 1.0]:
		_mi(head, _cyl(0.0, 0.06, 0.3, 4), dark, Vector3(s * 0.16, 0.28, 0.0), Vector3(-30, 0, s * -15.0))
	# Legs.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var key := ("f" if sz > 0 else "b") + ("r" if sx > 0 else "l")
			var leg := _pivot(body, "", Vector3(sx * 0.3, -0.15, sz * 0.45))
			rig.pose_part("leg_" + key, leg)
			_mi(leg, _box(0.14, 0.4, 0.14), dark, Vector3(0, -0.15, sz * 0.05), Vector3(sz * -15.0, 0, 0))
			var knee := _pivot(leg, "", Vector3(0, -0.32, sz * 0.03))
			rig.pose_part("knee_" + key, knee)
			_mi(knee, _box(0.11, 0.38, 0.11), dark, Vector3(0, -0.18, sz * -0.05), Vector3(sz * 15.0, 0, 0))
	# Tail antenna with a lit tip.
	var tail := _pivot(body, "", Vector3(0, 0.2, -0.62))
	_mi(tail, _cyl(0.02, 0.04, 0.6, 4), dark, Vector3(0, 0.25, -0.12), Vector3(-25, 0, 0))
	_mi(tail, _sph(0.06), DarkRelay.glow_mat(nc.lightened(0.4), 3.5), Vector3(0, 0.53, -0.25))
	rig.anim(tail, "sway", 0.3, 2.5)
	if leader:
		for s in [-1.0, 1.0]:
			_mi(body, _box(0.22, 0.32, 0.5), hull, Vector3(s * 0.38, 0.25, 0.35), Vector3(-10, 0, s * -25.0))
			_mi(body, _cyl(0.0, 0.07, 0.35, 4), DarkRelay.glow_mat(nc.lightened(0.2), 2.4), Vector3(s * 0.45, 0.5, 0.35), Vector3(0, 0, s * -30.0))
	# Pivots for the sculpted pieces that move on their own. They come last, so
	# the parts above keep their places in the model.
	rig.pose_part("tail", tail)
	var tip := _pivot(tail, "", Vector3(0, 0.27, -0.125))
	rig.pose_part("tail_tip", tip)
	for key in ["fl", "fr", "bl", "br"]:
		rig.pose_part("paw_" + key, _pivot(rig.parts["knee_" + key], "", Vector3(0, -0.26, 0.0)))
	for s in [-1.0, 1.0]:
		rig.pose_part("ear_r" if s > 0 else "ear_l", _pivot(head, "", Vector3(s * 0.14, 0.14, -0.06)))
	# Three spine fins that can bristle, front to back.
	for i in 3:
		rig.pose_part("hackle%d" % i, _pivot(body, "", Vector3(0, 0.27 - i * 0.03, 0.27 - i * 0.29)))
	# The snapped chain hanging from its collar.
	rig.pose_part("chain", _pivot(body, "", Vector3(0, -0.08, 0.66)))
	return rig


## Major: the hollow warden, a hulking horned beetle-golem grown over with
## nebula crystal, with a pulsing core behind its chest plates.
static func _hollow_warden() -> Node3D:
	var rig := Rig.new()
	var nc := DarkRelay.NEBULA
	var body := _pivot(rig, "Body", Vector3(0, 1.0, 0))
	rig.anim(body, "bob", 0.04, 1.4)
	var hull := _hull(WILD_HULL, nc, 0.05, 2.4)
	var dark := _hull(DarkRelay.HULL, nc, 0.04, 2.0)
	var crystal := DarkRelay.glow_mat(nc.lightened(0.2), 2.6)
	# Domed shell split in two halves, with a lit seam down the middle.
	for s in [-1.0, 1.0]:
		_mi(body, _sph(0.75, true), hull, Vector3(s * 0.32, 0.12, -0.15), Vector3(0, 0, s * -10.0), Vector3(0.75, 1.0, 1.35))
	_mi(body, _box(0.06, 0.7, 1.9), DarkRelay.glow_mat(nc, 2.0), Vector3(0, 0.45, -0.15))
	_mi(body, _sph(0.7), dark, Vector3(0, 0.0, 0.0), Vector3.ZERO, Vector3(1.2, 0.6, 1.3))
	# Head, horns and mandibles.
	var head := _pivot(body, "Head", Vector3(0, 0.15, 0.95))
	rig.anim(head, "sway", 0.1, 0.9)
	_mi(head, _sph(0.4), hull, Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 0.8, 1.0))
	_mi(head, _cyl(0.0, 0.14, 1.1, 6), dark, Vector3(0, 0.4, 0.3), Vector3(55, 0, 0))
	_mi(head, _cyl(0.0, 0.05, 0.25, 4), crystal, Vector3(0, 0.78, 0.73), Vector3(55, 0, 0))
	for s in [-1.0, 1.0]:
		_mi(head, _cyl(0.0, 0.1, 0.7, 5), dark, Vector3(s * 0.32, 0.2, 0.25), Vector3(40, 0, s * -45.0))
		# Mandibles hinge at the jaw line: they spread wide and scissor shut.
		var mandible := _pivot(head, "", Vector3(s * 0.22, -0.2, 0.25))
		rig.pose_part("mandible_" + ("r" if s > 0 else "l"), mandible)
		_mi(mandible, _cyl(0.0, 0.07, 0.45, 5), hull, Vector3(s * -0.02, -0.02, 0.17), Vector3(95, s * -25.0, 0))
	var eye := _pivot(head, "Eye", Vector3(0, 0.05, 0.38))
	for s in [-1.0, 1.0]:
		_mi(eye, _sph(0.07), DarkRelay.glow_mat(DarkRelay.SIGNAL, 4.0), Vector3(s * 0.17, 0, 0))
	# Chest core between the front plates.
	var core := _mi(body, _sph(0.26), DarkRelay.glow_mat(nc.lightened(0.35), 4.0), Vector3(0, 0.05, 0.62))
	core.name = "Core"
	rig.anim(core, "pulse", 0.15, 2.0)
	for s in [-1.0, 1.0]:
		_mi(body, _box(0.38, 0.6, 0.12), dark, Vector3(s * 0.28, 0.05, 0.72), Vector3(-10, s * 25.0, 0))
	# Crystal growths on the shell.
	var spots := [Vector3(-0.45, 0.75, -0.3), Vector3(0.5, 0.7, 0.0), Vector3(0.35, 0.65, -0.65),
		Vector3(-0.3, 0.6, -0.85), Vector3(-0.55, 0.55, 0.25), Vector3(0.15, 0.8, -0.45)]
	for i in spots.size():
		var h := 0.45 + 0.15 * (i % 3)
		_mi(body, _cyl(0.0, 0.12, h, 4), crystal, spots[i] + Vector3(0, h * 0.35, 0), Vector3(-15 + 10 * (i % 3), 40 * i, signf(spots[i].x) * -25.0))
	# Four thick legs.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var key := ("f" if sz > 0 else "b") + ("r" if sx > 0 else "l")
			var leg := _pivot(body, "", Vector3(sx * 0.7, -0.2, sz * 0.5))
			rig.pose_part("leg_" + key, leg)
			_mi(leg, _box(0.3, 0.5, 0.3), dark, Vector3(sx * 0.12, -0.1, 0), Vector3(0, 0, sx * 30.0))
			var knee := _pivot(leg, "", Vector3(sx * 0.25, -0.3, 0))
			rig.pose_part("knee_" + key, knee)
			_mi(knee, _cyl(0.16, 0.22, 0.55, 6), hull, Vector3(0, -0.22, 0))
	# Pivots of the sculpted mesh's loose parts, for the animations: wing
	# cases that swing open off the crystal bed, tail, jaw, feelers, feet and
	# the salvaged chain. After every older part: their order is the mesh's.
	for s in [-1.0, 1.0]:
		var side := "r" if s > 0 else "l"
		var case := _pivot(body, "", Vector3(s * 0.2, 0.42, 0.5))
		rig.pose_part("case_" + side, case)
		rig.pose_part("antenna_" + side, _pivot(head, "", Vector3(s * 0.27, 0.08, 0.27)))
		if s < 0:
			rig.pose_part("chain", _pivot(case, "", Vector3(-0.69, -0.42, -0.62)))
	rig.pose_part("tail", _pivot(body, "", Vector3(0, 0.0, -0.8)))
	rig.pose_part("jaw", _pivot(head, "", Vector3(0, -0.16, 0.1)))
	for key in ["fl", "fr", "bl", "br"]:
		rig.pose_part("foot_" + key, _pivot(rig.parts["knee_" + key], "", Vector3(0, -0.4, 0)))
	return rig


# ------------------------------------------------------------------ objectives

## The Salvage Hauler: a big armored war drone. A dark wedge-plated hull
## with a single hot sensor eye and a fang-like visor, four ducted rotors on
## swept arms, two heavy clamp arms slung under its nose (they crash down in
## its slam) and a glowing salvage pod under its tail. `accent` lights its
## rims and rotors (LOOT gold for the neutral one, the team color for a
## captured one); `eye` is its sensor (a menacing red unless given).
## HaulerAnim (visuals/hauler_anim.gd) poses its wind-up and slam.
static func salvage_hauler(accent: Color, eye := Color("FF4A3D")) -> Node3D:
	var rig := Rig.new()
	var body := _pivot(rig, "Body", Vector3(0, 1.45, 0))
	var hull := _hull(DarkRelay.HULL.darkened(0.25), accent, 0.05, 2.2)
	var plate := _hull(DarkRelay.HULL_EDGE.darkened(0.1), accent, 0.04, 1.6)
	var dark := _hull(DarkRelay.VOID.lightened(0.04), eye, 0.03, 1.4)
	var eye_glow := DarkRelay.glow_mat(eye, 5.0)
	# Hull: a flattened core with a raised spine and angled armor plates.
	_mi(body, _sph(1.0), hull, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.42, 1.2))
	_mi(body, _box(0.22, 0.28, 1.7), plate, Vector3(0, 0.36, -0.1))
	for side in [-1, 1]:
		_mi(body, _box(0.62, 0.1, 1.15), plate, Vector3(side * 0.42, 0.3, 0.05), Vector3(0, 0, side * -16.0))
		_mi(body, _box(0.12, 0.3, 0.9), dark, Vector3(side * 0.88, -0.02, 0.0), Vector3(0, side * 8.0, 0))
	# Face: an armored visor with fangs and one big sensor eye.
	var face := _pivot(body, "Head", Vector3(0, 0.02, 1.05))
	_mi(face, _box(0.95, 0.34, 0.32), dark, Vector3.ZERO, Vector3(-12, 0, 0))
	for i in 5:
		var fx := (i - 2) * 0.18
		_mi(face, _cyl(0.0, 0.05, 0.22 - absf(i - 2) * 0.03, 4), plate, Vector3(fx, -0.24, 0.12), Vector3(180, 0, 0))
	var eye_node := _pivot(face, "Eye", Vector3(0, 0.04, 0.17))
	_mi(eye_node, _sph(0.17), eye_glow)
	_mi(eye_node, _torus(0.17, 0.23), dark, Vector3(0, 0, 0.02), Vector3(90, 0, 0))
	for side in [-1, 1]:
		_mi(face, _box(0.22, 0.04, 0.05), DarkRelay.glow_mat(eye, 3.0), Vector3(side * 0.32, 0.1, 0.17), Vector3(0, 0, side * -18.0))
	# Four ducted rotors on swept arms.
	for corner in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var tip := Vector3(corner.x * 1.2, 0.12, corner.y * 0.95)
		var mid := tip * 0.55
		_mi(body, _box(0.16, 0.12, tip.length() * 0.95), plate, mid, Vector3(0, rad_to_deg(atan2(tip.x, tip.z)), 0))
		var duct := _pivot(body, "", tip)
		_mi(duct, _torus(0.36, 0.46), hull)
		_mi(duct, _torus(0.42, 0.45), DarkRelay.glow_mat(accent, 2.2), Vector3(0, -0.04, 0))
		var rotor := _pivot(duct, "", Vector3(0, 0.02, 0))
		for b in 3:
			_mi(rotor, _box(0.68, 0.025, 0.09), dark, Vector3.ZERO, Vector3(0, b * 60.0, 0))
		_mi(rotor, _cyl(0.07, 0.07, 0.08, 8), plate)
		rig.anim(rotor, "spin", 0.0, 14.0 * (1.0 if corner.x * corner.y > 0 else -1.0))
		_thruster(duct, accent, Vector3(0, -0.1, 0), 0.3)
	# Clamp arms under the nose: a heavy strut and a three-pronged claw.
	for side in [-1, 1]:
		var arm := _pivot(body, "", Vector3(side * 0.42, -0.25, 0.55))
		_mi(arm, _box(0.18, 0.62, 0.2), plate, Vector3(0, -0.28, 0.08), Vector3(18, 0, 0))
		_mi(arm, _sph(0.13), hull, Vector3(0, -0.02, 0))
		var claw := _pivot(arm, "", Vector3(0, -0.6, 0.18))
		_mi(claw, _box(0.26, 0.12, 0.24), hull)
		for prong in [-1, 0, 1]:
			_mi(claw, _cyl(0.0, 0.05, 0.32, 4), dark, Vector3(prong * 0.09, -0.18, 0.06 + absf(prong) * -0.04), Vector3(170, 0, prong * 10.0))
		rig.anim(arm, "sway_x", 0.06, 1.3, 0.0 if side > 0 else 1.2)
		rig.pose_part("arm_l" if side < 0 else "arm_r", arm)
	# The salvage pod slung under the tail, and a belly thruster.
	_mi(body, _box(0.55, 0.32, 0.55), _hull(Color("6E5530"), LOOT, 0.06, 2.0), Vector3(0, -0.35, -0.55))
	_mi(body, _box(0.4, 0.05, 0.05), DarkRelay.glow_mat(LOOT, 2.5), Vector3(0, -0.35, -0.27))
	_thruster(body, accent, Vector3(0, -0.42, 0.15), 0.32)
	# Sensor fins at the back.
	for side in [-1, 1]:
		_mi(body, _cyl(0.0, 0.07, 0.5, 4), plate, Vector3(side * 0.22, 0.42, -0.95), Vector3(-60, 0, side * 15.0))
	rig.anim(body, "bob", 0.08, 1.4)
	rig.anim(eye_node, "pulse", 0.08, 2.2)
	# Loose parts of the sculpted mesh, for HaulerAnim to pose. Last on
	# purpose: the parts above keep their places in the tree. At rest every
	# one of these is at zero rotation.
	var ducts := [body.get_child(8), body.get_child(10), body.get_child(12), body.get_child(14)]
	for i in 4:
		rig.pose_part(["duct_fl", "duct_fr", "duct_bl", "duct_br"][i], ducts[i])
	var jaw := _pivot(face, "", Vector3(0, -0.14, -0.06))
	rig.pose_part("jaw", jaw)
	# Small details take this paint, which has no ink outline.
	var bare := ArtDirection.trim_mat(Color.WHITE)
	bare.metallic = 0.05
	bare.roughness = 0.6
	_mi(jaw, _box(0.5, 0.06, 0.3), bare, Vector3(0, -0.1, 0.15))
	# The eye's shutters turn on x round the lens: up opens the top one.
	rig.pose_part("lid_top", _pivot(face, "", eye_node.position))
	rig.pose_part("lid_bottom", _pivot(face, "", eye_node.position))
	for side in [-1, 1]:
		var key := "l" if side < 0 else "r"
		var claw: Node3D = rig.parts["arm_" + key].get_child(2)
		rig.pose_part("claw_" + key, claw)
		# Two talons in front and a thumb behind, hinged where they meet the palm.
		for i in 3:
			rig.pose_part("talon_%s%d" % [key, i], _pivot(claw, "", [Vector3(-0.1, -0.07, 0.07), Vector3(0.1, -0.07, 0.07), Vector3(0, -0.07, -0.1)][i]))
		rig.pose_part("vent_" + key, _pivot(body, "", Vector3(side * 0.47, 0.44, -0.2)))
		rig.pose_part("fin_" + key, _pivot(body, "", Vector3(side * 0.3, 0.2, -0.84)))
	rig.pose_part("pod", _pivot(body, "", Vector3(0, -0.17, -0.55)))
	rig.pose_part("hook", _pivot(body, "", Vector3(0, 0.0, -1.1)))
	rig.pose_part("antenna", _pivot(body, "", Vector3(-0.3, 0.4, -0.68)))
	var anim := HaulerAnim.new()
	anim.model_id = "salvage_hauler"
	rig.add_child(anim)
	NpcLook.restyle(rig, NpcLook.SALVAGE, accent)
	NpcSculpt.apply(rig, "salvage_hauler", NpcLook.SALVAGE)
	return rig


static func salvage_drone(is_last := false) -> Node3D:
	var key := [&"drone", is_last]
	var rig := _instance(key)
	var accent := LOOT if is_last else DarkRelay.NEBULA.lightened(0.25)
	if rig == null:
		rig = _drone(is_last, accent)
		NpcLook.restyle(rig, NpcLook.SALVAGE, accent)
		NpcSculpt.apply(rig, "salvage_drone_last" if is_last else "salvage_drone", NpcLook.SALVAGE)
		_remember(key, rig)
	NpcFx.add_idle(rig, "salvage_last" if is_last else "salvage", accent)
	return rig


static func _drone(is_last: bool, accent: Color) -> Rig:
	var rig := Rig.new()
	var body := _pivot(rig, "Body", Vector3(0, 1.6, 0))
	rig.anim(body, "bob", 0.12, 1.2)
	var hull := _hull(DarkRelay.HULL.lerp(Color("3A2E22"), 0.35), accent, 0.04, 2.0)
	var dark := _hull(DarkRelay.HULL, accent, 0.03, 1.6)
	# Hex hull with a darker band and armor cap.
	_mi(body, _cyl(0.8, 0.9, 0.7, 6), hull)
	_mi(body, _cyl(0.5, 0.78, 0.3, 6), dark, Vector3(0, 0.5, 0))
	_mi(body, _cyl(0.9, 0.7, 0.25, 6), dark, Vector3(0, -0.47, 0))
	# Floodlight eye.
	var eye := _mi(body, _cyl(0.17, 0.2, 0.15, 10), DarkRelay.glow_mat(accent, 3.5), Vector3(0, 0.05, 0.88), Vector3(90, 0, 0))
	eye.name = "Eye"
	# Rotor ring above.
	var rotor := _pivot(body, "Rotor", Vector3(0, 0.75, 0))
	_mi(rotor, _torus(0.95, 1.05), dark)
	for i in 3:
		_mi(rotor, _box(2.0, 0.04, 0.12), dark, Vector3.ZERO, Vector3(0, 60 * i, 0))
	rig.anim(rotor, "spin", 0.0, 6.0)
	# Four clamp arms, each with a joint and two claws.
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var arm := _pivot(body, "", Vector3(cos(a) * 0.82, -0.1, sin(a) * 0.82))
		arm.rotation.y = -a
		_mi(arm, _box(0.55, 0.13, 0.13), dark, Vector3(0.25, -0.08, 0), Vector3(0, 0, -25))
		_mi(arm, _sph(0.1), DarkRelay.glow_mat(accent, 2.0), Vector3(0.5, -0.2, 0))
		_mi(arm, _box(0.12, 0.5, 0.12), hull, Vector3(0.55, -0.45, 0), Vector3(0, 0, 10))
		for s in [-1.0, 1.0]:
			_mi(arm, _box(0.06, 0.25, 0.06), dark, Vector3(0.6, -0.77, s * 0.07), Vector3(s * 20.0, 0, 0))
		rig.anim(arm, "sway_z", 0.08, 1.5, i * 1.7)
	# Cargo: scrap for the decoys, a gold crate for the payout.
	if is_last:
		var crate := _mi(body, _box(0.6, 0.45, 0.6), _hull(Color("2A2416"), LOOT, 0.04, 3.0), Vector3(0, -0.9, 0))
		_mi(crate, _box(0.62, 0.08, 0.62), DarkRelay.glow_mat(LOOT, 3.0))
		var core := _mi(body, _sph(0.14), DarkRelay.glow_mat(LOOT, 5.0), Vector3(0, 1.0, 0))
		core.name = "Core"
		rig.anim(core, "pulse", 0.3, 4.0)
		_mi(body, _cyl(0.025, 0.025, 0.4, 4), dark, Vector3(0, 0.8, 0))
	else:
		_mi(body, _box(0.45, 0.3, 0.4), hull, Vector3(0.05, -0.8, 0.05), Vector3(10, 25, -8))
		_mi(body, _box(0.25, 0.25, 0.3), dark, Vector3(-0.2, -0.85, -0.15), Vector3(-15, -10, 20))
	_thruster(body, accent, Vector3(0, -0.62, 0), 0.4)
	# Loose parts of the sculpted mesh, for the animations. Last on purpose:
	# the parts above keep their places in the tree.
	rig.pose_part("body", body)
	rig.pose_part("rotor", rotor)
	for i in 4:
		# Forearm and pincer, hinged at the lit knuckle.
		var arm: Node3D = body.get_child(5 + i)
		rig.pose_part("arm%d" % i, arm)
		rig.pose_part("fore%d" % i, _pivot(arm, "", Vector3(0.5, -0.2, 0)))
	# The hood over the floodlight and the load slung underneath.
	rig.pose_part("hood", _pivot(body, "", Vector3(0, 0.27, 0.8)))
	rig.pose_part("cargo", _pivot(body, "", Vector3(0, -0.62, 0)))
	rig.add_child(SalvageDroneAnim.new())
	return rig


## The Relay Gate: a tall ring portal on two pylons over a hex dais, with a
## swirling field inside. About 6 m wide at scale 1, facing +Z.
static func relay_gate() -> Node3D:
	var rig := Rig.new()
	var hull := _hull(DarkRelay.HULL, RELAY, 0.05, 2.0)
	var dark := _hull(DarkRelay.VOID.lightened(0.06), RELAY, 0.04, 1.6)
	var body := _pivot(rig, "Body", Vector3.ZERO)
	# Dais.
	_mi(body, _cyl(3.2, 3.5, 0.35, 6), dark, Vector3(0, 0.17, 0))
	_mi(body, _cyl(2.6, 2.9, 0.2, 6), hull, Vector3(0, 0.45, 0))
	_mi(body, _torus(2.75, 2.85), DarkRelay.glow_mat(RELAY, 2.0), Vector3(0, 0.56, 0))
	# Pylons.
	for s in [-1.0, 1.0]:
		_mi(body, _box(0.7, 3.4, 0.9), hull, Vector3(s * 2.55, 2.1, 0), Vector3(0, 0, s * 6.0))
		_mi(body, _box(0.12, 2.8, 0.12), DarkRelay.glow_mat(RELAY, 2.2), Vector3(s * 2.25, 2.1, 0.46), Vector3(0, 0, s * 6.0))
		_mi(body, _cyl(0.0, 0.35, 1.0, 4), dark, Vector3(s * 2.75, 4.2, 0), Vector3(0, 45, s * -12.0))
	# Ring, standing upright and facing +Z, studded with emitters.
	var ring := _pivot(body, "Ring", Vector3(0, 3.1, 0))
	_mi(ring, _torus(2.05, 2.5), hull, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.6, 1))
	_mi(ring, _torus(1.95, 2.05), DarkRelay.glow_mat(RELAY, 3.0), Vector3(0, 0, 0), Vector3(90, 0, 0))
	for i in 8:
		var a := TAU * i / 8.0
		_mi(ring, _box(0.3, 0.55, 0.4), dark, Vector3(cos(a) * 2.3, sin(a) * 2.3, 0), Vector3(0, 0, rad_to_deg(a)))
		_mi(ring, _box(0.12, 0.2, 0.42), DarkRelay.glow_mat(RELAY, 3.0), Vector3(cos(a) * 2.05, sin(a) * 2.05, 0), Vector3(0, 0, rad_to_deg(a)))
	# The field: layered translucent discs turning at different speeds.
	var field := _pivot(ring, "Core", Vector3.ZERO)
	field.rotation_degrees.x = 90
	var colors := [DarkRelay.NEBULA, RELAY, DarkRelay.SIGNAL]
	for i in 3:
		var disc := _pivot(field, "", Vector3(0, (i - 1) * 0.05, 0))
		var m := DarkRelay.glow_mat(colors[i], 1.4 + i * 0.6)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(colors[i], 0.32 - i * 0.07)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mi(disc, _cyl(1.95 - i * 0.55, 1.95 - i * 0.55, 0.02, 5 + i * 2), m)
		rig.anim(disc, "spin", 0.0, (0.6 + i * 0.5) * (1.0 if i % 2 == 0 else -1.0))
	var heart := _mi(field, _sph(0.3), DarkRelay.glow_mat(DarkRelay.SIGNAL, 5.0))
	rig.anim(heart, "pulse", 0.25, 2.5)
	# Pivots for the animations: the toothed dial inside the ring (turns on
	# its own Z) and the two spires hovering over the pylons. Keep them last.
	rig.parts["dial"] = _pivot(ring, "Dial", Vector3.ZERO)
	for s in [1.0, -1.0]:
		var spire := _pivot(body, "SpireL" if s > 0.0 else "SpireR", Vector3(s * 2.36, 3.98, 0))
		spire.rotation_degrees.z = s * 6.0
		rig.parts["spire_l" if s > 0.0 else "spire_r"] = spire
	NpcFx.add_idle(rig, "relay_gate", RELAY)
	NpcLook.restyle(rig, NpcLook.RELAY_GATE, RELAY)
	NpcSculpt.apply(rig, "relay_gate", NpcLook.RELAY_GATE)
	# The mesh tools read the plain parts, so the set's fingerprint matches.
	if NpcSculpt.enabled:
		_gate_field(field)
	ObjectiveAnim.attach(rig, "relay_gate")
	return rig


## Draws the Relay Gate's field as one smooth swirl (fx_gate_field shader) in
## place of the flat rig discs. Runs after the sculpt swap, which matches the
## rig by its original parts.
static func _gate_field(field: Node3D) -> void:
	var first := true
	for disc in field.get_children():
		if disc is MeshInstance3D:
			continue   # The bright heart stays.
		for mi in disc.find_children("*", "MeshInstance3D", true, false):
			mi.visible = false
			if not first:
				continue
			first = false
			var plane := PlaneMesh.new()
			plane.size = Vector2.ONE * 3.94
			var mat := ShaderMaterial.new()
			mat.shader = GATE_FIELD
			mat.set_shader_parameter("deep", DarkRelay.NEBULA)
			mat.set_shader_parameter("mid", RELAY)
			mat.set_shader_parameter("hot", DarkRelay.SIGNAL)
			mi.mesh = plane
			mi.material_override = mat
			mi.visible = true


## The Relay beast: a huge manta-like void leviathan that drifts above its
## arena, with bioluminescent spots and a long segmented tail. Built for
## radius 1.0 like other units (about 5 m wingtip to wingtip at scale 1).
static func relay_beast() -> Node3D:
	var rig := Rig.new()
	var nc := DarkRelay.NEBULA
	var glow := RELAY.lerp(nc, 0.35)
	var body := _pivot(rig, "Body", Vector3(0, 2.2, 0))
	rig.anim(body, "bob", 0.25, 0.8)
	var hull := _hull(WILD_HULL.darkened(0.2), glow, 0.05, 2.2)
	var dark := _hull(DarkRelay.VOID.lightened(0.05), glow, 0.04, 1.8)
	# Central body and a ridged back.
	_mi(body, _sph(1.0), hull, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.45, 1.5))
	_mi(body, _box(0.18, 0.35, 2.2), dark, Vector3(0, 0.38, -0.1))
	# Wings: a swept, flapping slab on each side, thinning to the tip.
	for s in [-1.0, 1.0]:
		var wing := _pivot(body, "", Vector3(s * 0.7, 0, 0))
		_mi(wing, _sph(1.0), hull, Vector3(s * 0.95, 0, -0.2), Vector3(0, s * 20.0, 0), Vector3(1.3, 0.12, 0.75))
		_mi(wing, _cyl(0.0, 0.18, 1.1, 4), dark, Vector3(s * 2.2, 0, -0.75), Vector3(90, 0, s * -55.0))
		for i in 4:
			_mi(wing, _sph(0.07), DarkRelay.glow_mat(glow, 3.0), Vector3(s * (0.5 + i * 0.45), 0.1, -0.1 - i * 0.12))
		rig.anim(wing, "sway_z", 0.18 * s, 0.8)
		rig.pose_part("wing_l" if s < 0 else "wing_r", wing)
	# Head with a mouth slit, eyes and two sensory horns.
	var head := _pivot(body, "Head", Vector3(0, 0.05, 1.35))
	rig.pose_part("head", head)
	_mi(head, _sph(0.55), hull, Vector3.ZERO, Vector3.ZERO, Vector3(1.3, 0.55, 0.9))
	_mi(head, _box(0.8, 0.05, 0.1), DarkRelay.glow_mat(glow, 3.0), Vector3(0, -0.1, 0.45))
	var eye := _pivot(head, "Eye", Vector3(0, 0.12, 0.38))
	for s in [-1.0, 1.0]:
		_mi(eye, _sph(0.1), DarkRelay.glow_mat(DarkRelay.SIGNAL, 5.0), Vector3(s * 0.4, 0, 0))
		_mi(head, _cyl(0.0, 0.08, 0.9, 5), dark, Vector3(s * 0.55, 0.0, 0.55), Vector3(80, s * -20.0, 0))
	var core := _mi(body, _sph(0.3), DarkRelay.glow_mat(glow, 3.5), Vector3(0, 0.3, 0.5))
	core.name = "Core"
	rig.anim(core, "pulse", 0.15, 1.2)
	# Tail: a chain of shrinking segments, each swaying a little after the last.
	var parent: Node3D = body
	var off := Vector3(0, 0, -1.35)
	for i in 7:
		var seg := _pivot(parent, "", off)
		var r := 0.38 * (1.0 - i * 0.12)
		_mi(seg, _sph(r), hull, Vector3(0, 0, -r * 0.6), Vector3.ZERO, Vector3(1.0, 0.7, 1.3))
		_mi(seg, _sph(r * 0.25), DarkRelay.glow_mat(glow, 3.0), Vector3(0, r * 0.55, -r * 0.6))
		rig.anim(seg, "sway", 0.14, 1.1, i * 0.6)
		rig.pose_part("tail%d" % i, seg)
		parent = seg
		off = Vector3(0, 0, -r * 1.4)
	_mi(parent, _cyl(0.0, 0.15, 0.7, 4), dark, Vector3(0, 0, -0.5), Vector3(-90, 0, 0), Vector3(2.2, 1, 0.3))
	# Loose parts of the sculpted body, for the animations: the outer half of
	# each wing (hinged across the wing, so rotation.z folds it), the jaw, the
	# horn lobes beside the mouth, the gill combs, three spine plates that tip
	# up at their front edges over the glow, and the two tail blades. Last on
	# purpose: the parts above keep their places in the tree.
	rig.pose_part("jaw", _pivot(head, "", Vector3(0, -0.08, -0.2)))
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0 else "r"
		rig.pose_part("wingtip_" + side, _pivot(rig.parts["wing_" + side], "", Vector3(s * 1.45, -0.066, -0.4)))
		rig.pose_part("lobe_" + side, _pivot(head, "", Vector3(s * 0.5, -0.03, 0.36)))
		rig.pose_part("gill_" + side, _pivot(body, "", Vector3(s * 0.62, 0.22, 0.98)))
		rig.pose_part("fluke_" + side, _pivot(parent, "", Vector3(s * 0.05, 0, -0.2)))
	for i in 3:
		rig.pose_part("plate_%d" % i, _pivot(body, "", Vector3(0, [0.42, 0.41, 0.35][i], [-0.06, -0.5, -0.92][i])))
	NpcFx.add_idle(rig, "relay_beast", glow)
	# Glide, Tail Lash, its moves' wind-ups and impacts, and its death.
	var anim := LeviathanAnim.new()
	anim.model_id = "relay_beast"
	rig.add_child(anim)
	NpcLook.restyle(rig, NpcLook.wild("relay_beast"))
	NpcSculpt.apply(rig, "relay_beast", NpcLook.wild("relay_beast"))
	return rig


## A tower ruin, in meters for TowerRuin's 1.5 m pad. "destroyed": a broken
## stump with scattered debris and dying embers, no team. "recaptured": the
## pad rebuilt with fresh team rims and scaffold struts, to sit under a Tower.
static func tower_ruin(state: String, team_color := DarkRelay.SIGNAL) -> Node3D:
	var rig := Rig.new()
	var body := _pivot(rig, "Body", Vector3.ZERO)
	if state == "recaptured":
		var hull := _hull(DarkRelay.HULL_EDGE, team_color, 0.05, 2.2)
		_mi(body, _cyl(1.5, 1.6, 0.3, 6), hull, Vector3(0, 0.15, 0))
		_mi(body, _torus(1.35, 1.45), DarkRelay.glow_mat(team_color, 2.4), Vector3(0, 0.32, 0))
		# Patched seams: old scorched plate showing through the new.
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			_mi(body, _box(0.5, 0.05, 0.25), _hull(DarkRelay.VOID), Vector3(cos(a) * 1.0, 0.31, sin(a) * 1.0), Vector3(0, -rad_to_deg(a), 0))
		# Scaffold struts at the corners.
		var strut := _hull(DarkRelay.HULL, team_color, 0.03, 1.8)
		for i in 6:
			var a := TAU * i / 6.0
			_mi(body, _box(0.12, 1.4, 0.12), strut, Vector3(cos(a) * 1.25, 0.95, sin(a) * 1.25), Vector3(0, -rad_to_deg(a), 8))
			var lamp := _mi(body, _sph(0.07), DarkRelay.glow_mat(team_color, 3.0), Vector3(cos(a) * 1.3, 1.68, sin(a) * 1.3))
			if i == 0:
				lamp.name = "Core"
		# Joints of the sculpted model: the scaffold's crane hook and pennant.
		rig.pose_part("hook", _pivot(body, "Hook", Vector3(-1.70, 1.66, 0)))
		rig.pose_part("pennant", _pivot(body, "Pennant", Vector3(0.65, 1.80, -1.126)))
		NpcFx.add_idle(rig, "tower_recaptured", team_color)
		NpcLook.restyle(rig, NpcLook.STRUCTURE, team_color)
		NpcSculpt.apply(rig, "ruin_recaptured", NpcLook.STRUCTURE)
		return rig
	# Destroyed: cracked pad in two tilted halves.
	var scorched := _hull(DarkRelay.HULL.darkened(0.35), DarkRelay.HULL_EDGE, 0.04, 1.0)
	var ember := DarkRelay.glow_mat(Color("FF7A3D").lerp(DarkRelay.NEBULA, 0.25), 2.0)
	for s in [-1.0, 1.0]:
		var half := _pivot(body, "", Vector3(s * 0.08, 0, 0))
		half.rotation_degrees = Vector3(0, 0, s * -3.0)
		_mi(half, _cyl(1.5, 1.6, 0.3, 6), scorched, Vector3(s * 0.75, 0.15, 0), Vector3.ZERO, Vector3(0.5, 1, 1))
	_mi(body, _box(0.1, 0.06, 2.4), ember, Vector3(0, 0.2, 0), Vector3(0, 8, 0))
	# Stump: the tower's base snapped off in jagged pieces.
	_mi(body, _box(1.6, 1.1, 1.6), scorched, Vector3(0, 0.75, 0))
	var jag := [[Vector3(-0.5, 1.5, -0.5), Vector3(8, 0, 12), 0.8], [Vector3(0.45, 1.4, -0.45), Vector3(-6, 20, -10), 0.6],
		[Vector3(0.5, 1.6, 0.4), Vector3(14, -10, -6), 1.0], [Vector3(-0.45, 1.35, 0.5), Vector3(-10, 30, 8), 0.5]]
	for j in jag:
		_mi(body, _box(0.5, j[2], 0.5), scorched, j[0], j[1])
	var core := _mi(body, _box(0.6, 0.1, 0.6), ember, Vector3(0, 1.32, 0))
	core.name = "Core"
	rig.anim(core, "pulse", 0.12, 1.5)
	# Debris: the fallen turret orb's shell and scattered plates.
	_mi(body, _sph(0.5, true), scorched, Vector3(1.9, 0.0, 1.0), Vector3(150, 30, 20))
	var plates := [Vector3(-1.9, 0.08, 0.6), Vector3(1.4, 0.06, -1.6), Vector3(-1.2, 0.08, -1.8), Vector3(2.2, 0.06, -0.4), Vector3(-0.4, 0.06, 2.1)]
	for i in plates.size():
		_mi(body, _box(0.5 - i * 0.05, 0.12, 0.35), scorched, plates[i], Vector3(5 * i, 50 * i, 10 - 6 * i))
	for i in 4:
		_mi(body, _sph(0.05), ember, Vector3(-0.9 + i * 0.6, 0.12, 1.4 - i * 0.7))
	# Joints of the sculpted model: the door hanging off its hinge, a torn
	# cable and a loose armor plate.
	rig.pose_part("door", _pivot(body, "Door", Vector3(-0.22, 0.44, 0.90)))
	rig.pose_part("cable", _pivot(body, "Cable", Vector3(-0.72, 1.62, 0.30)))
	rig.pose_part("plate", _pivot(body, "Plate", Vector3(0.70, 1.22, 0.05)))
	NpcFx.add_idle(rig, "tower", team_color)
	NpcLook.restyle(rig, NpcLook.RUIN)
	NpcSculpt.apply(rig, "ruin_destroyed", NpcLook.RUIN)
	return rig


# ------------------------------------------------------------------ helpers

## Merges the parts of a model that move together, so a creep costs a few
## draw calls instead of one per part. Animated pivots keep moving.
static func _batch(model: Node3D) -> void:
	if model is Rig and batching:
		var moving: Array = model._anims.map(func(a): return a[0])
		for part in model.parts.values():
			if not moving.has(part):
				moving.append(part)
		StaticBatch.merge(model, moving)

## Root node of every model: plays its idle animations. Presentation only.
class Rig extends Node3D:
	var _anims: Array = []
	var _t := randf() * 10.0
	## Parts another script poses (CreepAnim), by key. They stay separate
	## when the model is batched, so they can move.
	var parts := {}
	## Added on top of every "bob" (a lunge or a recoil).
	var bob_offset := Vector3.ZERO
	## Multiplies every "spin" (a caster's ring spinning up to fire).
	var spin_boost := 1.0
	## Seconds it rested out of view (Offstage).
	var _missed := 0.0

	## Lets another script move `node` (kept out of batching), as parts[key].
	func pose_part(key: String, node: Node3D) -> void:
		parts[key] = node

	func _ready() -> void:
		# Nobody watches the dedicated server's models move.
		set_process(Game.presentation)

	## Animate `node`. Kinds: "bob" (up and down), "spin" (turn about Y at
	## `speed` rad/s), "sway"/"sway_x"/"sway_z" (rock about Y/X/Z by `amount`
	## rad), "pulse" (scale up and down by `amount`).
	func anim(node: Node3D, kind: String, amount: float, speed: float, phase := 0.0) -> void:
		_anims.append([node, kind, amount, speed, phase, node.position, node.rotation])

	## It was stopped for `seconds` while its minion was parked (Minion._park).
	func rested(seconds: float) -> void:
		_missed += seconds

	func _process(delta: float) -> void:
		if _anims.is_empty():
			return
		if Offstage.away(global_position) and Offstage.in_match(self) or Offstage.skips_turn(self):
			_missed += delta
			return
		delta += _missed
		_missed = 0.0
		_t += delta
		for a in _anims:
			var n: Node3D = a[0]
			var s := sin(_t * a[3] + a[4])
			match a[1]:
				"bob":
					n.position = a[5] + Vector3(0, s * a[2], 0) + bob_offset
				"spin":
					n.rotation.y += a[3] * spin_boost * delta
				"sway":
					n.rotation.y = a[6].y + s * a[2]
				"sway_x":
					n.rotation.x = a[6].x + s * a[2]
				"sway_z":
					n.rotation.z = a[6].z + s * a[2]
				"pulse":
					n.scale = Vector3.ONE * (1.0 + s * a[2])


static func _hull(tint: Color, rim := Color(), width := 0.0, energy := 2.0) -> StandardMaterial3D:
	var m := DarkRelay.hull_mat(tint)
	if width > 0.0:
		DarkRelay.add_rim(m, rim, width, energy)
	return m


static func _pivot(parent: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	if node_name != "":
		n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n


static func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func _thruster(parent: Node3D, c: Color, pos: Vector3, r: float) -> void:
	var m := DarkRelay.glow_mat(c, 2.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c, 0.6)
	_mi(parent, _cyl(r, r * 0.6, 0.06, 12), m, pos)


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _cyl(top: float, bottom: float, h: float, seg := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


static func _sph(r: float, hemi := false) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.is_hemisphere = hemi
	if hemi:
		s.height = r
	s.radial_segments = 16
	s.rings = 8
	return s


static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 32
	t.ring_segments = 8
	return t
