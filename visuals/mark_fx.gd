class_name MarkFx
extends Node3D
## Marks and stacks standing on a unit: real 3D things, one per stack, that
## say whose mark it is, how many there are, when the set is complete and when
## it is about to run out. Presentation only.
##
## To add one: a line in KINDS, a branch in rows() that reads it from the
## simulation, and pieces in _parts(). Nothing else, online included: the
## server sends each team the rows of the units it can see
## (DedicatedServer._mark_state) and a puppet keeps them as meta META, so a
## mark never gives away a unit in fog.
##
## StatusFx looks at every unit and gives one of these to a unit the first
## time it carries a mark. Marks stand in rings around the feet, outside the
## team ring and well below the health bar, each kind in its own ring, so two
## never cover each other. The near side is lower, so the body stays clear.

## kind -> how it looks. src: the Voyager it belongs to ("" for a shared one).
## ring: it stands in the rings around the feet; low, high, hot: paint and glow.
## own: a Voyager's own stacks, `own` being the MarkMesh piece, which circle
## the waist in the colors of the effect recipe `fx`.
## sign: a MarkMesh picture beside the body instead (SignRack), side 1 for what
## the unit suffers and -1 for what helps it, in `hot` or the color of `fx`.
## brief: too short to warn that it is ending.
const KINDS := {
	"bite": {"src": "sharkbite", "ring": true, "low": Color("8C9A98"), "high": Color("FFF8E6"), "hot": Color("FF2E96")},
	"night": {"src": "sable", "ring": true, "low": Color("2A2150"), "high": Color("6B55C8"), "hot": Color("B79CFF")},
	"flock": {"src": "corvid", "ring": false, "low": Color("0E1016"), "high": Color("3A3F52"), "hot": Color("FF4AA8")},
	"shred": {"src": "", "ring": true, "low": Color("3E434F"), "high": Color("9AA3B5"), "hot": Color("FFD02E")},
	# Items on an enemy: Hullbreaker Lance, Fracture Emitter, Hairtrigger Carbine.
	"split": {"src": "", "ring": true, "low": Color("4A3F3A"), "high": Color("B59A86"), "hot": Color("FF9A2E")},
	"fault": {"src": "", "ring": true, "low": Color("3A2468"), "high": Color("9C7BEA"), "hot": Color("D9B8FF")},
	# Rivets driven into an enemy: at three, the next dash nails it down.
	"driven": {"src": "rivet", "ring": true, "low": Color("4B4F58"), "high": Color("C9C4B0"), "hot": Color("F2701E")},
	# Rime's cold: chilled, slowed. The next step freezes.
	"cold": {"src": "rime", "ring": true, "low": Color("4A7F9C"), "high": Color("D8F6FF"), "hot": Color("7FE9FF")},
	# Ion's static charges (full: the next Arc Pulse stuns) and the spark carried out of Static Field.
	"static": {"src": "ion", "ring": true, "low": Color("3A1FA0"), "high": Color("C3A8FF"), "hot": Color("B98CFF")},
	"spark": {"src": "ion", "sign": "bolt", "side": 1, "hot": Color("D9C2FF"), "brief": true},
	"overlay": {"src": "", "ring": true, "low": Color("4A4636"), "high": Color("E8DDB0"), "hot": Color("FFE45C")},
	# Signs of what the unit suffers.
	"dead_air": {"src": "hush", "sign": "nosignal", "side": 1, "fx": "hush:W_mark", "brief": true},
	"breakout": {"src": "stowaway", "sign": "burst", "side": 1, "fx": "stowaway:R"},
	"censer": {"src": "", "sign": "spark4", "side": 1, "hot": Color("FFD98A")},
	"less_k_res": {"src": "", "sign": "noward", "side": 1, "hot": Color("FFB257"), "brief": true},
	"less_e_res": {"src": "", "sign": "noward", "side": 1, "hot": Color("C38CFF"), "brief": true},
	# Shocked by Polarity: Magnetic Collapse will drag it in.
	"magnetized": {"src": "coil", "sign": "magnet", "side": 1, "fx": "passive:coil/chain_shock", "brief": true},
	"slow_hands": {"src": "", "sign": "slowblade", "side": 1, "hot": Color("7FE0FF")},
	# Signs of what helps it.
	"bond": {"src": "", "sign": "link", "side": -1, "hot": Color("FFC75A"), "brief": true},
	"high_orbit": {"src": "drogue", "sign": "chute", "side": -1, "fx": "passive:drogue"},
	# The next hit does more: an item, Astronaut's glove, Harmonic Conduit.
	"primed": {"src": "", "own": "spike", "hot": Color("FFE08A")},
	"glove": {"src": "astronaut", "own": "spike", "fx": "passive:astronaut"},
	"conduit": {"src": "", "own": "bolt", "hot": Color("8CFFE6")},
	# Stacks a Voyager builds on itself.
	"coil": {"src": "coil", "own": "bolt", "fx": "passive:coil"},
	"magnetar": {"src": "magnetar", "own": "orb", "fx": "passive:magnetar"},
	"ballast": {"src": "ballast", "own": "ingot", "fx": "passive:ballast"},
	"rime": {"src": "rime", "own": "spike", "fx": "passive:rime"},
	"rivet": {"src": "rivet", "own": "stud", "fx": "passive:rivet"},
	"vesper": {"src": "vesper", "own": "bullet", "fx": "passive:vesper"},
	"tachyon": {"src": "tachyon", "own": "gear", "fx": "passive:tachyon"},
	"truss": {"src": "truss", "own": "ingot", "fx": "passive:truss"},
	"strafe": {"src": "strafe", "own": "bullet", "fx": "passive:strafe"},
	"salvor": {"src": "salvor", "own": "ingot", "fx": "passive:salvor"},
	"coupler": {"src": "coupler", "own": "spike", "fx": "passive:coupler/ram"},
	"samples": {"src": "astronaut", "own": "orb", "fx": "passive:astronaut"},
	"spin_up": {"src": "", "own": "bullet", "hot": Color("FFC24A")},
	"marples": {"src": "", "own": "ward", "hot": Color("C9B6FF")},
	"ravenous": {"src": "", "own": "tooth", "hot": Color("FF6FA8")},
}
## Flat pieces among the `own` ones, which turn to the camera.
const FLAT := ["bolt", "gear", "ward"]
## A row's seconds left when nothing makes it end.
const LASTS := 99.0
## A counter that lasts all match (Strafe's Tally) shows this long after an attack.
const TALLY_SHOWN := 4.0
const TALLY_PIECES := 6
## Puppets: the server's rows, with the match time each ends at (-1: it lasts).
const META := "mark_rows"
## A mark with less than this left starts to stutter.
const WARN := 1.5
## The first ring's distance outside the unit's body, and between two rings.
const RING_IN := 0.42
const RING_STEP := 0.38
## Marks of someone else than the viewer are drawn this much smaller.
const OTHERS := 0.82

var unit: Node3D
var _sets := {}


## Solid pieces of a lasting status (StatusFx): `mesh` from MarkMesh at each of
## `at`, painted `low` to `high` and glowing `hot`, with fx_mark.gdshader's
## other settings in `set_to`.
static func pieces(mesh: String, at: Array, low: Color, high: Color, hot: Color, set_to := {}) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = MarkMesh.of(mesh)
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_custom_data(i, Color(1.0, RiseFx.odd(i), 0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("low", low)
	mat.set_shader_parameter("high", high)
	mat.set_shader_parameter("hot", hot)
	for p in set_to:
		mat.set_shader_parameter(p, set_to[p])
	var mi := MultiMeshInstance3D.new()
	mi.name = mesh
	mi.multimesh = mm
	mi.material_override = mat
	return mi


## The marks on `u` in the simulation: one [kind, count, full count, seconds
## left, who put it there] per mark.
static func rows(u) -> Array:
	var out := []
	if u.is_structure or u.is_ward:
		return out
	if u.marks_time > 0.0 and u.has_meta(StackMarks.META):
		var all: Dictionary = u.get_meta(StackMarks.META)
		for id in all:
			var e: Dictionary = all[id]
			var left: float = e.until - Game.match_time
			if left <= 0.0 or int(e.n) <= 0 or not is_instance_valid(e.src):
				continue
			var kind := "bite" if FxCatalog.champion_id(e.src) == "sharkbite" else "night"
			out.append([kind, int(e.n), _full(e.src, 3), left, e.src])
	if u.flock_stacks > 0:
		out.append(["flock", u.flock_stacks, _full(u.flock_by, 3), u.flock_time, u.flock_by])
	if u.shred_time > 0.0 and u.shred_stacks > 0:
		out.append(["shred", u.shred_stacks, u.shred_max, u.shred_time, null])
	for id in u.signal_marks:
		if u.signal_marks[id] > Game.match_time:
			out.append(["dead_air", 1, 1, u.signal_marks[id] - Game.match_time, instance_from_id(id)])
			break
	if u.has_meta("target_overlay"):
		var marks: Dictionary = u.get_meta("target_overlay")
		for id in marks:
			if marks[id].end_time > Game.match_time:
				out.append(["overlay", 1, 1, marks[id].end_time - Game.match_time, instance_from_id(id)])
				break
	if u.has_meta(VoyagerKit.MARKS):
		var kit_marks: Dictionary = u.get_meta(VoyagerKit.MARKS)
		for id in kit_marks:
			var m: Dictionary = kit_marks[id]
			if m.until > Game.match_time and is_instance_valid(m.src):
				out.append([m.kind, m.n, m.full, m.until - Game.match_time, m.src])
	if u is Champion:
		_item_rows(u, out)
		_own_rows(u, out)
	for r in out:
		if not is_instance_valid(r[4]):
			r[4] = null
	return out.filter(func(r: Array) -> bool: return r[3] > 0.0)


## What items and enemy Voyagers left on Voyager `u`.
static func _item_rows(u: Champion, out: Array) -> void:
	var now := Game.match_time
	if u.censer_until > now:
		out.append(["censer", 1, 1, u.censer_until - now, u.censer_by])
	if u.conduit_until > now:
		out.append(["conduit", 3, 3, u.conduit_until - now, null])
	var less := {}
	for key in u.timed_stats:
		var e: Dictionary = u.timed_stats[key]
		var left: float = e.until - now
		if left <= 0.0:
			continue
		# Split Plating stays on the victim even if the attacker sells the Lance.
		if key == ItemPassivesA.SPLIT:
			var split: ItemData = preload("res://data/items/hullbreaker_lance.tres")
			var n := roundi(-float(e.stats.armor) / maxf(split.param("armor", 1.0), 0.01))
			if n > 0:
				out.append(["split", n, int(split.param("max_stacks", 3.0)), left, null])
			continue
		if key == "item_bond":
			out.append(["bond", 1, 1, left, null])
		for pair in [["armor", "less_k_res"], ["energy_resist", "less_e_res"], ["attack_speed_pct", "slow_hands"]]:
			if float(e.stats.get(pair[0], 0.0)) < 0.0:
				less[pair[1]] = maxf(left, less.get(pair[1], 0.0))
	for kind in less:
		out.append([kind, 1, 1, less[kind], null])
	for c in Game.voyagers:
		if not (is_instance_valid(c) and c is Champion) or c.team == u.team:
			continue
		if c.stow_mark_target == u and c.stow_mark_until > now:
			out.append(["breakout", 1, 1, c.stow_mark_until - now, c])
		if c.inventory == null:
			continue
		var hits: Array = c.inventory.passives_b.fault_hits(u.get_instance_id())
		var fault: ItemData = c.inventory.find_effect("fault_line") if not hits.is_empty() else null
		if fault != null:
			var window: float = fault.param("window", 0.0)
			var held := hits.filter(func(t: float) -> bool: return now - t < window)
			if not held.is_empty():
				out.append(["fault", held.size(), int(fault.param("hits", 3.0)) - 1, window - now + held.front(), c])


## The stacks Voyager `u` holds itself: its passive's and its items'.
static func _own_rows(u: Champion, out: Array) -> void:
	var now := Game.match_time
	var id := FxCatalog.champion_id(u)
	var p: PassiveData = u.data.passive if u.data != null else null
	if p != null:
		var full := maxi(p.count, 1)
		var n := 0
		var left := LASTS
		if p.trigger in ["attack_stacks", "flux"]:
			n = u.passive_stacks
			left = u.passive_stack_left
		elif p.effect == "scrap_plating":
			n = u.passive_stacks
			left = u.passive_stack_left
		elif RightOfWay.ready(u):
			full = 3
			n = 3
		elif p.effect == "dug_in":
			n = u.passive_stacks
			full = maxi(int(p.cap), 1)
		elif p.effect == "twin_rhythm" and now - u.last_attack_at < TALLY_SHOWN:
			full = TALLY_PIECES
			n = mini(floori(float(u.strafe_tally) * full / maxi(p.tally_unlock, 1)), full)
		elif p.trigger == "attack_count" and full > 1 and p.effect != "designator":
			# Full when the next attack is the one that counts.
			full -= 1
			n = mini(u.attack_counter, full)
			if u.passive_cooldown_left > 0.0:
				n = mini(n, full - 1)
		elif p.trigger == "charged_attack" and u.passive_cooldown_left <= 0.0:
			out.append(["glove", 3, 3, LASTS, u])
		elif id == "drogue" and DrogueKit.orbit_ready(u):
			out.append(["high_orbit", 1, 1, LASTS, u])
		if n > 0 and KINDS.has(id):
			out.append([id, mini(n, full), full, left, u])
		if u.sample_rush_stacks > 0 and u.sample_rush_left > 0.0:
			out.append(["samples", u.sample_rush_stacks, maxi(p.sample_rush_max_stacks, 1), u.sample_rush_left, u])
	var inv: Inventory = u.inventory
	if inv == null:
		return
	for it: ItemData in inv.slots:
		if it == null:
			continue
		match it.effect:
			"spin_up":
				if inv._spin_until > now and inv._spin_stacks > 0:
					out.append(["spin_up", inv._spin_stacks, int(it.param("max_stacks", 6.0)), inv._spin_until - now, u])
			"stacking_resist":
				var held: Dictionary = u.timed_stats.get(Inventory.STACKING_RESIST_KEY, {})
				if inv.resist_stacks > 0 and float(held.get("until", 0.0)) > now:
					out.append(["marples", inv.resist_stacks, int(it.param("max_stacks", 5.0)), held.until - now, u])
			"ravenous":
				var fed: Dictionary = u.timed_stats.get("item_ravenous", {})
				if float(fed.get("until", 0.0)) > now:
					out.append(["ravenous", roundi(float(fed.stats.attack_damage) / maxf(it.param("attack_damage", 1.0), 0.01)),
						int(it.param("max_stacks", 3.0)), fed.until - now, u])
			"primer":
				if inv._primed_until > now and inv._primer_cooldown <= 0.0:
					out.append(["primed", 3, 3, inv._primed_until - now, u])
			"riot_control", "reverse_polarity", "scatter_field":
				var until: float = inv.passives_c.primed.get(it.effect, 0.0)
				if until > now:
					out.append(["primed", 3, 3, until - now, u])


## The marks to draw on `u`: the simulation's, or on a puppet the server's
## last word.
static func shown(u) -> Array:
	if u == null or not is_instance_valid(u) or not u.alive:
		return []
	if not u.puppet:
		return rows(u)
	if not u.has_meta(META):
		return []
	return u.get_meta(META).map(func(r: Array) -> Array: return [r[0], r[1], r[2], r[3] - Game.match_time if r[3] >= 0.0 else LASTS, r[4]]) \
		.filter(func(r: Array) -> bool: return r[3] > 0.0)


## The full count of `src`'s stacking passive.
static func _full(src, fallback: int) -> int:
	if src != null and is_instance_valid(src) and src.get("data") != null and src.data.passive != null:
		return maxi(src.data.passive.count, 1)
	return fallback


static func for_unit(u: Node3D) -> MarkFx:
	var m := MarkFx.new()
	m.name = "MarkFx"
	m.unit = u
	return m


## Shows `list` (from shown()). StatusFx calls this whenever it samples the unit.
func show_marks(list: Array) -> void:
	var want := {}
	var slot := 0
	var waist := 0
	for r in list:
		if KINDS[r[0]].has("sign"):
			continue
		# Two of the same Voyager's marks on one unit: the viewer's own wins,
		# then the fuller one.
		var kind: String = r[0]
		if want.has(kind) and not _beats(r, want[kind]):
			continue
		want[kind] = r
	for kind in KINDS:
		if not want.has(kind):
			if _sets.has(kind):
				_sets[kind].aim(0, 1, 0.0)
			continue
		var r: Array = want[kind]
		if not _sets.has(kind) or _sets[kind].full != int(r[2]):
			if _sets.has(kind):
				_sets[kind].queue_free()
			_sets[kind] = MarkSet.new()
			_sets[kind].name = kind
			_sets[kind].build(kind, int(r[2]), unit.radius)
			add_child(_sets[kind])
		var s: MarkSet = _sets[kind]
		if KINDS[kind].has("own"):
			s.at_waist(waist)
			waist += 1
		elif KINDS[kind].ring:
			s.ring_to(unit.radius + RING_IN + RING_STEP * slot)
			slot += 1
		else:
			s.ring_to(unit.radius + RING_IN)
		s.mine = KINDS[kind].src == "" or r[4] == Game.player or not is_instance_valid(Game.player)
		s.aim(int(r[1]), int(r[2]), r[3])


## The signs among `list` (from shown()), for SignRack.
static func signs(list: Array) -> Array:
	var out := []
	for r in list:
		var k: Dictionary = KINDS[r[0]]
		if k.has("sign"):
			out.append([r[0], k.sign, k.side, color_of(r[0]), LASTS if k.get("brief", false) else r[3]])
	return out


static func color_of(kind: String) -> Color:
	var k: Dictionary = KINDS[kind]
	return FxCatalog.recipe(k.fx).color if k.has("fx") else k.hot


static func _beats(a: Array, b: Array) -> bool:
	if (a[4] == Game.player) != (b[4] == Game.player):
		return a[4] == Game.player
	return a[1] > b[1]


## One kind of mark on one unit: its pieces, as many out as there are stacks.
class MarkSet extends Node3D:
	## Size of Corvid's scout drones as marks, next to the model's own.
	const DRONE := 1.6
	var kind := ""
	var full := 3
	var count := 0
	var left := 0.0
	var mine := true
	## Layers of pieces, each [MultiMesh, material, the stack each piece shows].
	var _layers := []
	## Whole models instead of pieces, each [node, transform, the stack it shows].
	var _props := []
	var _out := PackedFloat32Array()
	var _speed := PackedFloat32Array()
	var _radius := 1.0
	var _ready_now := 0.0
	var _glow: CPUParticles3D
	var _settled := false
	var _spin := 0.0
	var _size := 1.0

	func build(k: String, max_count: int, body: float) -> void:
		kind = k
		full = max_count
		_out.resize(full)
		_speed.resize(full)
		_size = clampf(body / 0.55, 0.7, 2.2)
		if KINDS[kind].has("own"):
			_build_own(body)
			return
		match kind:
			"bite":
				# A shark's jaws around the feet: a third of the ring per mark.
				var teeth := []
				var gums := []
				for i in full:
					var mid := TAU * i / full
					gums.append([Transform3D(Basis(Vector3.UP, mid), Vector3.ZERO), i])
					for j in 5:
						var a := mid + TAU / full * (j - 2) * 0.185
						var big: float = [0.62, 0.86, 1.05, 0.86, 0.62][j]
						teeth.append([_stand(a, 1.0, Vector3(0.30 * sqrt(big), 0.74 * big, 0.5), -0.22), i])
				_layer("gum", gums, {"glow": 0.9, "low": Color("3A0A24"), "high": Color("E0287F")})
				_layer("tooth", teeth, {"bite": 0.55, "glow": 0.7, "rim": 0.04})
				_motes("dot", 10)
			"night":
				# Black-violet crescents circling, points in.
				var blades := []
				for i in full:
					var a := TAU * i / full
					var b := Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3(0.75, 0.95, 0.9) * _size)
					blades.append([Transform3D(b, Vector3(sin(a), 0.12, cos(a))), i])
				_layer("crescent", blades, {"glow": 1.7, "bob": 0.06})
				_motes("star", 8)
			"flock":
				# Her scout drones, circling the shoulders with their eyes on you.
				for i in full:
					var a := TAU * i / full
					var at := Transform3D(Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, 0.35), Vector3(sin(a), 0, cos(a)))
					_props.append([KitProps.build("corvid_drone", KINDS[kind].hot, KINDS[kind].hot), at, i])
					add_child(_props.back()[0])
				_place_props()
			"shred":
				# Armor plates knocked loose, light showing through the cracks.
				var plates := []
				for i in full:
					# They keep their split face to the camera, wherever they hang.
					var a := TAU * (i + 0.5) / full
					var size := (Vector3(0.60, 0.70, 0.9) if full < 6 else Vector3(0.44, 0.58, 0.8)) * _size
					plates.append([Transform3D(Basis(Vector3.UP, 0.45 * sin(a)) * Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(size),
						Vector3(sin(a), 0.08, cos(a))), i])
				_layer("cracked", plates, {"glow": 2.2, "bob": 0.03, "rim": 0.05})

			"split":
				# Hull plates split open, one per stack, lower and rustier than shred's.
				var plates := []
				for i in full:
					var a := TAU * (i + 0.25) / full
					plates.append([Transform3D(Basis(Vector3.UP, 0.45 * sin(a)) * Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.66, 0.50, 0.9) * _size),
						Vector3(sin(a), 0.04, cos(a))), i])
				_layer("cracked", plates, {"glow": 2.0, "rim": 0.05})
			"fault":
				# Crystals breaking out of the deck: one more hit sets them off.
				var spikes := []
				for i in full:
					for j in 3:
						var a := TAU / full * (i + (j - 1) * 0.2) + 0.5
						var t := _stand(a, 1.0, Vector3(0.95, 1.15 if j == 1 else 0.75, 0.95), 0.30)
						t.origin.y = 0.40 * t.basis.y.length()
						spikes.append([t, i])
				_layer("spike", spikes, {"glow": 1.5, "rim": 0.2})
			"driven":
				# Hot rivets as long as a forearm, leaning in on it from the deck.
				var studs := []
				for i in full:
					studs.append([_stand(TAU * (i + 0.5) / full, 1.0, Vector3(0.62, 1.35, 0.62), -0.45), i])
				_layer("stud", studs, {"glow": 1.6, "rim": 0.1})
			"cold":
				# Frost growing up round the feet: half the ring for each step.
				var frost := []
				for i in full:
					for j in 4:
						var a := TAU / full * (i + (j - 1.5) * 0.23) + PI * 0.5
						var tall: float = [0.55, 0.95, 0.8, 0.5][j] * (1.0 + 0.25 * i)
						var t := _stand(a, 1.0, Vector3(0.62, tall, 0.62), 0.32)
						t.origin.y = 0.40 * t.basis.y.length()
						frost.append([t, i])
				_layer("spike", frost, {"glow": 0.8, "rim": 0.25})
			"static":
				# Bolts standing round it, taller with each charge.
				var bolts := []
				for i in full:
					var t := _stand(TAU * (i + 0.5) / full, 1.0, Vector3.ONE * (0.72 + 0.14 * i), 0.0)
					t.origin.y = 0.62 * t.basis.y.length()
					bolts.append([t, i])
				_layer("bolt", bolts, {"glow": 1.5, "rim": 0.12, "bob": 0.08, "face": 1.0})
			"overlay":
				# A target box standing round it: its enemies hit it harder.
				var corners := []
				for i in 4:
					var a := TAU * (i + 0.5) / 4.0
					corners.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.62, 0.62, 0.8) * _size), Vector3(sin(a), 0, cos(a))), 0])
				_layer("corner", corners, {"glow": 1.2, "rim": 0.1})

	## A Voyager's own stacks: small solid pieces circling the waist.
	func _build_own(body: float) -> void:
		var look: Dictionary = KINDS[kind]
		var c := MarkFx.color_of(kind)
		var size := 0.54 if full <= 4 else 0.42
		var pieces := []
		for i in full:
			var a := TAU * i / full
			pieces.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * size * _size), Vector3(sin(a), 0, cos(a))), i])
		_layer(look.own, pieces, {"low": c.darkened(0.65), "high": c.lightened(0.15), "hot": c, "glow": 1.0, "rim": 0.12, "bob": 0.05,
			"face": 1.0 if look.own in FLAT else 0.0}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_radius = body + 0.32 * _size
		_place(_layers[0])

	## Own stacks sit one above the other, the first at the waist.
	func at_waist(slot: int) -> void:
		position.y = (0.95 - 0.38 * slot) * _size

	## A piece standing `turn` round the ring, tipped `lean` outward. The ones
	## nearest the camera are lower and straighter.
	func _stand(turn: float, r: float, size: Vector3, lean: float) -> Transform3D:
		var near := clampf(cos(turn) * 1.4, 0.0, 1.0)
		var s := size * _size
		s.y *= 1.0 - 0.28 * near
		return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean * (1.0 - 0.6 * near)) * Basis.from_scale(s), Vector3(sin(turn), 0, cos(turn)) * r)

	func _layer(mesh: String, pieces: Array, set_to: Dictionary) -> MultiMeshInstance3D:
		var at := pieces.map(func(p: Array) -> Transform3D: return p[0])
		var paint: Dictionary = KINDS[kind].duplicate()
		paint.merge(set_to, true)
		var mi := MarkFx.pieces(mesh, at, paint.low, paint.high, paint.hot, set_to)
		mi.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
		add_child(mi)
		_layers.append([mi.multimesh, mi.material_override, pieces])
		_place(_layers.back())
		return mi

	func _place(layer: Array) -> void:
		var mm: MultiMesh = layer[0]
		for i in layer[2].size():
			var t: Transform3D = layer[2][i][0]
			if mm.mesh == MarkMesh.of("gum"):
				t.basis = t.basis.scaled(Vector3(_radius, 1.4 * _size, _radius))
			else:
				t.origin = Vector3(t.origin.x * _radius, t.origin.y, t.origin.z * _radius)
			mm.set_instance_transform(i, t)
			mm.set_instance_custom_data(i, Color(_out[layer[2][i][1]], RiseFx.odd(i), 0, 0))

	func _place_props() -> void:
		for p in _props:
			var t: Transform3D = p[1]
			var out: float = _out[p[2]]
			p[0].visible = out > 0.01
			p[0].transform = Transform3D(t.basis.scaled(Vector3.ONE * maxf(out, 0.01) * DRONE * _size), t.origin * _radius)

	func _motes(tex: String, amount: int) -> void:
		_glow = AbilityFx.particles(self, {"tex": tex, "col": KINDS[kind].hot, "ring": [0.9, 1.0], "pos": Vector3(0, 0.15, 0),
			"amount": amount, "life": 0.7, "speed": 0.9, "dir": Vector3.UP, "spread": 12.0, "size": 0.16})
		_glow.emitting = false

	func ring_to(r: float) -> void:
		if is_equal_approx(r, _radius):
			return
		_radius = r
		for l in _layers:
			_place(l)
		_place_props()
		if _glow != null:
			_glow.emission_ring_radius = r
			_glow.emission_ring_inner_radius = r * 0.9

	func aim(n: int, _max: int, seconds: float) -> void:
		if n != count:
			_settled = false
		count = n
		left = seconds

	func _process(delta: float) -> void:
		var was := _ready_now
		_ready_now = move_toward(_ready_now, 1.0 if count >= full and full > 1 else 0.0, delta * 5.0)
		if not _settled:
			_step(delta)
		visible = _settled == false or count > 0
		if not visible:
			# Ready for the next first mark, without the full set's sparks.
			_ready_now = 0.0
			if _glow != null:
				_glow.emitting = false
			return
		var warn := clampf((WARN - left) * 6.0, 0.0, 1.0) if count > 0 and not KINDS[kind].get("brief", false) else 0.0
		for l in _layers:
			l[1].set_shader_parameter("ready", _ready_now)
			l[1].set_shader_parameter("warn", warn)
		if _glow != null and (was > 0.5) != (_ready_now > 0.5):
			_glow.emitting = _ready_now > 0.5
		var size := 1.0 if mine else OTHERS
		scale = Vector3(1, size, 1)
		if KINDS[kind].has("own"):
			_spin += delta * lerpf(0.9, 3.2, _ready_now)
			rotation.y = _spin
			return
		match kind:
			"night":
				_spin += delta * lerpf(1.1, 5.0, _ready_now)
				rotation.y = _spin
			"flock":
				_spin += delta * lerpf(1.8, 3.6, _ready_now)
				rotation.y = _spin
				position.y = 0.62 * _size
				# They blink out one last time instead of flickering like the pieces do.
				for p in _props:
					p[0].position.y = 0.06 * sin(_spin * 2.0 + p[2] * 2.1)
					p[0].visible = _out[p[2]] > 0.01 and (warn <= 0.0 or fmod(left * 5.0, 1.0) < 0.6)

	## Snaps new pieces out with a little overshoot and pulls spent ones in.
	func _step(delta: float) -> void:
		_settled = true
		var steps := clampi(ceili(delta * 90.0), 1, 12)
		var dt := minf(delta / steps, 0.02)
		for i in full:
			var want := 1.0 if i < count else 0.0
			for k in steps:
				_speed[i] += ((want - _out[i]) * 420.0 - _speed[i] * 24.0) * dt
				_out[i] = maxf(_out[i] + _speed[i] * dt, 0.0)
			if absf(want - _out[i]) > 0.004 or absf(_speed[i]) > 0.05:
				_settled = false
			else:
				_out[i] = want
				_speed[i] = 0.0
		_place_props()
		for l in _layers:
			for i in l[2].size():
				l[0].set_instance_custom_data(i, Color(_out[l[2][i][1]], RiseFx.odd(i), 0, 0))


const SHADER := preload("res://visuals/shaders/fx_mark.gdshader")
