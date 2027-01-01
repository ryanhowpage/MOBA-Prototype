class_name BloomFx
extends FxKit
## Bloom's effects: a garden that comes up through the deck. A bud rides on
## whoever is grafted and flowers open around them when it blooms, a hedge
## stands across a lane, puffballs smoke one out, and Verdant Ring keeps a whole
## bed in flower. What the kit leaves in the world (abilities/kits/bloom_kit.gd)
## is drawn here too: bud(), hedge() and ring(), called each frame with the
## zone. A skin's own effects override bud_look(), hedge_look() and ring_look().

const STEM := Color("3E5A1C")
const LEAF := Color("B4E04E")
const PINK := Color("B5307A")
const BLUSH := Color("FFA8D6")
const POLLEN := Color("FFF08A")
const WOOD := Color("4B3423")
const SAPWOOD := Color("B8915C")
const CAP := Color("E07AC0")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/bloom.gdshader")
	grounds = ["pollen", "graft", "spores", "heartwood", "verdant"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"graft":
			_leaves(root, 7, 0.55 * sc, 0.8 * sc, 0.7)
			_pollen(root, 0.5 * sc, 10)
		"spores":
			_leaves(root, 6, 0.55 * sc, 0.6 * sc, 0.6)
			_gas(root, PuffFx.ring(6, 0.5 * sc, 0.7 * sc, 1.2, 0.6), 0.7, 0.5)
		"heartwood":
			GrowFx.up(root, GrowFx.vine(), WOOD, LEAF, GrowFx.ring(7, 0.6 * sc, Vector3.ONE * 0.95 * sc, 0.2), 0.7, {"glow": 0.4})
			_leaves(root, 5, 0.7 * sc, 0.5 * sc, 0.6)
		"verdant":
			# Bloom stands in the heart of a lotus as tall as they are.
			_leaves(root, 8, 1.15 * sc, 1.25 * sc, 1.35, 1.25)
			_petals(root, GrowFx.ring(9, 0.85 * sc, Vector3.ONE * 1.5 * sc, 1.05, 0.05, 0.08)
				+ GrowFx.ring(7, 0.6 * sc, Vector3.ONE * 1.25 * sc, 0.62, 0.12, 0.08, 0.3), 1.3)
			_pollen(root, 1.0 * sc, 26, 2.6)
			GrowFx.shine(root, POLLEN, 2.0 * sc, 1.3, 0.55)
		_:
			_petals(root, GrowFx.ring(6, 0.5 * sc, Vector3.ONE * 0.6 * sc, 1.0, 0.0, 0.1), 0.7)


## Verdant Ring: grass comes up in a wave, out to as far as it heals. The bed
## that stays is ring_look()'s.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "verdant":
		return
	var a = AbilityFx._ability_of(u, "R")
	var r := float(ev.get("ally_radius", a.ally_radius if a != null and a.ally_radius > 0.0 else 6.0))
	var grass := []
	for i in 24:
		var far := sqrt((i + 3.5) / 27.0) * r * 0.94
		var turn := i * 2.39996
		var at := Vector3(sin(turn), 0, cos(turn)) * far
		grass.append([Transform3D(Basis(Vector3.UP, turn + 0.8) * Basis.from_scale(Vector3.ONE * (0.4 + 0.25 * RiseFx.odd(i))), at), 0.05 + 0.4 * far / r, 0.7])
	GrowFx.up(root, GrowFx.leaf(), STEM, LEAF, grass, 1.0, {"soft": true, "veins": 0.6, "glow": 0.6})
	var ring := StrandFx.up(root, StrandFx.hoop(), ["5C8A1E", LEAF, POLLEN],
		[[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.25, 0)), 0.0, 0.3]], 0.7, {"swell": Vector2(0.1, 1.0), "wisp": 0.6, "taper": 0.0})
	ring.tall = 0.3


## What reaches an ally: the bud opening round them, or the bed.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"graft":
			_petals(root, GrowFx.ring(8, 0.72 * sc, Vector3.ONE * 0.95 * sc, 1.0, 0.1, 0.1), 1.15)
			_leaves(root, 6, 0.9 * sc, 0.8 * sc, 1.2, 1.2)
			_pollen(root, 0.7 * sc, 18, 2.0)
			GrowFx.shine(root, BLUSH, 1.3 * sc, 1.1)
			_tie(src, u, 0.7, [STEM, Color("8DB83A"), POLLEN])
		"verdant":
			_petals(root, GrowFx.ring(7, 0.7 * sc, Vector3.ONE * 0.8 * sc, 1.0, 0.15, 0.1), 1.3)
			_pollen(root, 0.6 * sc, 18, 2.2)
			GrowFx.shine(root, BLUSH, 1.1 * sc, 1.2, 0.4)
		"spores":
			pass
		_:
			# Pollinate reaching one ally: small, it goes off all the time.
			_petals(root, GrowFx.ring(5, 0.62 * sc, Vector3.ONE * 0.42 * sc, 1.05, 0.0, 0.1), 0.8)
			_pollen(root, 0.5 * sc, 8, 1.4)
	return true


## Pollinate going off where it touched someone: a puff of pollen, and seeds
## drifting out as far as it heals.
func pollinate(root: Node3D, r: float) -> void:
	PuffFx.burst(root, Color("A8963A"), Color("FFF6B8"), PuffFx.ring(7, 0.35, 0.65, 1.6, 0.9), 0.75, 0.4, {"glow": 0.35, "dense": 0.1})
	AbilityFx.particles(root, {"tex": "petal", "col": BLUSH, "pos": Vector3(0, 0.7, 0), "amount": 12, "life": 1.1, "speed": r * 0.9,
		"dir": Vector3.UP, "spread": 80.0, "damping": r * 0.7, "gravity": Vector3(0, -0.8, 0), "size": 0.17, "spin": true, "once": true})
	_pollen(root, 0.6, 14, 1.6)
	StrandFx.up(root, StrandFx.hoop(), ["6B7A1E", "D8E86A", "FFF8C8"],
		[[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, 0.16]], 0.7,
		{"swell": Vector2(0.1, 1.0), "wisp": 0.8, "taper": 0.0, "strength": 0.6})


## Spore Cloud: puffballs swell up around the rim and smoke out the middle.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	if field.ability == null:
		return
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	GrowFx.up(zone, GrowFx.mushroom(), Color("EFE6CF"), CAP, GrowFx.ring(9, r * 0.8, Vector3.ONE * 0.62, 0.12, 0.0, 0.7)
		+ GrowFx.ring(4, r * 0.42, Vector3.ONE * 0.42, 0.1, 0.1, 0.7, 0.5), from + last, {"glow": 0.7, "sprout": maxf(from, 0.15), "sway": 0.06, "heart": Color(LEAF, 0.8)})
	# New puffs keep coming for as long as it stands; each hangs and thins.
	var puffs := []
	var waves := maxi(1, ceili(last / 0.75))
	for w in waves:
		for p: Array in PuffFx.disc(9, r * 0.74, 1.35, 0.35, from + w * last / waves):
			p[0] += Vector3(0, 0.12, 0)
			puffs.append(p)
	_gas(zone, puffs, minf(1.7, last), 0.62, {"rise": 0.22, "drag": 0.8, "grow": 1.35})
	var motes := {"tex": "dot", "col": Color(LEAF, 0.9), "ring": [0.1, r * 0.85], "pos": Vector3(0, 0.3, 0), "amount": 22, "life": 1.4,
		"speed": 0.8, "dir": Vector3.UP, "spread": 25.0, "size": 0.09}
	AbilityFx.particles(zone, motes)


# ------------------------------------------------------- what Bloom grows

## The look of zone `z` in the effects of the skin its Bloom wears.
static func _of_zone(z: KitZone, key: String) -> FxKit:
	if not z.has_meta("rec"):
		z.set_meta("rec", FxCatalog.recipe(key, "", z))
	return FxKit.script_for(z.get_meta("rec"))


static func bud(z: BloomKit.Bud, _delta: float) -> void:
	_of_zone(z, "bloom:Q").bud_look(z)
	SkinKit.painting = null


static func hedge(z: BloomKit.Hedge, _delta: float) -> void:
	_of_zone(z, "bloom:E").hedge_look(z)
	SkinKit.painting = null


static func ring(z: BloomKit.Ring, _delta: float) -> void:
	_of_zone(z, "bloom:R").ring_look(z)
	SkinKit.painting = null


## How far a zone's picture has come and gone: 0 to 1 as it grows in, back to 0
## in its last moments.
static func _stands(z: KitZone, grow := 0.25, wilt := 0.3) -> float:
	return clampf((z.total - z.left) / grow, 0.0, 1.0) * clampf(z.left / wilt, 0.0, 1.0)


## Graft: a vine takes hold round the ally and carries a shut bud at their
## shoulder, which swells until it opens.
func bud_look(z: BloomKit.Bud) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		var sc := AbilityFx._scale(z.host) if z.host != null else 1.0
		StrandFx.up(z, StrandFx.helix(1.3, 0.35), ["2E4214", "86AE38", "E2F59A"],
			[[Transform3D(Basis.from_scale(Vector3(0.62, 1.95, 0.62) * sc), Vector3(0, 0.1, 0)), 0.0, 0.15 * sc]], z.total * 2.0, {"braid": 30.0, "draw_time": 0.4})
		look.bud = Node3D.new()
		look.bud.position = Vector3(0.62, 1.15, 0.45) * sc
		z.add_child(look.bud)
		_shut_bud(look.bud, 0.85 * sc, z.total * 2.0, z.get_meta("rec"))
		look.sc = sc
		if AbilityFx._ok(z.caster) and z.total - z.left < 0.3:
			_tie(z.caster, z.host, 0.5, [STEM, Color("8DB83A"), POLLEN])
		z.set_meta("look", look)
	var ripe := clampf(1.0 - z.left / maxf(z.total, 0.1), 0.0, 1.0)
	look.bud.scale = Vector3.ONE * (0.5 + 0.6 * ripe) * (1.0 + 0.06 * ripe * sin(z.left * 9.0))


## A flower that hasn't opened, `size` tall, for `life` seconds.
func _shut_bud(root: Node3D, size: float, life: float, rec: Dictionary) -> void:
	_lasting_petals(root, GrowFx.flower(Vector3.ZERO, size, 6, 0.06), life, rec)
	_lasting_leaves(root, GrowFx.flower(Vector3(0, -0.04, 0), size * 0.7, 5, 0.75), life, rec, {"soft": true, "veins": 0.8, "glow": 0.6})


## Bark Weave: a hedge from end to end, with a line along its foot in the team's
## color. It is eaten down and browns as it soaks shots.
func hedge_look(z: BloomKit.Hedge) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		var turned := Node3D.new()
		turned.rotation.y = atan2(z.dir.x, z.dir.z)
		z.add_child(turned)
		look.body = Node3D.new()
		turned.add_child(look.body)
		_hedge_body(look.body, z.radius, z.total * 2.0, z.get_meta("rec"))
		look.edge = _foot_line(turned, z.radius, Game.team_color(z.team))
		z.set_meta("look", look)
	var kept: float = z.info.get("s", 1.0)
	look.body.scale = Vector3(1.0, (0.45 + 0.55 * kept) * maxf(_stands(z, 0.2), 0.01), 1.0)
	look.edge.albedo_color.a = 0.85 * _stands(z)


## The hedge itself along X, `half` to either side, about as tall as a Voyager's
## chest.
func _hedge_body(root: Node3D, half: float, life: float, rec: Dictionary) -> void:
	var rows := _hedge_rows(half)
	GrowFx.up(root, GrowFx.vine(), WOOD, SAPWOOD, rows[0], life, {"glow": 0.3, "rough": 0.9})
	_lasting_leaves(root, rows[1], life, rec, {"veins": 0.8, "glow": 0.35, "sway": 0.05})
	_lasting_petals(root, rows[2], life, rec)


## Where the hedge's stems, leaves and flowers stand.
static func _hedge_rows(half: float) -> Array:
	var stems := []
	var leaves := []
	var flowers := []
	var n := int(half * 4.0)
	for i in n + 1:
		var x := lerpf(-half + 0.1, half - 0.1, float(i) / n)
		var wait := 0.12 * absf(x) / half
		stems.append([Transform3D(Basis(Vector3.UP, i * 2.4) * Basis.from_scale(Vector3(1.0, 1.15 + 0.2 * RiseFx.odd(i), 1.0)), Vector3(x, 0, 0.1 * (i % 2 * 2 - 1))), wait, 0.1])
	for i in n * 13:
		var x := lerpf(-half + 0.08, half - 0.08, RiseFx.odd(i * 3 + 1))
		var side := i % 2 * 2 - 1
		var y := 0.05 + 0.85 * RiseFx.odd(i * 5 + 2)
		var turn := (0.0 if side > 0 else PI) + 1.6 * (RiseFx.odd(i * 7) - 0.5)
		leaves.append([Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(1.3, 1.0, 1.0) * (0.42 + 0.2 * RiseFx.odd(i))), Vector3(x, y, 0.16 * side)), 0.12 * absf(x) / half, 0.8])
	for i in int(half * 3.0):
		var x := lerpf(-half + 0.3, half - 0.3, RiseFx.odd(i * 11 + 4))
		flowers += GrowFx.flower(Vector3(x, 0.75 + 0.4 * RiseFx.odd(i * 5), 0.3 * (i % 2 * 2 - 1)), 0.24, 5, 0.95, 0.15, i * 1.3)
	return [stems, leaves, flowers]


## The team's line along the hedge's foot: exactly how far it stops shots.
static func _foot_line(root: Node3D, half: float, col: Color) -> StandardMaterial3D:
	var mi := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(half * 2.0, 0.16)
	mi.mesh = quad
	mi.position.y = 0.07
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	mi.material_override = m
	root.add_child(mi)
	return m


## Verdant Ring: a bed that stays in flower to its real edge, and the bare heart
## an enemy can trample, which fills while they stand on it.
func ring_look(z: BloomKit.Ring) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		look.floor = AbilityFx.ground_decal(z, Vector3.ZERO, z.get_meta("rec"), z.radius, LEAF, "verdant")
		AbilityFx.mark_zone(look.floor, z.team, null)
		look.floor.set_shader_parameter("edge_color", SkinKit.toned(LEAF))
		look.floor.set_shader_parameter("edge_width", 0.02)
		if not z.info.get("e", false):
			look.heart = AbilityFx.ground_decal(z, Vector3(0, 0.02, 0), z.get_meta("rec"), z.heart(), SkinKit.toned(POLLEN), "pollen")
			look.heart.set_shader_parameter("edge_width", 0.09)
		look.beds = Node3D.new()
		z.add_child(look.beds)
		_bed(look.beds, z.radius, z.heart(), z.total * 2.0, z.get_meta("rec"))
		look.beat = 0
		z.set_meta("look", look)
	var stands := _stands(z, 0.35, 0.4)
	look.floor.set_shader_parameter("fade", 0.45 * stands)
	look.beds.scale.y = maxf(stands, 0.01)
	if look.has("heart"):
		look.heart.set_shader_parameter("progress", z.trampled())
		look.heart.set_shader_parameter("fade", stands)
	# Each heal goes out from the middle as one soft ring.
	var beat := int(z.total - z.left + 0.02)
	if beat > look.beat:
		look.beat = beat
		StrandFx.up(z, StrandFx.hoop(), ["5C8A1E", LEAF, POLLEN], [[Transform3D(Basis.from_scale(Vector3(z.radius, 1, z.radius) * 0.95), Vector3(0, 0.14, 0)), 0.0, 0.16]], 0.6,
			{"swell": Vector2(0.15, 1.0), "wisp": 0.7, "taper": 0.0, "strength": 0.7})


## Flowers and grass from the heart out to `r`, for `life` seconds.
func _bed(root: Node3D, r: float, heart: float, life: float, rec: Dictionary) -> void:
	var beds := []
	var grass := []
	for i in 30:
		var far := lerpf(heart + 0.35, r * 0.95, sqrt((i + 0.5) / 30.0))
		var turn := i * 2.39996
		var at := Vector3(sin(turn), 0, cos(turn)) * far
		var wait := 0.35 * far / r
		if i % 3 != 1:
			beds += GrowFx.flower(at, 0.36 + 0.2 * RiseFx.odd(i), 5, 0.8, wait, turn)
		for k in 3:
			var way := Basis(Vector3.UP, turn + 2.2 * k + 0.8)
			grass.append([Transform3D(way * Basis.from_scale(Vector3.ONE * (0.5 + 0.35 * RiseFx.odd(i + k * 9))), at + way.z * 0.14), wait, 0.4])
	# A low hedge of leaves closes the real edge.
	for i in 44:
		var turn := TAU * i / 44.0
		var out := Vector3(sin(turn), 0, cos(turn))
		grass.append([Transform3D(Basis(Vector3.UP, turn + (0.9 if i % 2 == 0 else -0.9)) * Basis.from_scale(Vector3.ONE * (0.55 + 0.3 * RiseFx.odd(i * 5))), out * r * 0.97), 0.35, 0.3])
	_lasting_petals(root, beds, life, rec)
	_lasting_leaves(root, grass, life, rec, {"soft": true, "veins": 0.6, "glow": 0.5})


## The flowers and leaves of what stands a while. Skins grow their own.
func _lasting_petals(root: Node3D, pieces: Array, life: float, _rec: Dictionary) -> void:
	_petals(root, pieces, life)


func _lasting_leaves(root: Node3D, pieces: Array, life: float, _rec: Dictionary, look: Dictionary) -> void:
	GrowFx.up(root, GrowFx.leaf(), STEM, LEAF, pieces, life, look)


func moment(what: String, ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> void:
	var r := float(ev.get("r", 2.0))
	match what:
		"hedge_break":
			var way := Vector3(ev.get("px", 0.0), 0, ev.get("pz", 1.0))
			var across := Vector3(way.z, 0, -way.x)
			for i in 5:
				_scatter(root, across * r * (i - 2) / 2.5 + Vector3(0, 0.6, 0), 7, LEAF)
			PuffFx.burst(root, WOOD, SAPWOOD, PuffFx.ring(6, r * 0.5, 0.5, 0.8, 0.6), 0.6, 0.4)
		"trampled":
			for i in 7:
				_scatter(root, Vector3(sin(TAU * i / 7.0), 0.05, cos(TAU * i / 7.0)) * r * 0.6 + Vector3(0, 0.2, 0), 7, BLUSH if i % 2 == 0 else LEAF)
			PuffFx.burst(root, WOOD, SAPWOOD, PuffFx.ring(9, 0.7, 0.9, 2.2, 0.5), 0.7, 0.5)


func _scatter(root: Node3D, at: Vector3, amount: int, col: Color) -> void:
	AbilityFx.particles(root, {"tex": "petal", "col": Color(col, 0.95), "pos": at, "sphere": 0.3, "amount": amount, "life": 0.8, "speed": 2.6, "dir": Vector3.UP, "spread": 70.0,
		"gravity": Vector3(0, -6, 0), "size": 0.17, "spin": true, "add": false, "once": true})


# ----------------------------------------------------------------- pieces

func _petals(root: Node3D, pieces: Array, life: float) -> void:
	GrowFx.up(root, GrowFx.petal(), PINK, BLUSH, pieces, life, {"soft": true, "glow": 0.9, "veins": 0.4, "shut": -0.12, "open_time": 0.4, "heart": Color(POLLEN, 0.9)})


func _leaves(root: Node3D, count: int, r: float, tall: float, life: float, open := 1.0) -> void:
	GrowFx.up(root, GrowFx.leaf(), STEM, LEAF, GrowFx.ring(count, r, Vector3.ONE * tall, open), life, {"soft": true, "veins": 0.8, "glow": 0.6})


func _gas(root: Node3D, puffs: Array, life: float, thick: float, look := {}) -> void:
	look["glow"] = 0.4
	look["dense"] = 0.12
	PuffFx.burst(root, Color("5E7A22"), Color("DDF07A"), puffs, life, thick, look)


func _pollen(root: Node3D, r: float, amount: int, speed := 1.4) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.3, 1.2, 0.6, 1.0), "ring": [0.0, r], "pos": Vector3(0, 0.25, 0), "amount": amount, "life": 1.0,
		"speed": speed, "dir": Vector3.UP, "spread": 28.0, "damping": 1.2, "size": 0.1, "once": true}).explosiveness = 0.7


## A living vine from Bloom to the ally.
func _tie(src, u, life: float, rope: Array) -> void:
	if AbilityFx._ok(src) and src != u:
		var c := StrandFx.cord(src, u, life, ["55701A", "C8E860", "FFFBD0"], rope, 0.32)
		if c != null:
			c.sag = 0.35


## Basic attack: a blossom that spins off her fingers and sheds petals.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var spin := HandShots.spinner(node, 10.0)
	var face := Node3D.new()
	face.basis = HandShots.FORE
	spin.add_child(face)
	_petals(face, GrowFx.flower(Vector3(0, -0.02, 0), 0.44, 6, 1.3), HandShots.FLIGHT)
	node.add_child(AbilityFx.sprite(Color(1.4, 1.3, 0.7), 0.2, "dot", Vector3(0, 0, 0.12)))
	HandShots.threads(node, [STEM.to_html(), LEAF.to_html(), "F4FFD0"], 2, 0.05, 1.0, 0.13, {"wriggle": 0.09, "wriggle_size": 2.0})
	AbilityFx.particles(node, {"tex": "petal", "col": Color(BLUSH, 0.95), "sphere": 0.1, "amount": 9, "life": 0.5, "speed": 0.5, "spread": 180.0, "size": 0.13,
		"spin": true, "add": false, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, [PINK.to_html(), BLUSH.to_html(), "FFFFFF"], 0.28)
	AbilityFx.particles(f, {"tex": "petal", "col": Color(BLUSH, 0.95), "sphere": 0.06, "amount": 7, "life": 0.45, "speed": 2.0, "dir": Vector3.BACK, "spread": 60.0,
		"size": 0.13, "spin": true, "add": false, "once": true})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	var face := Node3D.new()
	face.basis = Basis(Vector3.RIGHT, -0.9)
	root.add_child(face)
	_petals(face, GrowFx.flower(Vector3.ZERO, 0.42, 7, 1.25), 0.45)
	AbilityFx.particles(root, {"tex": "petal", "col": Color(BLUSH, 0.95), "sphere": 0.15, "amount": 9, "life": 0.6, "speed": 2.4, "spread": 180.0, "gravity": Vector3(0, -3, 0),
		"size": 0.15, "spin": true, "add": false, "once": true})
	_pollen(root, 0.25, 12, 1.8)
