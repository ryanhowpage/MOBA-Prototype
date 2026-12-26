class_name ItemProcFx
extends RefCounted
## What item passives look like when they go off: razor wire that snaps shut on
## an attacker, armor blown outward, a blade's cut. Every one is a real thing
## that stands up off the deck and is gone within about a second, because most
## of them go off again and again. visuals/fx_kits/item.gd calls draw() for the
## "item:" keys that inventory.gd sends as "ability_hit" events; the items'
## active abilities are in that kit.

const STEEL := Color("66788C")
const DARK := Color("2E3642")
const BRASS := Color("B98A3C")
const SMOKE := [Color("3A3530"), Color("8F867A")]

## The ones on their own holder: they ride along and end if that Voyager falls.
const ON_HOLDER := ["dielectric_scope", "lifeline_tracer", "bailout_harness", "reactive_ablative", "unyielding_core",
	"ghost_vane", "reaper_coil", "slipguard_blade", "arcguard_blade", "scorch_mantle", "leech_furnace"]
## Of those, the ones that point where the holder faces.
const FACING := ["bailout_harness", "ghost_vane"]


## Draws item `id` going off at `root`, which stands at the feet of whoever it
## happens to. `way` is the direction the hit came in, `sc` that body's size.
## False when there is nothing to draw for `id`.
static func draw(id: String, root: Node3D, rec: Dictionary, sc: float, way := Vector3.BACK) -> bool:
	var c: Color = rec.color
	var a: Color = rec.accent
	var chest := Vector3(0, 1.0 * sc, 0)
	match id:
		"razorwire_plating":
			_razorwire(root, c, sc)
		"frostbound_hull":
			RiseFx.up(root, RiseFx.crystal(), c.darkened(0.45), Color("F2FFFF"), RiseFx.ring(6, 0.64 * sc, Vector3(0.28, 0.72, 0.28) * sc, 0.42, 0.0, 0.5), 0.85, 0.45)
			PuffFx.burst(root, c.darkened(0.3), Color("F4FFFF"), PuffFx.ring(8, 0.45 * sc, 0.8 * sc, 1.3, 0.35), 0.85, 0.35, {"rise": 0.1})
			AbilityFx.particles(root, {"tex": "flake", "col": Color(1.2, 1.4, 1.45), "size": 0.12, "amount": 10, "life": 0.7, "sphere": 0.35,
				"pos": chest, "dir": Vector3.UP, "spread": 90.0, "speed": 1.4, "gravity": Vector3(0, -3, 0), "once": true})
		"igniter_cell":
			FlameFx.light(root, ["C4420A", "FFA51E", "FFF3B0"], FlameFx.ring(5, 0.42 * sc, 0.6 * sc, 0.95 * sc), 0.5)
			_sparks(root, chest, Color(2.0, 1.4, 0.4), 12, 3.2)
		"thermite_codex":
			# White-hot metal spat up and out of the wound.
			FlameFx.light(root, ["E86A08", "FFD85A", "FFFFFF"], [[Vector3(-0.1, 0.3, 0.4) * sc, 0.7 * sc, 1.35 * sc, 0.0], [Vector3(0.3, 0.2, 0.3) * sc, 0.5 * sc, 1.0 * sc, 0.05], [Vector3(-0.42, 0.2, 0.0) * sc, 0.5 * sc, 1.5 * sc, 0.03]], 0.6)
			SprayFx.burst(root, MoltenFx.drop(), 30, Vector3(0, 0.9 * sc, 0.2 * sc), 0.15, 2.6, 4.6, 0.11 * sc, 0.75,
				{"cold": Color("4A2A12"), "hot": Color("FFE9A0"), "splat": 0.8, "glow": 3.0, "cool": 0.6})
			PuffFx.burst(root, SMOKE[0], SMOKE[1], [[Vector3(0, 1.3 * sc, -0.1), Vector3(0.3, 1.5, 0), 0.8 * sc, 0.12], [Vector3(0.1, 1.2 * sc, -0.2), Vector3(-0.5, 1.2, 0), 0.65 * sc, 0.2]], 0.7, 0.4)
		"pyre_matrix":
			# Two tongues of violet fire wind up the body.
			RibbonFx.strands(root, ["8420A8", "FF8F2A", "FFF2C8"], [RibbonFx.coil(0.66 * sc, 1.15, 0.08, 1.9 * sc, 0.4, -0.3 * sc), RibbonFx.coil(0.66 * sc, 1.15, 0.08, 1.9 * sc, 0.4 + PI, -0.3 * sc)],
				0.42 * sc, 0.26, 0.12, 0.35)
			FlameFx.light(root, ["8420A8", "FF8F2A", "FFF2C8"], FlameFx.ring(4, 0.34 * sc, 0.5 * sc, 0.6 * sc, 0.1), 0.5)
		"primer_gauntlet":
			RayFx.light(root, StrandFx.tint(c), [[chest - way * 1.5 * sc, way * 1.5 * sc, 0.55 * sc, 0.0]], 0.2, {"taper": -0.6})
			for i in 2:
				RayFx.hoop(root, chest + way * (0.35 * i - 0.25) * sc, way, a if i == 0 else c, (0.95 - 0.3 * i) * sc, 0.34 + 0.1 * i, 0.14)
			TossFx.fling(root, TossFx.shard(), STEEL, c, 7, chest, {"aim": way, "out": 4.6, "up": 2.4, "size": 0.2 * sc, "heat": 0.7, "life": 0.7})
			PuffFx.burst(root, STEEL, Color("DDE8EC"), _gust(chest, way, 5, 3.4, 0.6 * sc), 0.5, 0.35)
		"static_primer":
			var bolts := ArcFx.cage(6, 0.72 * sc, 1.75 * sc, 0.4 * sc)
			bolts.append_array(ArcFx.crawl(4, 1.15 * sc, 0.32, 0.35))
			ArcFx.strike(root, [a.darkened(0.25), c, "FFFFFF"], bolts, 0.5, 0.25)
			PaneFx.pool(root, a, 1.3 * sc, 0.4, 0.5)
			_sparks(root, chest, Color(1.9, 1.8, 0.7), 10, 3.6)
		"inertia_plating":
			_ram(root, c, a, sc, way)
		"spin_up_barrel":
			# Goes off with every shot at full stacks, so it stays small.
			var lines := []
			var side := way.cross(Vector3.UP)
			for i in 3:
				var off := side * (0.2 * (i - 1)) + Vector3(0, 0.14 * (RiseFx.odd(i * 3) - 0.5), 0)
				lines.append([chest + off * sc - way * 1.1 * sc, way * 1.9 * sc, 0.2 * sc, 0.035 * i])
			RayFx.light(root, StrandFx.tint(c), lines, 0.14, {"taper": 0.4})
			TossFx.fling(root, TossFx.casing(), BRASS, c, 4, chest, {"out": 1.9, "up": 3.0, "size": 0.15 * sc, "heat": 0.35, "life": 0.55, "metal": 0.8})
		"ricochet_coilgun":
			RayFx.light(root, StrandFx.tint(c), [[chest - way * 2.0 * sc, way * 2.0 * sc, 0.32 * sc, 0.0]], 0.2, {"taper": -0.5})
			for i in 3:
				RayFx.hoop(root, chest - way * (0.45 + 0.42 * i) * sc, way, a, (0.34 + 0.07 * i) * sc, 0.3 + 0.05 * i, 0.12)
			TossFx.fling(root, TossFx.shard(), STEEL, a, 6, chest, {"aim": way.rotated(Vector3.UP, 0.9), "out": 4.8, "up": 2.8, "size": 0.18 * sc, "heat": 1.0, "life": 0.65, "metal": 0.6})
			_sparks(root, chest, Color(1.7, 1.9, 0.6), 12, 4.2)
		"cutthroat_edge":
			var hand := _turned(root, chest - way * 0.35 * sc, way, 0.75)
			RibbonFx.slash(hand, [c.darkened(0.5), c, "FFFFFF"], 1.45 * sc, 0.5 * sc, -1.7, 1.7, 0.09, 0.08, 0.26)
			PaneFx.up(root, PaneFx.shard(), _glass(c), PaneFx.splinters(7, chest, 0.34 * sc, 0.06), 0.45, {"fly": 1.7, "glass": 0.7})
			PuffFx.burst(root, c.darkened(0.75), c.darkened(0.2), _gust(chest, way, 4, 2.6, 0.55 * sc), 0.5, 0.4)
		"nightfall_shard":
			# Shards fall in from all sides, meet and burst.
			OrbitFx.hang(root, RiseFx.crystal(), Color("1D1030"), c, OrbitFx.ring(6, 0.22 * sc, 0.65 * sc, Vector3(0.2, 0.7, 0.2) * sc, 0.0, 0.2, 0.25), 0.3,
				{"from_r": 8.0, "from_y": 0.4, "whirl": 2.0, "enter": 0.22, "leave": 0.05, "glow": 0.9, "bob": 0.0, "near": 1.0})
			PaneFx.up(root, PaneFx.shard(), _glass(c), PaneFx.splinters(11, chest, 0.5 * sc, 0.22), 0.5, {"fly": 2.0, "glass": 0.85})
			PuffFx.burst(root, Color("150A26"), c.darkened(0.25), PuffFx.ring(6, 0.25 * sc, 0.75 * sc, 1.6, 1.4, 0.2), 0.6, 0.5)
			PaneFx.pool(root, c, 1.4 * sc, 0.7, 0.45)
		"hairtrigger_carbine":
			_target_lock(root, c, a, sc)
		"gravlock_bulwark":
			_clamps(root, c, sc)
		"starlight_censer":
			_stars(root, a, c, sc, 6, 0.95, true)
			PuffFx.burst(root, c.darkened(0.35), c.lightened(0.55), PuffFx.ring(6, 0.35 * sc, 0.7 * sc, 0.9, 0.9), 0.75, 0.3, {"rise": 0.5})
		"anchor_bond":
			_anchor(root, a, sc)
		"dielectric_scope":
			PaneFx.up(root, PaneFx.hex(), _glass(c), PaneFx.dome(1.12 * sc, 0.62 * sc, Vector3(0, 0.1, 0), 0.18), 1.0, {"glass": 0.24, "edge": 1.1, "leave": 0.35})
			ArcFx.strike(root, [a.darkened(0.45), a, "FFFFFF"], ArcFx.cage(7, 1.2 * sc, 1.9 * sc, 0.34 * sc, 0.4, 0.12), 0.5, 0.35)
			PaneFx.pool(root, c, 1.5 * sc, 0.8, 0.4)
		"lifeline_tracer":
			_heartbeat(root, a, c, sc)
		"bailout_harness":
			_bailout(root, c, a, sc)
		"reactive_ablative":
			_reactive(root, c, a, sc, param(id, "radius", 3.5))
		"unyielding_core":
			OrbitFx.hang(root, RiseFx.plate(), STEEL, c, OrbitFx.ring(6, 0.9 * sc, 0.2 * sc, Vector3(0.72, 1.15, 0.72) * sc, 0.0, 0.0), 1.05,
				{"from_r": 2.3, "from_y": 0.0, "to_r": 1.5, "to_y": 0.0, "enter": 0.16, "leave": 0.24, "spin": 0.0, "bob": 0.0, "glow": 0.35, "trim": 0.8, "metal": 0.4})
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [_hoop_at(0.98 * sc, 0.45 * sc, 0.16, 0.12), _hoop_at(0.98 * sc, 1.05 * sc, 0.12, 0.12)], 0.8, {"beads": 5.0, "spin": 1.5})
			_grind(root, 0.95 * sc, Color(1.5, 1.7, 1.2), 14)
		"ghost_vane":
			var vanes := []
			for i in 4:
				var s := -1.0 if i % 2 == 0 else 1.0
				var tip := Basis(Vector3.UP, s * (0.35 + 0.4 * (i / 2))) * Basis(Vector3.BACK, -s * (0.65 + 0.55 * (i / 2)))
				vanes.append([Transform3D(tip * Basis.from_scale(Vector3(0.42, 1.25 - 0.3 * (i / 2), 1.0) * sc), Vector3(s * 0.14, 0.95 - 0.15 * (i / 2), -0.3) * sc), 0.05 * (i / 2)])
			PaneFx.up(root, PaneFx.sail(), _glass(c.lerp(a, 0.4)), vanes, 1.0, {"unfold": 0.5, "glass": 0.45, "leave": 0.4})
			PuffFx.burst(root, c.darkened(0.45), a, _gust(Vector3(0, 0.5 * sc, -0.2 * sc), Vector3.FORWARD, 8, 3.2, 0.75 * sc), 0.85, 0.35, {"rise": 0.3})
		"reaper_coil":
			_reap(root, c, a, sc)
		"slipguard_blade":
			OrbitFx.hang(root, _blade(), STEEL, c, OrbitFx.ring(5, 0.95 * sc, 0.3 * sc, Vector3(1.0, 1.2, 1.0) * sc, 0.0, 0.1), 0.95,
				{"from_r": 0.3, "to_r": 1.5, "spin": 5.5, "enter": 0.18, "leave": 0.22, "bob": 0.03, "glow": 0.5, "trim": 0.75, "metal": 0.6})
			PuffFx.burst(root, c.darkened(0.45), a, PuffFx.ring(7, 0.6 * sc, 0.7 * sc, 1.0, 0.3), 0.75, 0.3)
		"arcguard_blade":
			_arc_blades(root, c, a, sc)
		"scorch_mantle":
			var r := param(id, "radius", 3.0)
			FlameFx.light(root, ["B8380A", "FF9A1E", "FFEFA8"], FlameFx.ring(16, r * 0.88, 0.85, 1.05), 0.62, Vector2.ZERO, false)
			PaneFx.pool(root, c, r, 0.6, 0.18)
			_grind(root, r * 0.9, Color(1.9, 1.1, 0.3), 12)
		"leech_furnace":
			var r := param(id, "radius", 3.5)
			FlameFx.light(root, ["0E6E5C", c, "E8FFF2"], FlameFx.ring(15, r * 0.9, 0.8, 0.95), 0.6, Vector2.ZERO, false)
			# What it burns comes back to its holder.
			StrandFx.up(root, StrandFx.arc(0.7), StrandFx.tint(a), [_hoop_at(r * 0.85, 0.35, 0.16, 0.1, 0.5), _hoop_at(r * 0.85, 0.5, 0.13, 0.14, 2.6), _hoop_at(r * 0.85, 0.42, 0.16, 0.18, 4.7)],
				0.55, {"swell": Vector2(1.0, 0.16), "spin": 2.4, "climb": 0.6, "wisp": 0.4})
			PaneFx.pool(root, c, r, 0.5, 0.14)
		_:
			return false
	return true


## A number from item `id`'s own data, so a radius here is always the real one.
static func param(id: String, key: String, fallback: float) -> float:
	var it := item(id)
	return it.param(key, fallback) if it != null else fallback


static var _items := {}


static func item(id: String) -> ItemData:
	if _items.is_empty():
		for it: ItemData in Shop.all_items():
			_items[it.id] = it
	return _items.get(id)


# --------------------------------------------------------------- the big ones

## Two loops of barbed wire whip in and bite.
static func _razorwire(root: Node3D, c: Color, sc: float) -> void:
	var cage := Node3D.new()
	root.add_child(cage)
	cage.position.y = 1.0 * sc
	for k in 3:
		var loop := Node3D.new()
		loop.rotation = Vector3(0.42 * (k - 1), 0.0, 0.3 * (1 - k))
		loop.position.y = 0.26 * (k - 1) * sc
		cage.add_child(loop)
		var wire := TorusMesh.new()
		wire.inner_radius = 0.67 * sc
		wire.outer_radius = 0.72 * sc
		wire.rings = 28
		wire.ring_segments = 6
		AbilityFx._mesh(loop, wire, DarkRelay.hull_mat(STEEL), Vector3.ZERO, Vector3.ZERO)
		OrbitFx.hang(loop, _barb(), STEEL, c, OrbitFx.ring(9, 0.7 * sc, -0.11 * sc, Vector3.ONE * 0.24 * sc, 0.0, 0.15), 0.62,
			{"spin": 4.0 if k % 2 == 0 else -4.0, "enter": 0.02, "leave": 0.1, "from_r": 1.0, "from_y": 0.0, "to_y": 0.0, "near": 1.0, "bob": 0.0, "glow": 0.6, "trim": 0.5, "metal": 0.6})
	cage.scale = Vector3.ONE * 1.9
	var tw := cage.create_tween()
	tw.tween_property(cage, "scale", Vector3(0.86, 0.95, 0.86), 0.13).set_ease(Tween.EASE_IN)
	tw.tween_property(cage, "scale", Vector3.ONE, 0.08)
	tw.tween_interval(0.28)
	tw.tween_property(cage, "scale", Vector3(1.5, 0.02, 1.5), 0.13).set_ease(Tween.EASE_IN)
	tw.tween_callback(cage.queue_free)
	TossFx.fling(root, TossFx.shard(), STEEL, c, 6, Vector3(0, 1.0 * sc, 0), {"out": 3.0, "up": 2.6, "size": 0.14 * sc, "heat": 0.5, "delay": 0.13, "life": 0.6, "metal": 0.6})


## The weight of a full-speed body: deck torn up and dust driven on ahead.
static func _ram(root: Node3D, c: Color, a: Color, sc: float, way: Vector3) -> void:
	var torn := []
	var face := atan2(way.x, way.z)
	for i in 5:
		var turn := face + 0.42 * (i - 2)
		var out := Vector3(sin(turn), 0, cos(turn))
		var low := 1.0 - 0.45 * maxf(out.z, 0.0)
		torn.append([Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.55) * Basis.from_scale(Vector3(0.8, 0.9 * low * (0.8 + 0.4 * RiseFx.odd(i)), 0.9) * sc), out * 0.85 * sc), 0.03 * absf(i - 2)])
	RiseFx.up(root, RiseFx.slab(), Color("59616F"), c, torn, 0.8, 0.3, 0.8)
	PuffFx.burst(root, Color("6A727C"), Color("DCE6EA"), _gust(Vector3(0, 0.4 * sc, 0), way, 9, 4.6, 0.95 * sc), 0.75, 0.5)
	var lines := []
	for i in 4:
		var side := way.cross(Vector3.UP) * (0.3 * (i - 1.5))
		lines.append([Vector3(0, (0.6 + 0.35 * RiseFx.odd(i * 3)) * sc, 0) + side * sc - way * 1.7 * sc, way * 1.9 * sc, 0.2 * sc, 0.02 * i])
	RayFx.light(root, StrandFx.tint(a.lerp(c, 0.4)), lines, 0.22, {"taper": -0.4})


## Corner brackets snap shut on the target.
static func _target_lock(root: Node3D, c: Color, a: Color, sc: float) -> void:
	var frame := Node3D.new()
	root.add_child(frame)
	frame.position.y = 1.0 * sc
	var pieces := []
	var lean := StrandFx.facing(Vector3.ZERO, 1.0).basis
	for i in 4:
		var turn := Basis(Vector3.BACK, PI * 0.5 * i)
		pieces.append([Transform3D(lean * turn * Basis.from_scale(Vector3.ONE * 0.9 * sc), lean * turn * Vector3(-0.82, -0.82, 0) * sc), 0.0, 0.13 * sc])
	var corner := StrandFx.sign_of("item_bracket", [Vector2(0, 0.55), Vector2(0, 0), Vector2(0.55, 0)], false)
	StrandFx.up(frame, corner, StrandFx.tint(a), pieces, 0.7, {"taper": 0.0, "strength": 1.3})
	RayFx.hoop(root, Vector3(0, 1.0 * sc, 0), lean.z, c, 0.42 * sc, 0.5, 0.1)
	frame.scale = Vector3.ONE * 2.0
	var tw := frame.create_tween()
	tw.tween_property(frame, "scale", Vector3.ONE * 0.88, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_property(frame, "scale", Vector3.ONE, 0.09)
	_sparks(root, Vector3(0, 1.1 * sc, 0.2), Color(1.8, 1.3, 0.5), 9, 3.0)


## Steel jaws come up through the deck and hold both feet down.
static func _clamps(root: Node3D, c: Color, sc: float) -> void:
	RiseFx.up(root, GearFx.jaw(), STEEL, c, RiseFx.ring(5, 0.72 * sc, Vector3(0.8, 0.85, 0.8) * sc, 0.0, 0.0, 0.0), 0.85, 0.4, 0.75)
	var pull := []
	for i in 6:
		var t := TAU * i / 6.0 + 0.3
		pull.append([Transform3D(Basis.from_scale(Vector3(1, 1.1 * sc, 1)), Vector3(sin(t) * 0.62, 0.15, cos(t) * 0.62) * sc), 0.04 * i, 0.12 * sc])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(c), pull, 0.55, {"climb": -1.1, "beads": 3.0, "bead_speed": -3.0})
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [_hoop_at(1.5 * sc, 0.5 * sc, 0.16, 0.0), _hoop_at(1.5 * sc, 0.25 * sc, 0.2, 0.1)], 0.5, {"swell": Vector2(1.0, 0.42), "climb": -0.4})
	PuffFx.burst(root, Color("59616F"), Color("C9D6D8"), PuffFx.ring(9, 0.75 * sc, 0.65 * sc, 1.1, 0.25), 0.7, 0.45, {"rise": 0.0})
	_grind(root, 0.75 * sc, Color(1.4, 1.7, 1.2), 10)


## `count` solid stars about `c`: shaken down over an enemy, or rising around
## an ally.
static func _stars(root: Node3D, body: Color, light: Color, sc: float, count: int, life: float, fall: bool) -> void:
	OrbitFx.hang(root, _star(), body, body.lerp(Color.WHITE, 0.4), OrbitFx.ring(count, 0.75 * sc, (0.35 if fall else 0.75) * sc, Vector3.ONE * 0.36 * sc, 0.0, 0.4, 0.25 * sc), life,
		{"from_r": 0.8, "from_y": 1.3 * sc if fall else -0.7 * sc, "to_y": -0.3 * sc if fall else 0.7 * sc, "spin": 1.6, "tumble": 2.5, "enter": 0.35, "leave": 0.2, "glow": 1.1, "near": 1.0})
	AbilityFx.particles(root, {"tex": "spark", "col": light.lightened(0.4) * 1.3, "size": 0.09, "amount": 16, "life": 0.8, "sphere": 0.6 * sc, "pos": Vector3(0, 1.2 * sc, 0),
		"dir": Vector3.DOWN if fall else Vector3.UP, "spread": 25.0, "speed": 0.9, "gravity": Vector3.ZERO, "once": true})


## Starlight Censer healing an ally: incense winds up around them with its stars.
static func censer_heal(root: Node3D, c: Color, a: Color, sc: float) -> void:
	_stars(root, a, c, sc, 5, 0.95, false)
	StrandFx.up(root, StrandFx.helix(1.3, 0.7), StrandFx.tint(c), [[Transform3D(Basis.from_scale(Vector3(0.7, 1.9, 0.7) * sc), Vector3.ZERO), 0.0, 0.26 * sc],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.7, 1.7, 0.7) * sc), Vector3.ZERO), 0.08, 0.2 * sc]], 0.95, {"draw_time": 0.3, "wisp": 0.7, "spin": 2.0})
	PuffFx.burst(root, c.darkened(0.25), c.lightened(0.6), PuffFx.ring(5, 0.5 * sc, 0.6 * sc, 0.3, 1.0), 0.9, 0.22, {"rise": 0.8})
	PaneFx.pool(root, c, 1.2 * sc, 0.8, 0.35)


## A ship's anchor bites into the deck behind the ally.
static func _anchor(root: Node3D, a: Color, sc: float) -> void:
	var at := Vector3(-0.95, 0, -0.05) * sc
	var mesh := RiseFx.cut("item_anchor", PackedVector2Array([Vector2(0, 0), Vector2(-0.34, 0.16), Vector2(-0.46, 0.42), Vector2(-0.34, 0.36), Vector2(-0.24, 0.27),
		Vector2(-0.07, 0.2), Vector2(-0.07, 0.68), Vector2(-0.3, 0.68), Vector2(-0.3, 0.78), Vector2(-0.07, 0.78), Vector2(-0.12, 0.9), Vector2(0, 1.0),
		Vector2(0.12, 0.9), Vector2(0.07, 0.78), Vector2(0.3, 0.78), Vector2(0.3, 0.68), Vector2(0.07, 0.68), Vector2(0.07, 0.2), Vector2(0.24, 0.27), Vector2(0.34, 0.36), Vector2(0.46, 0.42), Vector2(0.34, 0.16)]), 0.14)
	var hook := GearFx.prop(root, mesh, STEEL, Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.18) * Basis.from_scale(Vector3(1.5, 1.45, 1.5) * sc), at + Vector3(0, 2.2 * sc, 0)))
	var tw := hook.create_tween()
	tw.tween_property(hook, "position:y", -0.12 * sc, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.62)
	tw.tween_property(hook, "position:y", -1.6 * sc, 0.16)
	var foot := PuffFx.ring(7, 0.3 * sc, 0.65 * sc, 1.7, 0.7, 0.15)
	for p in foot:
		p[0] += at
	PuffFx.burst(root, Color("6A727C"), Color("DCE6EA"), foot, 0.6, 0.45)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(a), [_hoop_at(0.8 * sc, 0.55 * sc, 0.18, 0.16), _hoop_at(0.8 * sc, 1.0 * sc, 0.13, 0.22)], 0.75, {"beads": 4.0, "spin": 1.6})


## The trace of a heart that nearly stopped runs round the body, then races.
static func _heartbeat(root: Node3D, pulse: Color, c: Color, sc: float) -> void:
	StrandFx.up(root, _trace(), StrandFx.tint(pulse), [[Transform3D(Basis.from_scale(Vector3(0.95, 0.8, 0.95) * sc), Vector3(0, 0.95 * sc, 0)), 0.0, 0.2 * sc],
		[Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(1.15, 1.0, 1.15) * sc), Vector3(0, 0.95 * sc, 0)), 0.3, 0.15 * sc]], 0.8, {"draw_time": 0.32, "taper": 0.0, "spin": 1.4, "strength": 1.3})
	StrandFx.up(root, StrandFx.helix(1.0, 0.8), StrandFx.tint(c), [[Transform3D(Basis.from_scale(Vector3(0.6, 1.8, 0.6) * sc), Vector3.ZERO), 0.1, 0.24 * sc], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.6, 1.6, 0.6) * sc), Vector3.ZERO), 0.18, 0.2 * sc]],
		0.85, {"draw_time": 0.3, "wisp": 0.4, "spin": 2.5})
	PuffFx.burst(root, c.darkened(0.45), c.lightened(0.6), PuffFx.ring(7, 0.5 * sc, 0.65 * sc, 1.5, 0.5), 0.65, 0.3)
	PaneFx.pool(root, pulse, 1.4 * sc, 0.8, 0.4)


## The harness fires: two jets under the arms and the straps thrown off.
static func _bailout(root: Node3D, c: Color, a: Color, sc: float) -> void:
	var jets := []
	for s: float in [-1.0, 1.0]:
		var from := Vector3(s * 0.3, 1.2, -0.28) * sc
		jets.append([from, 0.7 * sc, 1.9 * sc, 0.0, Vector3(s * 0.22, -0.45, -0.85).normalized()])
		jets.append([from, 0.45 * sc, 1.2 * sc, 0.06, Vector3(s * 0.1, -0.5, -0.8).normalized()])
		RayFx.hoop(root, from + Vector3(0, -0.2, -0.15) * sc, Vector3(0, -0.75, -0.65).normalized(), a, 0.4 * sc, 0.35, 0.1)
	FlameFx.light(root, [c.darkened(0.3), a.lerp(c, 0.25), "FFFFFF"], jets, 0.85, Vector2.ZERO, false)
	PuffFx.burst(root, Color("6E6780"), Color("F2EEFA"), _gust(Vector3(0, 0.15 * sc, -0.8 * sc), Vector3.FORWARD, 8, 3.6, 0.8 * sc), 0.8, 0.3)
	TossFx.fling(root, GearFx.nut(), STEEL, a, 6, Vector3(0, 1.2 * sc, -0.1), {"out": 3.0, "up": 3.2, "size": 0.15 * sc, "heat": 0.4, "life": 0.7, "metal": 0.7})


## Every plate of the hull blown outward at once, as far as it hits.
static func _reactive(root: Node3D, c: Color, a: Color, sc: float, r: float) -> void:
	TossFx.fling(root, RiseFx.plate(), STEEL, c, 10, Vector3(0, 0.6 * sc, 0), {"out": r * 1.5, "up": 3.0, "size": 0.55 * sc, "heat": 0.35, "ring": 0.5, "life": 0.95, "metal": 0.5})
	FlameFx.light(root, ["C4520A", a.lerp(Color("FFB02E"), 0.6), "FFFFE8"], FlameFx.ring(9, 0.75 * sc, 0.95 * sc, 1.0 * sc), 0.36, Vector2.ZERO, false)
	PuffFx.burst(root, Color("4A4F50"), Color("CDD8D2"), PuffFx.ring(18, r * 0.3, 1.15, r * 2.0, 0.55), 0.85, 0.5)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [_hoop_at(r * 0.96, 0.4, 0.3, 0.0)], 0.4, {"swell": Vector2(0.2, 1.0)})
	PaneFx.pool(root, a, r, 0.45, 0.5)
	_sparks(root, Vector3(0, 0.8 * sc, 0), Color(2.0, 1.6, 0.6), 18, 6.0)


## Two scythe blades come round once and what they reaped flows in.
static func _reap(root: Node3D, c: Color, a: Color, sc: float) -> void:
	var scythe := RiseFx.cut("item_scythe", PackedVector2Array([Vector2(-0.08, 0), Vector2(0.1, 0.0), Vector2(0.12, 0.45), Vector2(0.34, 0.72), Vector2(0.78, 0.86), Vector2(0.3, 0.98), Vector2(-0.02, 0.78), Vector2(-0.1, 0.4)]), 0.08, 0.4)
	OrbitFx.hang(root, scythe, DARK, c, OrbitFx.ring(3, 1.0 * sc, 0.35 * sc, Vector3.ONE * 1.35 * sc, 0.0, 0.0), 0.8,
		{"spin": -8.0, "from_r": 1.7, "to_r": 0.3, "enter": 0.15, "leave": 0.25, "bob": 0.0, "glow": 0.3, "trim": 0.82, "metal": 0.6})
	RibbonFx.slash(_turned(root, Vector3(0, 0.95 * sc, 0), Vector3.BACK, 0.12), [c.darkened(0.5), c, "F6ECFF"], 1.5 * sc, 0.42 * sc, 0.0, TAU * 0.95, 0.3, 0.05, 0.3)
	var souls := []
	for i in 5:
		souls.append(_hoop_at(1.7 * sc, (0.5 + 0.25 * i) * sc, 0.2 * sc, 0.06 * i, TAU * i / 5.0))
	StrandFx.up(root, StrandFx.arc(0.9), StrandFx.tint(a), souls, 0.7, {"swell": Vector2(1.0, 0.12), "spin": 3.0, "wisp": 0.5})
	PuffFx.burst(root, Color("1A0E2A"), c.darkened(0.2), PuffFx.ring(7, 0.8 * sc, 0.7 * sc, 0.7, 0.4), 0.75, 0.4)


## Five blades stand up in the deck with lightning strung between them.
static func _arc_blades(root: Node3D, c: Color, a: Color, sc: float) -> void:
	var r := 1.05 * sc
	RiseFx.up(root, _blade(), STEEL, c, RiseFx.ring(5, r, Vector3(0.75, 1.3, 0.75) * sc, 0.14, 0.0, 0.0), 0.95, 0.5, 0.75)
	var bolts := []
	for i in 5:
		var t0 := TAU * i / 5.0
		var t1 := TAU * (i + 1) / 5.0
		for k in 2:
			var y := (0.55 + 0.5 * k) * sc
			var out := r * (1.0 + 0.09 * k)
			bolts.append([Vector3(sin(t0) * out, y * (1.0 - 0.3 * maxf(cos(t0), 0.0)), cos(t0) * out), Vector3(sin(t1) * out, y * (1.0 - 0.3 * maxf(cos(t1), 0.0)), cos(t1) * out), 0.3 * sc, 0.1 + 0.03 * i])
	ArcFx.strike(root, [a.darkened(0.45), a, "FFFFFF"], bolts, 0.65, 0.35)
	PaneFx.pool(root, a, 1.4 * sc, 0.8, 0.35)


# ------------------------------------------------------------------- helpers

## Hull glass in `c`, for PaneFx.
static func _glass(c: Color) -> Array:
	return [c.darkened(0.6), c, c.lightened(0.75)]


static func _hoop_at(r: float, y: float, width: float, delay := 0.0, turn := 0.0) -> Array:
	return [Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0)), delay, width]


## Puffs blown along `way`.
static func _gust(at: Vector3, way: Vector3, count: int, speed: float, size: float) -> Array:
	var out := []
	var side := way.cross(Vector3.UP)
	for i in count:
		var s := 2.0 * RiseFx.odd(i * 3 + count) - 1.0
		out.append([at + side * s * 0.35 + Vector3(0, 0.25 * (RiseFx.odd(i * 5) - 0.5), 0), way * speed * (0.5 + 0.7 * RiseFx.odd(i * 7)) + side * s * speed * 0.35 + Vector3.UP * 0.7 * RiseFx.odd(i * 11),
			size * (0.75 + 0.5 * RiseFx.odd(i * 2 + 1)), 0.03 * RiseFx.odd(i * 13)])
	return out


## A node at `at` facing `way` with +Z, rolled by `roll`.
static func _turned(root: Node3D, at: Vector3, way: Vector3, roll: float) -> Node3D:
	var n := Node3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, roll), at)
	root.add_child(n)
	return n


static func _sparks(root: Node3D, at: Vector3, col: Color, count: int, speed: float) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": col, "size": 0.09, "amount": count, "life": 0.45, "sphere": 0.1, "pos": at,
		"dir": Vector3.UP, "spread": 110.0, "speed": speed, "gravity": Vector3(0, -9, 0), "once": true})


static func _grind(root: Node3D, r: float, col: Color, count: int) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": col, "size": 0.08, "amount": count, "life": 0.45, "ring": [r * 0.9, r],
		"dir": Vector3.UP, "spread": 40.0, "speed": 3.0, "gravity": Vector3(0, -9, 0), "pos": Vector3(0, 0.1, 0), "once": true})


static func _barb() -> ArrayMesh:
	return RiseFx.cut("item_barb", PackedVector2Array([Vector2(0, 0), Vector2(-0.12, 0.38), Vector2(-0.5, 0.5), Vector2(-0.12, 0.62), Vector2(0, 1.0), Vector2(0.12, 0.62), Vector2(0.5, 0.5), Vector2(0.12, 0.38)]), 0.16)


static func _blade() -> ArrayMesh:
	return RiseFx.cut("item_blade", PackedVector2Array([Vector2(-0.07, 0), Vector2(-0.07, 0.14), Vector2(-0.2, 0.18), Vector2(-0.13, 0.26), Vector2(-0.15, 0.72), Vector2(0.06, 1.0), Vector2(0.13, 0.7), Vector2(0.13, 0.26), Vector2(0.2, 0.18), Vector2(0.07, 0.14), Vector2(0.07, 0)]), 0.1, 0.3)


static func _star() -> ArrayMesh:
	var rim := PackedVector2Array()
	for i in 10:
		var t := TAU * i / 10.0
		rim.append(Vector2(sin(t), cos(t)) * (0.5 if i % 2 == 0 else 0.22) + Vector2(0, 0.5))
	return RiseFx.cut("item_star", rim, 0.2)


## One heartbeat after another drawn round a circle, one unit in radius.
static func _trace() -> ArrayMesh:
	if not StrandFx._meshes.has("item_trace"):
		var pts := []
		var beat := [0.0, 0.0, 0.0, 0.1, 0.0, -0.14, 0.62, -0.3, 0.0, 0.14, 0.0, 0.0]
		for i in 48:
			var t := TAU * i / 48.0
			pts.append(Vector3(sin(t), beat[i % beat.size()], cos(t)))
		pts.append(pts[0])
		StrandFx._meshes["item_trace"] = StrandFx.strip(pts)
	return StrandFx._meshes["item_trace"]
