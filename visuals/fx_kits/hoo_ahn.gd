extends FxKit
## Hoo-Ahn's effects: a siege gun at work. Amber powder fire and white-hot
## shells, gray gun smoke, steam out of its joints, and the deck breaking under
## its weight. Tank form fires at arm's length; Cannon form throws the shell.

const LINE := preload("res://visuals/fx_kits/hoo_ahn_line.gdshader")
## Halo, body and heart of its powder fire, and of a shell with Sights Up.
const FIRE := ["9A4A08", "F0A92E", "FFF3CF"]
const HOT := ["C8780E", "FFDC8A", "FFFDF2"]
const BRASS := Color("B98A35")
const IRON := Color("3C4048")
const DECK := Color("59637A")
const SMOKE := [Color("4B4A4E"), Color("C9C4BC")]
const STEAM := [Color("9AA4AC"), Color("F3F5F2")]
## Seconds between two puffs of dust under its feet while it keeps walking.
const STEP := 0.22
## How far over a Voyager's health bar the marks of Scattershot hang.
const MARK_UP := 0.95
## Last Call flies from the middle of the hull, so the shell shows only once it
## is this far out, where the barrel ends.
const BARREL := 2.3


func _init() -> void:
	shader = preload("res://visuals/fx_kits/hoo_ahn.gdshader")
	grounds = ["buckshot", "turn_over", "tramp", "broken_rings", "gun_sight", "range_arc", "spades_down", "three_shells"]
	shapes = ["last_call"]


# ------------------------------------------------------------------ pieces

func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, Color(FIRE[1]), RiseFx.ring(count, r, size, 0.6, delay), life, 0.5, 0.85)


func _chips(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, TossFx.shard(), IRON, Color(FIRE[1]), count, at,
		{"size": 0.24, "out": 3.0, "up": 3.4, "life": 0.65, "heat": 0.8, "metal": 0.4}.merged(opts, true))


## Fire and smoke out of a barrel that points along +Z.
func _muzzle(at: Node3D, k: float, colors := FIRE) -> void:
	HandShots.flame(at, colors, [[Vector3.ZERO, 0.62 * k, 1.05 * k, Vector3.BACK], [Vector3(0.06, 0, 0), 0.34 * k, 0.6 * k, Vector3(1, 0.1, 0.7)],
		[Vector3(-0.06, 0, 0), 0.34 * k, 0.6 * k, Vector3(-1, 0.1, 0.7)], [Vector3(0, 0.05, 0), 0.3 * k, 0.5 * k, Vector3(0, 1, 0.7)]], 0.22)
	PuffFx.burst(at, SMOKE[0], SMOKE[1], HandShots.puffs(6, 0.42 * k, 0.8, 2.0), 0.65, 0.42)


## A light smoke ring round the foot of it all, pushed outward.
func _dust(root: Node3D, count: int, r: float, size: float, out: float, life := 0.7, delay := 0.0) -> void:
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(count, r, size, out, 0.35, delay), life, 0.4)


## A thin hoop on the deck at exactly `r` meters.
func _hoop(root: Node3D, r: float, wide: float, life: float, colors := FIRE, delay := 0.0) -> void:
	StrandFx.up(root, StrandFx.hoop(), colors, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), delay, wide]], life, {"swell": Vector2(0.35, 1.0), "taper": 0.0})


## Where its barrel ends, facing +Z along `way`, in a root that stays `life`
## seconds; null when nobody sees it.
func _barrel(u, way: Vector3, life: float) -> Node3D:
	var tip = HandShots.tip(u)
	if tip == null:
		return null
	var root := AbilityFx.spawn_root(tip, life)
	if root != null:
		root.basis = Basis(Vector3.UP, atan2(way.x, way.z))
	return root


# ------------------------------------------------------------------- casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"buckshot":
			# The kick pushes it down on its legs.
			_dust(root, 6, 0.7 * sc, 0.5 * sc, 1.8, 0.55)
		"tramp":
			_dust(root, 8, 0.7 * sc, 0.55 * sc, 2.2, 0.6)
			_slabs(root, 4, 0.75 * sc, Vector3(0.3, 0.25, 0.35) * sc, 0.5)
		"broken_rings":
			# It fires into the floor to get off the ground.
			FlameFx.light(root, FIRE, FlameFx.ring(7, 0.45 * sc, 0.7 * sc, 0.9 * sc), 0.32)
			_dust(root, 12, 0.6 * sc, 0.8 * sc, 4.2, 0.75)
			_chips(root, 8, Vector3(0, 0.15, 0), {"up": 3.0, "out": 4.0})
		"range_arc":
			# The sight climbs its scale and clicks in.
			var hoops := []
			for i in 4:
				hoops.append([Transform3D(Basis.from_scale(Vector3(0.75, 1, 0.75) * sc), Vector3(0, (0.3 + 0.42 * i) * sc, 0)), 0.05 * i, 0.09 * sc])
			StrandFx.up(root, StrandFx.hoop(), HOT, hoops, 0.38, {"swell": Vector2(1.25, 0.85), "taper": 0.0})
		"spades_down":
			for i in 4:
				var way := Vector3(1 if i % 2 == 0 else -1, 0, 1 if i < 2 else -1) * 0.85 * sc
				var foot := Node3D.new()
				root.add_child(foot)
				foot.position = way
				_slabs(foot, 5, 0.32 * sc, Vector3(0.32, 0.42, 0.34) * sc, 1.0, 0.1 + 0.03 * i)
				_dust(foot, 5, 0.25 * sc, 0.55 * sc, 1.8, 0.8, 0.1 + 0.03 * i)
			_hoop(root, 1.5 * sc, 0.12, 0.4, FIRE, 0.1)
		"turn_over":
			# The locks let go: steam straight up off its back.
			PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(6, 0.35 * sc, 0.45 * sc, 0.5, 1.6), 0.6, 0.4)
		"gun_sight":
			# The breech shuts on the big shell.
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(5, 0.4 * sc, 0.4 * sc, 0.6, 1.2), 0.5, 0.35)
			RayFx.light(root, HOT, [RayFx.column(Vector3(0, 0.9, 0) * sc, 0.22 * sc, 1.3 * sc)], 0.3, {"taper": 0.7})
		"three_shells":
			TossFx.fling(root, TossFx.casing(), BRASS, Color(FIRE[1]), 3, Vector3(0, 1.2, 0) * sc, {"size": 0.36, "out": 1.0, "up": 2.6, "life": 0.8, "heat": 0.4, "metal": 0.4})
		_:
			pass


## Scattershot: the mouth of the barrel, then a spread of shot to the cone's
## end.
func cone(area, root: Node3D, _rec: Dictionary) -> bool:
	var length: float = area.length
	var half := deg_to_rad(float(area.angle) * 0.5)
	var mouth := Node3D.new()
	root.add_child(mouth)
	mouth.position = Vector3(0, 1.0, 0.9)
	_muzzle(mouth, 1.7)
	var rays := []
	var dust := []
	for i in 15:
		var a := lerpf(-half, half, (i + 0.2 + 0.6 * RiseFx.odd(i)) / 15.0)
		var way := Vector3(sin(a), 0, cos(a))
		var from := Vector3(0, 0.95, 0) + way * (0.9 + 0.5 * RiseFx.odd(i * 3))
		var to := way * (length - 0.25 - 0.8 * RiseFx.odd(i * 7)) + Vector3(0, 0.1 + 0.6 * RiseFx.odd(i * 5), 0)
		rays.append([from, to - from, 0.13, 0.02 * RiseFx.odd(i * 2)])
		if i % 2 == 0:
			dust.append([way * (length * 0.82) + Vector3(0, 0.15, 0), way * 1.2 + Vector3(0, 0.6, 0), 0.6, 0.06 + 0.02 * RiseFx.odd(i)])
	RayFx.light(root, FIRE, rays, 0.2, {"foot": 0.1, "tip": 0.9, "taper": 0.5, "flow": 9.0})
	PuffFx.burst(root, SMOKE[0], SMOKE[1], dust, 0.55, 0.34)
	for i in 3:
		var a := (i - 1) * half * 0.66
		TossFx.fling(root, TossFx.shard(), IRON, Color(FIRE[1]), 7, Vector3(sin(a), 0, cos(a)) * 1.3 + Vector3(0, 0.9, 0),
			{"size": 0.15, "out": 1.0, "up": 1.2, "life": 0.5, "heat": 1.3, "aim": Vector3(sin(a), 0, cos(a)) * 3.0})
	return true


# -------------------------------------------------------- the shell and hits

## Last Call: one long white-hot shell, with the air torn open behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	node.add_child(Unseen.new())
	RiseFx.up(node, _shell(), BRASS, Color("FFE2A0"), [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3(0.3, 0.95, 0.3)), Vector3(0, 0, -0.45)), 0.0]], HandShots.FLIGHT, 0.7, 0.6)
	HandShots.streak(node, FIRE, 4.6, w * 0.85, Vector3(0, 0, 0.3), 11.0)
	HandShots.streak(node, HOT, 3.0, w * 0.35, Vector3(0, 0, 0.5), 14.0)
	PathFx.behind(node, 1.5, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := Vector3(way.z, 0, -way.x).normalized()
		HandShots.hoop(_turned(root, way), FIRE, w * 0.55, 0.3, 0.0, 0.1)
		PuffFx.burst(root, SMOKE[0], SMOKE[1], [[side * 0.12, side * 0.7 + Vector3(0, 0.2, 0), 0.5 + 0.2 * RiseFx.odd(n), 0.0], [side * -0.12, side * -0.7 + Vector3(0, 0.2, 0), 0.5, 0.02]], 0.6, 0.32), 0.9)


func _turned(root: Node3D, way: Vector3) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.basis = Basis(Vector3.UP, atan2(way.x, way.z))
	return n


## Shot and shells hitting someone: fire off the plating and iron splinters.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"broken_rings":
			_chips(root, 5, Vector3(0, -0.8, 0) * sc, {"up": 4.6, "out": 1.6, "deck": -0.95 * sc})
			PuffFx.burst(root, SMOKE[0], SMOKE[1], [[Vector3(0, -0.8, 0) * sc, Vector3(0, 1.6, 0), 0.9 * sc, 0.0]], 0.6, 0.35)
		"gun_sight":
			HandShots.burst(root, HOT, 9, 1.5 * sc, 0.2, 0.26, 0.4)
			FlameFx.light(root, FIRE, [[Vector3(0, -0.7, 0) * sc, 1.1 * sc, 1.6 * sc, 0.0], [Vector3(0.3, -0.8, -0.1) * sc, 0.7 * sc, 1.0 * sc, 0.04]], 0.4)
			_chips(root, 9, Vector3.ZERO, {"out": 4.0, "deck": -0.95 * sc})
		_:
			HandShots.burst(root, FIRE, 5, 0.7 * sc, 0.12, 0.2, -0.6)
			_chips(root, 5, Vector3.ZERO, {"size": 0.17, "deck": -0.95 * sc})


# ---------------------------------------------------------- basic attacks

## Tank form: it fires from arm's length, so there is no shell to see, only
## the flash that reaches the target.
func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	pivot.position.z = clampf(gap - 1.1, 0.5, 1.15)
	_muzzle(pivot, 1.0)
	HandShots.streak(pivot, FIRE, 0.7, 0.3, Vector3(0, 0, 0.75), 10.0)
	return true


## Cannon form: a brass shell, nose first, white-hot while the sights are up.
func bolt(node: Node3D, _rec: Dictionary, u) -> void:
	var kit := _kit_of(u)
	var high := kit != null and kit.sights_left > 0.0
	var light := kit != null and not kit.unfolded
	var k := 0.62 if light else 1.0
	var glow := HOT if high else FIRE
	RiseFx.up(node, _shell(), BRASS, Color("FFF2CC") if high else Color("EFC25C"), [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3(0.2, 0.5, 0.2) * k), Vector3(0, 0, -0.25 * k)), 0.0]], HandShots.FLIGHT, 0.9 if high else 0.3, 0.6)
	HandShots.flame(node, glow, [[Vector3(0, 0, -0.22 * k), 0.24 * k, 0.55 * k, Vector3.FORWARD]], HandShots.FLIGHT)
	HandShots.streak(node, glow, (1.7 if high else 1.1) * k, 0.2 * k, Vector3(0, 0, -0.15), 8.0)


func loose(f: Node3D, _rec: Dictionary, u) -> void:
	var kit := _kit_of(u)
	_muzzle(f, 0.6 if kit != null and not kit.unfolded else 1.05, HOT if kit != null and kit.sights_left > 0.0 else FIRE)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, FIRE, 6, 0.6, 0.11, 0.18, -1.0)
	_chips(root, 4, Vector3.ZERO, {"size": 0.15, "out": 2.4, "up": 2.4, "life": 0.45, "deck": -1.0})


static func _kit_of(u) -> HooAhnKit:
	return u.kit as HooAhnKit if u is Champion and u.kit is HooAhnKit else null


# --------------------------------------------------- moments from its kit file

func moment_life(what: String) -> float:
	return {"unfold": 1.7, "fold": 1.7, "slam": 2.0, "fire": 1.2, "execute": 1.5}.get(what, 1.0)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var r := float(ev.get("r", 1.0))
	match what:
		"unfold", "fold":
			_steam(root, u, float(ev.get("dur", 0.75)), what == "unfold")
		"reload":
			# The three empty cases go over its back.
			TossFx.fling(root, TossFx.casing(), BRASS, Color(FIRE[1]), 3, Vector3(0, 1.5, 0) - _ahead(u) * 0.7,
				{"size": 0.42, "out": 1.0, "up": 3.0, "life": 1.0, "heat": 0.3, "metal": 0.4, "aim": -_ahead(u)})
		"loaded":
			PuffFx.burst(root, SMOKE[0], SMOKE[1], [[Vector3(0, 1.5, 0) - _ahead(u) * 0.8, -_ahead(u) * 1.2 + Vector3(0, 0.5, 0), 0.55, 0.0]], 0.5, 0.35)
			_hoop(root, 0.95, 0.08, 0.28, HOT)
		"walk_shot":
			if target != null and AbilityFx.viewer_sees(u) and u.model != null and u.model.has_method("fire_at"):
				u.model.fire_at(target.global_position)
		"fire":
			var way := Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 1.0)))
			_last_call(u, way, root)
		"execute":
			_horn(root)
		"slam":
			_slam(root, u, rec, r, float(ev.get("px", 0.0)), float(ev.get("pz", 0.0)))
		"pull_up":
			_dust(root, 10, 0.9, 0.7, 2.0, 0.7)
			_chips(root, 8, Vector3(0, 0.15, 0), {"ring": 1.0, "up": 2.6, "heat": 0.1})


func _ahead(u) -> Vector3:
	return u.global_basis.z if AbilityFx.viewer_sees(u) else Vector3.BACK


## Unfold: steam out of all four hips as the plates move, then one hard puff
## when the gun locks.
func _steam(root: Node3D, u, dur: float, opens: bool) -> void:
	var turn := Basis(Vector3.UP, atan2(_ahead(u).x, _ahead(u).z))
	var puffs := []
	for i in 12:
		var side := Vector3(1 if i % 2 == 0 else -1, 0, 1 if i % 4 < 2 else -1)
		var at := turn * (side * Vector3(0.5, 0, 0.45)) + Vector3(0, 0.95, 0)
		puffs.append([at, turn * side * (1.1 + 0.5 * RiseFx.odd(i)) + Vector3(0, 0.8, 0), 0.42 + 0.25 * RiseFx.odd(i * 3), dur * 0.75 * (i / 12.0)])
	PuffFx.burst(root, STEAM[0], STEAM[1], puffs, 0.65, 0.42)
	_dust(root, 10, 1.0 if opens else 0.7, 0.6, 2.4 if opens else 1.6, 0.6, dur * 0.92)
	_hoop(root, 1.35 if opens else 0.95, 0.1, 0.3, FIRE, dur * 0.92)


## Last Call leaves: a long tongue of fire, smoke thrown off to both sides, and
## one hard streak ahead of the shell.
func _last_call(u, way: Vector3, root: Node3D) -> void:
	var at := _barrel(u, way, 1.2)
	if at != null:
		_muzzle(at, 2.0, HOT)
		HandShots.hoop(at, FIRE, 0.95, 0.3, 0.25, 0.14)
		HandShots.hoop(at, FIRE, 0.6, 0.35, 0.8, 0.1, 0.03)
	var side := Vector3(way.z, 0, -way.x)
	var kick := []
	for i in 10:
		var s := 1.0 if i % 2 == 0 else -1.0
		kick.append([side * s * 0.5 + way * (0.3 - 0.12 * i) + Vector3(0, 0.2, 0), side * s * (2.6 + RiseFx.odd(i)) - way * 0.6 + Vector3(0, 0.3, 0), 0.65, 0.01 * i])
	PuffFx.burst(root, SMOKE[0], SMOKE[1], kick, 0.8, 0.42)


## The tower's horn for whoever Last Call finished: two rings of sound, the low
## note and then the high one.
func _horn(root: Node3D) -> void:
	for i in 2:
		StrandFx.up(root, StrandFx.hoop(), HOT if i == 1 else FIRE, [[Transform3D(Basis.from_scale(Vector3.ONE * (1.7 - 0.5 * i)), Vector3(0, 1.0 + 0.7 * i, 0)), 0.28 * i, 0.16]], 0.55, {"swell": Vector2(0.15, 1.0), "taper": 0.0, "climb": 0.5})
	RayFx.light(root, HOT, [RayFx.column(Vector3.ZERO, 0.5, 5.0)], 0.5, {"taper": 0.6})
	_chips(root, 10, Vector3(0, 0.9, 0), {"up": 4.2})


## Groundbreaker lands: three rings of deck break one after the other, the
## inner ones higher, each as wide as what it hits.
func _slam(root: Node3D, u, rec: Dictionary, r: float, center: float, middle: float) -> void:
	center = center if center > 0.0 else r * 0.364
	middle = middle if middle > 0.0 else r * 0.682
	var team: int = u.team if AbilityFx._ok(u) else Game.TEAM_NEUTRAL
	var floor_mat := AbilityFx.ground_decal(root, Vector3.ZERO, rec, r, line_color(), "broken_rings")
	floor_mat.set_shader_parameter("inner", center / r)
	floor_mat.set_shader_parameter("middle", middle / r)
	floor_mat.set_shader_parameter("team_color", Game.team_color(team))
	floor_mat.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(team) else 0.0)
	root.create_tween().tween_method(func(v: float) -> void: floor_mat.set_shader_parameter("fade", v), 1.0, 0.0, 1.5).set_ease(Tween.EASE_IN)
	FlameFx.light(root, FIRE, FlameFx.ring(8, center * 0.45, 0.9, 1.1), 0.36)
	_slabs(root, 8, center * 0.8, Vector3(0.7, 1.05, 0.65), 1.0)
	_slabs(root, 14, middle * 0.9, Vector3(0.62, 0.7, 0.6), 0.9, 0.07)
	_slabs(root, 20, r * 0.93, Vector3(0.52, 0.42, 0.5), 0.8, 0.14)
	_hoop(root, center, 0.26, 0.3)
	_hoop(root, middle, 0.2, 0.34, FIRE, 0.07)
	_hoop(root, r, 0.16, 0.38, FIRE, 0.14)
	_dust(root, 14, center * 0.8, 1.2, 5.0, 0.9)
	_dust(root, 14, middle, 0.9, 2.6, 0.8, 0.1)
	_chips(root, 16, Vector3(0, 0.3, 0), {"size": 0.32, "ring": center * 0.7, "out": 4.2, "up": 5.4, "life": 0.95, "heat": 0.3})


# ----------------------------------------------- what stays while it lasts

## Every frame, offline and on clients (HooAhnKit.present): the marks of
## Scattershot, dust under Keep Walking, the range of Sights Up and the lamp of
## No Retreat.
func show_state(kit: HooAhnKit, delta: float) -> void:
	var c: Champion = kit.c
	var look: Dictionary = c.get_meta("hoo_ahn_look", {})
	if look.is_empty():
		c.set_meta("hoo_ahn_look", look)
	var seen := AbilityFx.viewer_sees(c)
	_marks(kit, look)
	_tracks(kit, look, delta, seen)
	_plates(kit, look, seen)
	_range(kit, look, seen)
	_beam(kit, look, seen)


## Two amber chevrons that hang over each marked Voyager.
func _marks(kit: HooAhnKit, look: Dictionary) -> void:
	var over: Dictionary = look.get_or_add("marks", {})
	for u in over.keys():
		if not is_instance_valid(u) or not kit.marks.has(u) or not is_instance_valid(over[u]):
			if is_instance_valid(over[u]):
				over[u].queue_free()
			over.erase(u)
	for u in kit.marks:
		if not is_instance_valid(u) or not u.is_inside_tree():
			continue
		if not over.has(u):
			over[u] = _chevrons(u)
		over[u].visible = u.alive and AbilityFx.viewer_sees(u)
		# They nod toward whoever they point at.
		over[u].position.y = u.bar_height_offset + MARK_UP + 0.07 * sin(Time.get_ticks_msec() * 0.008)


func _chevrons(u: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "ScattershotMark"
	u.add_child(root)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(FIRE[1])
	mat.emission_enabled = true
	mat.emission = Color(FIRE[1])
	mat.emission_energy_multiplier = 0.9
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 2:
		var mi := AbilityFx._mesh(root, _chevron(), mat, Vector3(0, 0.2 * i, 0), Vector3.ZERO)
		mi.scale = Vector3.ONE * (0.34 + 0.08 * i)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Dust and chips at the feet as it tramps on.
func _tracks(kit: HooAhnKit, look: Dictionary, delta: float, seen: bool) -> void:
	if kit.walk_left <= 0.0 or not seen or not kit.walking():
		look.step = 0.0
		return
	look.step = float(look.get("step", 0.0)) - delta
	if look.step > 0.0:
		return
	look.step = STEP
	look.foot = int(look.get("foot", 0)) + 1
	var c: Champion = kit.c
	var side: float = 0.6 if int(look.foot) % 2 == 0 else -0.6
	var root := AbilityFx.spawn_root(c.global_position + c.global_basis.x * side, 0.9)
	if root == null:
		return
	_dust(root, 4, 0.18, 0.5, 1.2, 0.55)
	_chips(root, 3, Vector3(0, 0.08, 0), {"size": 0.15, "out": 1.4, "up": 2.0, "heat": 0.5, "life": 0.45})
	_hoop(root, 0.42, 0.06, 0.22)


## Keep Walking: bands of light round the hull while its plates hold.
func _plates(kit: HooAhnKit, look: Dictionary, seen: bool) -> void:
	var bands = look.get("plates")
	if kit.walk_left <= 0.0 or not seen:
		if is_instance_valid(bands):
			bands.queue_free()
		look.erase("plates")
		return
	if not is_instance_valid(bands):
		var rows := []
		for i in 3:
			rows.append([Transform3D(Basis.from_scale(Vector3(0.95 - 0.12 * absf(i - 1), 1, 1.05 - 0.12 * absf(i - 1))), Vector3(0, 0.95 + 0.38 * i, 0)), 0.04 * i, 0.14])
		look.plates = StrandFx.up(kit.c, StrandFx.hoop(), ["C98A2E", "FFF1D2", "FFFFFF"], rows, HandShots.FLIGHT, {"taper": 0.0, "spin": 1.4, "beads": 6.0, "swell": Vector2(1.0, 1.0)})


## Sights Up: a brass ring on the deck exactly where its attacks now reach.
func _range(kit: HooAhnKit, look: Dictionary, seen: bool) -> void:
	var ring = look.get("range")
	if kit.sights_left <= 0.0 or not seen:
		if is_instance_valid(ring):
			ring.queue_free()
		look.erase("range")
		return
	var reach: float = kit.sights_reach() + kit.c.radius
	if is_instance_valid(ring) and not is_equal_approx(ring.get_meta("reach"), reach):
		ring.queue_free()
		ring = null
	if not is_instance_valid(ring):
		var how := range_look()
		ring = StrandFx.up(kit.c, StrandFx.hoop(), how[0], [[Transform3D(Basis.from_scale(Vector3(reach, 1, reach)), Vector3(0, 0.1, 0)), 0.0, 0.16]], HandShots.FLIGHT, how[1])
		ring.set_meta("reach", reach)
		look.range = ring


## The colors of the ring Sights Up lays down, and how its line is drawn
## (StrandFx).
func range_look() -> Array:
	return [HOT, {"taper": 0.0, "wisp": 0.15}]


## No Retreat: the lamp throws a long beam over the ground it holds.
func _beam(kit: HooAhnKit, look: Dictionary, seen: bool) -> void:
	var beam = look.get("beam")
	var lamp: Node3D = kit.c.model.get("_lamp") if kit.c.model != null else null
	if not kit.planted() or not seen or lamp == null:
		if is_instance_valid(beam):
			beam.queue_free()
		look.erase("beam")
		return
	if not is_instance_valid(beam):
		beam = Node3D.new()
		beam.name = "LampBeam"
		kit.c.add_child(beam)
		RayFx.light(beam, beam_colors(), [[Vector3(0, -0.8, 8.0), Vector3(0, 0.8, -8.0), 2.0, 0.0]], HandShots.FLIGHT, {"foot": 0.6, "tip": 0.98, "taper": 0.9, "flow": 0.3, "boil": 0.05}).power = 0.45
		look.beam = beam
	beam.global_position = HandShots._drawn(kit.c.model, lamp, Vector3(0, 0, 0.16))


## Halo, body and heart of that beam.
func beam_colors() -> Array:
	return ["6E4A10", "E8B95A", "FFF0C8"]


## What Last Call's line glows in while it aims, and Groundbreaker's rings.
func line_color() -> Color:
	return SkinKit.toned(Color(FIRE[1]))


## Last Call's line while it aims, seen by both teams (HooAhnKit.LastCall calls
## this every frame). As wide and as long as what the shot hits.
func show_line(zone) -> void:
	var lane: MeshInstance3D = zone.get_node_or_null("Line")
	if lane == null:
		lane = MeshInstance3D.new()
		lane.name = "Line"
		var plane := PlaneMesh.new()
		plane.size = Vector2(float(zone.info.get("w", 1.0)), float(zone.info.get("l", 12.0)))
		lane.mesh = plane
		lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = LINE
		mat.set_shader_parameter("size", plane.size)
		mat.set_shader_parameter("color", line_color())
		mat.set_shader_parameter("team_color", Game.team_color(zone.team))
		mat.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(zone.team) else 0.0)
		lane.material_override = mat
		zone.add_child(lane)
		lane.position.y = 0.05
		# UV.y runs away from the gun.
		lane.rotation.y = atan2(zone.dir.x, zone.dir.z) + PI
	(lane.material_override as ShaderMaterial).set_shader_parameter("done", clampf(1.0 - zone.left / maxf(zone.total, 0.01), 0.0, 1.0))


# ------------------------------------------------------------------ meshes

static var _shell_mesh: ArrayMesh
static var _chevron_mesh: ArrayMesh


## A long siege shell standing on y = 0, one unit tall and about one wide: a
## driving band low down and a sharp nose.
static func _shell() -> ArrayMesh:
	if _shell_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in [[0.4, 0.34, 0.1, 0.05], [0.5, 0.5, 0.09, 0.15], [0.42, 0.42, 0.42, 0.4], [0.24, 0.42, 0.24, 0.73], [0.02, 0.24, 0.16, 0.92]]:
			var c := CylinderMesh.new()
			c.top_radius = part[0]
			c.bottom_radius = part[1]
			c.height = part[2]
			c.radial_segments = 12
			c.rings = 1
			st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0, part[3], 0)))
		_shell_mesh = st.commit()
	return _shell_mesh


## A flat chevron, one unit wide, pointing down.
static func _chevron() -> ArrayMesh:
	if _chevron_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.BACK)
		for s in [1.0, -1.0]:
			var a := Vector3(0, -0.35, 0)
			var b := Vector3(0.5 * s, 0.1, 0)
			var d := Vector3(0.5 * s, 0.38, 0)
			var e := Vector3(0, -0.07, 0)
			for v in [a, b, d, a, d, e]:
				st.add_vertex(v)
		_chevron_mesh = st.commit()
	return _chevron_mesh


## Hides the shell it is under until the shell has left the barrel.
class Unseen extends Node3D:
	var _from := Vector3.INF

	func _process(_delta: float) -> void:
		if not _from.is_finite():
			_from = global_position
			(get_parent() as Node3D).visible = false
		elif Game.flat_dist(_from, global_position) >= BARREL:
			(get_parent() as Node3D).visible = true
			set_process(false)
