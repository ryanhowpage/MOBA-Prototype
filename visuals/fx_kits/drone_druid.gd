extends FxKit
## Thrum's effects: his three broods. Bramble is bees and thorned vines,
## Hornet a paper nest and its swarm, Carapace beetles and shell halves.
## What he raises, hardens or sends out is drawn on the minions themselves.

const BARK := Color("3B2E1C")
const THORN := Color("C9E05A")
const LEAF := [Color("3E5A1E"), Color("A9CC45")]
const PAPER := [Color("8A7450"), Color("F0DDA8")]
const SHELL := [Color("3E2210"), Color("DE9440")]
const HONEY := Color("FFC84A")
const INK := Color("1E1A12")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/drone_druid.gdshader")
	grounds = ["hive", "broodshift", "bramble_pod", "thornhide", "overrun", "paper_nest", "frenzy", "crossfire", "hatch", "commandeer", "bombard"]


## 0 bramble, 1 hornet, 2 carapace.
func _brood(rec: Dictionary) -> int:
	if rec.ground in ["paper_nest", "frenzy", "crossfire"]:
		return 1
	return 2 if rec.ground in ["hatch", "commandeer", "bombard"] else 0


func _mesh(brood: int) -> ArrayMesh:
	return [SwarmFx.bee(), SwarmFx.hornet(), SwarmFx.beetle()][brood]


func _light(brood: int) -> Color:
	return [Color("C6EA4C"), Color("FFD23E"), Color("F2A84A")][brood]


func _swarm(root: Node3D, brood: int, count: int, r: float, size: float, life: float, look := {}) -> void:
	SwarmFx.circle(root, _mesh(brood), INK if brood < 2 else SHELL[0], _light(brood), count, r, size, life, look)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var brood := _brood(rec)
	match rec.ground:
		"broodshift":
			# All three broods turn over in the hive; the brood he keeps is the
			# one still flying round him after.
			for i in 3:
				_swarm(root, i, 5, 0.9 * sc, 0.3, 0.75, {"wide": Vector2(0.4, 1.25) * sc, "high": (0.5 + 0.55 * i) * sc, "deep": 0.3, "laps": 1.5, "climb": 0.7})
			_honey(root, 0.8 * sc, 12)
		"hive":
			_swarm(root, 0, 7, 0.8 * sc, 0.26, 0.9, {"high": 1.2 * sc, "climb": 0.4})
			_honey(root, 0.6 * sc, 12)
		_:
			_swarm(root, brood, 12, 0.9 * sc, 0.32, 0.8, {"wide": Vector2(0.3, 1.5) * sc, "high": 1.2 * sc, "deep": 1.0, "laps": 1.3})
			_sprout(root, brood, 0.7 * sc, 0.75 * sc, 0.7)
			_honey(root, 0.6 * sc, 10)


## A spawn comes up where he aimed, a W hardens every minion of the brood near
## him, an E sends the swarm to whoever he set it on.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	var brood := _brood(rec)
	var aim := Vector3(ev.get("px", u.global_position.x), 0.0, ev.get("pz", u.global_position.z))
	match rec.ground:
		"bramble_pod", "paper_nest", "hatch":
			# Where DroneDruidKit.spawn() really puts it.
			aim = Game.push_out_of_rocks(Game.clamp_to_map(aim), 0.5)
			if Game.viewer_sees_landing(u.team, aim):
				var at := AbilityFx.spawn_root(aim, 1.7)
				if at != null:
					_hatch(at, brood)
		"thornhide", "frenzy", "commandeer":
			for m in _minions(u, brood):
				var on := AbilityFx.attach_root(m, 1.7)
				if on == null:
					continue
				_harden(on, brood, m.radius)
				if rec.ground == "commandeer":
					StrandFx.cord(u, m, 0.9, ["8A5A1C", "FFC25A", "FFF6D8"], [], 0.3)
		"overrun", "crossfire", "bombard":
			var prey = _prey(u, aim)
			if prey == null:
				return
			SwarmFx.fly(u.global_position, prey, u.team, _mesh(brood), INK if brood < 2 else SHELL[0], _light(brood), 18, 0.44, 0.45, 1.5)
			for m in _minions(u, brood):
				SwarmFx.fly(m.global_position, prey, u.team, _mesh(brood), INK if brood < 2 else SHELL[0], _light(brood), 4, 0.36, 0.5, 1.1)
				if rec.ground == "bombard":
					# They get a shield with it.
					var on := AbilityFx.attach_root(m, 1.7)
					if on != null:
						_harden(on, brood, m.radius)


# ------------------------------------------------------------------ parts

## The brood's own growth around a foot `r` wide.
func _sprout(root: Node3D, brood: int, r: float, tall: float, life: float) -> void:
	match brood:
		0:
			GrowFx.up(root, GrowFx.vine(), BARK, THORN, GrowFx.ring(7, r, Vector3.ONE * tall, 0.35), life, {"glow": 0.5})
			_leaves(root, 6, r * 1.1, tall * 0.8, life)
		1:
			GrowFx.up(root, GrowFx.shell(), PAPER[0], PAPER[1], GrowFx.ring(6, r, Vector3(0.7, 0.8, 0.8) * tall, 0.7), life, {"bands": 5.0, "glow": 0.25, "rough": 0.95, "heart": Color(HONEY, 0.8)})
		2:
			GrowFx.up(root, GrowFx.shell(), SHELL[0], SHELL[1], GrowFx.ring(6, r, Vector3(0.8, 0.8, 0.8) * tall, 0.7), life, {"glow": 0.5, "rough": 0.3, "sheen": Color(0.45, 1.0, 0.55, 0.5), "bands": 2.0})


## Something hatching out of the deck: it stands closed for a beat, then
## splits open and lets the new minion and its swarm out.
func _hatch(root: Node3D, brood: int) -> void:
	PuffFx.burst(root, Color("6B5C40"), Color("E6D9B4"), PuffFx.ring(9, 0.55, 0.8, 1.7, 0.6, 0.12), 0.9, 0.55)
	match brood:
		0:
			# A knot of thorned vines unwinds, leaves unfolding under it.
			GrowFx.up(root, GrowFx.vine(), BARK, THORN, GrowFx.ring(9, 0.6, Vector3.ONE * 1.55, 0.95), 1.4, {"shut": -0.42, "open_at": 0.22, "glow": 0.5})
			GrowFx.up(root, GrowFx.vine(), BARK, THORN, GrowFx.ring(9, 0.95, Vector3.ONE * 0.9, 1.1, 0.1, 0.3, 0.3), 1.3, {"shut": 0.0, "open_at": 0.2, "glow": 0.5})
			GrowFx.up(root, GrowFx.leaf(), LEAF[0], LEAF[1], GrowFx.ring(9, 0.7, Vector3.ONE * 1.15, 1.3, 0.08), 1.35, {"shut": -0.3, "open_at": 0.2, "veins": 0.8, "soft": true, "glow": 0.5})
		1:
			# A paper nest, banded gray and straw, tears open from the top.
			GrowFx.up(root, GrowFx.shell(), PAPER[0], PAPER[1], GrowFx.ring(7, 0.62, Vector3(0.95, 1.75, 1.2), 1.15, 0.0, 0.08), 1.35,
				{"shut": -0.10, "open_at": 0.28, "bands": 7.0, "glow": 0.2, "rough": 0.95, "heart": Color(HONEY, 0.8), "sway": 0.0})
			GrowFx.up(root, GrowFx.shell(), PAPER[0].darkened(0.25), PAPER[1].darkened(0.15), GrowFx.ring(7, 0.45, Vector3(0.7, 1.2, 1.0), 0.8, 0.02, 0.08, 0.4), 1.25,
				{"shut": -0.08, "open_at": 0.3, "bands": 5.0, "glow": 0.2, "rough": 0.95, "heart": Color(HONEY, 0.8), "sway": 0.0})
		2:
			# Two great wing cases lift apart over a ring of smaller plates.
			GrowFx.up(root, GrowFx.shell(), SHELL[0], SHELL[1], [
				[Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(1.9, 1.9, 1.6)), Vector3(0.42, 0, 0)), 0.0, 0.95],
				[Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis.from_scale(Vector3(1.9, 1.9, 1.6)), Vector3(-0.42, 0, 0)), 0.0, 0.95]], 1.4,
				{"shut": -0.14, "open_at": 0.3, "bands": 3.0, "glow": 0.6, "rough": 0.25, "sheen": Color(0.45, 1.0, 0.55, 0.5), "sway": 0.0})
			GrowFx.up(root, GrowFx.shell(), SHELL[0], SHELL[1], GrowFx.ring(9, 1.0, Vector3(0.75, 0.8, 0.8), 0.85, 0.06, 0.15), 1.3,
				{"shut": 0.1, "open_at": 0.2, "bands": 2.0, "glow": 0.5, "rough": 0.3, "sheen": Color(0.45, 1.0, 0.55, 0.5)})
	_swarm(root, brood, 14, 1.0, 0.42, 1.4, {"wide": Vector2(0.2, 1.7), "high": 1.1, "deep": 1.0, "laps": 0.9, "climb": 0.3})
	_honey(root, 0.8, 16)
	GrowFx.shine(root, HONEY, 1.6, 1.3, 0.6)


## A minion `r` wide getting thorns, a swarm or plates of its own.
func _harden(root: Node3D, brood: int, r: float) -> void:
	match brood:
		0:
			GrowFx.up(root, GrowFx.vine(), BARK, THORN, GrowFx.ring(8, r + 0.12, Vector3.ONE * 0.95, 0.35), 1.4, {"glow": 0.5, "shut": 0.9})
			_leaves(root, 6, r + 0.2, 0.5, 1.3)
		1:
			_swarm(root, 1, 10, r + 0.4, 0.42, 1.6, {"high": 0.9, "deep": 0.8, "laps": 1.7})
		2:
			GrowFx.up(root, GrowFx.shell(), SHELL[0], SHELL[1], GrowFx.ring(7, r + 0.18, Vector3(0.95, 1.0, 0.9), 0.05, 0.0, 0.1), 1.4,
				{"shut": 1.1, "bands": 2.0, "glow": 0.5, "rough": 0.3, "sheen": Color(0.45, 1.0, 0.55, 0.5), "sway": 0.0})
			_swarm(root, 2, 5, r + 0.5, 0.32, 1.6, {"high": 1.1})


func _leaves(root: Node3D, count: int, r: float, tall: float, life: float) -> void:
	GrowFx.up(root, GrowFx.leaf(), LEAF[0], LEAF[1], GrowFx.ring(count, r, Vector3.ONE * tall, 1.1, 0.03), life, {"soft": true, "veins": 0.8, "glow": 0.5})


func _honey(root: Node3D, r: float, amount: int) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.4, 1.1, 0.4, 1.0), "ring": [0.0, r], "pos": Vector3(0, 0.3, 0), "amount": amount, "life": 0.9,
		"speed": 1.7, "dir": Vector3.UP, "spread": 30.0, "damping": 1.2, "size": 0.1, "once": true})


# ----------------------------------------------------------------- who

## His own minions of `brood` near him that the viewer can see.
func _minions(u, brood: int) -> Array:
	return DroneDruidKit.nearby(u).filter(func(m) -> bool:
		return m.kind == DroneDruidKit.KINDS[brood] and AbilityFx.viewer_sees(m))


## The enemy Voyager he set them on: the one nearest his aim that the viewer
## can see too.
func _prey(u, aim: Vector3):
	var best = null
	var reach := DroneDruidKit.radius(u)
	for e in Game.units:
		if not is_instance_valid(e) or not e.is_champion or not e.alive or not e.targetable or e.team == u.team or e.team == Game.TEAM_NEUTRAL:
			continue
		if Game.flat_dist(e.global_position, u.global_position) > reach or not AbilityFx.viewer_sees(e):
			continue
		if best == null or Game.flat_dist(e.global_position, aim) < Game.flat_dist(best.global_position, aim):
			best = e
	return best


## Basic attack: three of the brood he has out, flown off the staff.
func bolt(node: Node3D, _rec: Dictionary, u) -> void:
	var brood := _out(u)
	var spin := HandShots.spinner(node, 5.0)
	var at := [Vector3(0, 0.02, 0.18), Vector3(-0.16, 0.05, -0.1), Vector3(0.16, -0.03, -0.16)]
	for i in 3:
		var bug := Node3D.new()
		bug.position = at[i]
		bug.rotation.y = 0.0
		(node if i == 0 else spin).add_child(bug)
		_bug(bug, brood, 0.42 if i == 0 else 0.3)
	HandShots.threads(node, StrandFx.tint(_light(brood)), 3, 0.1, 0.85, 0.12, {"wriggle": 0.12, "wriggle_size": 3.0})


## Which brood `u` has out.
func _out(u) -> int:
	return int(u.druid_brood) if u != null and is_instance_valid(u) and "druid_brood" in u else 0


## One of the brood under `node`, flying the way it faces.
func _bug(node: Node3D, brood: int, size: float) -> void:
	FlockFx.fly(node, _mesh(brood), [INK.to_html() if brood < 2 else SHELL[0].to_html(), _light(brood).to_html(), _light(brood).to_html()],
		[[Vector3.ZERO, Vector3(0, 0, 3), Vector3(0, 0, 6), 0.0, HandShots.FLIGHT]], size, {"life": HandShots.FLIGHT, "bob": 0.0, "strength": 0.0})


func loose(f: Node3D, _rec: Dictionary, u) -> void:
	HandShots.hoop(f, StrandFx.tint(_light(_out(u))), 0.3)
	AbilityFx.particles(f, {"tex": "dot", "col": HONEY, "sphere": 0.08, "amount": 7, "life": 0.4, "speed": 1.6, "dir": Vector3.BACK, "spread": 70.0, "size": 0.09, "once": true})


func landed(root: Node3D, _rec: Dictionary, u) -> void:
	var brood := _out(u)
	var lie := Node3D.new()
	lie.position.y = -0.4
	root.add_child(lie)
	_swarm(lie, brood, 4, 0.42, 0.3, 0.55)
	HandShots.burst(root, StrandFx.tint(_light(brood)), 6, 0.45, 0.1, 0.26, -0.6)
