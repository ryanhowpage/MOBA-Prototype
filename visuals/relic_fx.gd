class_name RelicFx
extends RefCounted
## Visual cues for Relay gate relics (core/relics.gd), in each relic's own
## color. Every relic effect sends one Game.fx "relic" event with info
## {relic, cue, target, r}; FxDirector.describe packs it as rid (relic id),
## rk (cue), tgt and r, so online clients draw the same as offline.
## Cues: "won" / "upgraded" (a relic gained or a tier up), "pierce"
## (Railcharge), "slow" (Singularity Lens), "opener" and "reset" (Phase
## Drive), "pull" (Gravity Anchor), "field" (Bastion Field, r = radius),
## "surge" (Momentum Core at full stacks), "plating" (Hull Plating's
## shield), "prism" (Resonance Prism's shield on an ally).

static var _colors := {}


## The relic's color, found by id (RelicData.color).
static func color_of(rid: String) -> Color:
	if not _colors.has(rid):
		var r: RelicData = Relics.by_id(rid)
		_colors[rid] = r.color if r != null else Color(0.75, 0.6, 1.0)
	return _colors[rid]


static func play(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(u):
		return
	var cue := str(ev.get("rk", ""))
	var col := color_of(str(ev.get("rid", "")))
	var sc := AbilityFx._scale(u)
	if cue in ["pierce", "opener", "pull", "field"]:
		# These stay where they went off.
		var root := AbilityFx.spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 1.4)
		if root == null:
			return
		match cue:
			"pierce":
				_pierce(root, u, ev.get("tgt"), col, sc)
			"opener":
				_opener(root, col, sc)
			"pull":
				_pull(root, col, sc, float(ev.get("r", 6.0)))
			"field":
				_field(root, u, col, float(ev.get("r", 6.0)), maxf(float(ev.get("d", 4.0)), 1.0))
		return
	# The rest ride on the Voyager and end if they fall.
	var on := AbilityFx.attach_root(u, 1.5)
	if on == null:
		return
	on.global_basis = Basis.IDENTITY
	GearFx.tie(on)
	match cue:
		"won", "upgraded":
			_gained(on, col, sc, cue == "upgraded")
		"slow":
			_lens(on, col, sc)
		"reset":
			_reset(on, col, sc)
		"surge":
			_surge(on, col, sc)
			var d := float(ev.get("d", 3.0))
			if d > 0.0:
				hold(u, col, d, "wheel")
		"plating":
			_plating(on, col, sc)
		"prism":
			_prism(on, col, sc)


## A relic taken from the gate, or a tier up: its pieces fly in, lock into one
## stone in front of the chest and the light goes up through it.
static func _gained(root: Node3D, c: Color, sc: float, tier_up: bool) -> void:
	OrbitFx.hang(root, RiseFx.crystal(), c.darkened(0.45), c, OrbitFx.ring(7, 0.95 * sc, 0.45 * sc, Vector3(0.3, 0.8, 0.3) * sc, 0.0, 0.3, 0.15), 1.25,
		{"from_r": 3.0, "from_y": 0.9, "to_r": 0.1, "to_y": 0.5, "spin": 3.4, "whirl": 2.5, "enter": 0.4, "leave": 0.3, "glow": 0.9, "trim": 0.55, "near": 0.7})
	RayFx.light(root, StrandFx.tint(c), [[Vector3(0, 0, -0.35) * sc, Vector3(0, 3.6 * sc, 0), 1.0 * sc, 0.3]], 0.75, {"taper": 0.35})
	var turns := [[Transform3D(Basis.from_scale(Vector3(0.85, 2.0, 0.85) * sc), Vector3.ZERO), 0.15, 0.3 * sc], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.85, 2.0, 0.85) * sc), Vector3.ZERO), 0.15, 0.3 * sc]]
	StrandFx.up(root, StrandFx.helix(1.4, 0.55), StrandFx.tint(c), turns, 1.0, {"draw_time": 0.4, "spin": 2.4, "wisp": 0.25})
	PuffFx.burst(root, c.darkened(0.5), c.lightened(0.6), PuffFx.ring(10, 0.6 * sc, 0.9 * sc, 2.4, 0.5, 0.35), 0.8, 0.35)
	PaneFx.pool(root, c, 2.2 * sc, 1.2, 0.5)
	if tier_up:
		# A tier up stacks one more ring of plates on it.
		for k in 3:
			var plates := PaneFx.ring(6, (1.05 - 0.14 * k) * sc, Vector2(0.4, 0.4) * sc, 0.0, 0.12 * k)
			for p in plates:
				p[0].origin.y = (0.4 + 0.55 * k) * sc
			PaneFx.up(root, PaneFx.hex(), ItemProcFx._glass(c), plates, 0.95, {"glass": 0.4, "edge": 1.4, "spin": 2.4 if k % 2 == 0 else -2.4})


## Railcharge: the slug goes on through the first target into this one.
static func _pierce(root: Node3D, u, first, c: Color, sc: float) -> void:
	var chest := Vector3(0, 1.0 * sc, 0)
	var way := Vector3(0.8, 0, 0.6)
	# Only from someone the viewer can see: a line out of the fog would point.
	var seen: bool = AbilityFx._ok(first) and first != u and AbilityFx.viewer_sees(first)
	if seen:
		var line: Vector3 = u.global_position - first.global_position
		line.y = 0.0
		if line.length() > 0.05:
			way = line.normalized()
			RayFx.light(root, StrandFx.tint(c), [[chest - line - way * 1.2, line + way * 2.6, 0.5 * sc, 0.0]], 0.3, {"boil": 0.6})
			for i in 3:
				RayFx.hoop(root, chest - line * (0.8 - 0.3 * i), way, c.lightened(0.3), (0.55 - 0.08 * i) * sc, 0.34 + 0.06 * i, 0.12)
			ArcFx.strike(root, [c.darkened(0.4), c, "FFFFFF"], [[chest - line, chest, 0.5, 0.03]], 0.35, 0.35)
	RayFx.hoop(root, chest, way, c, 1.1 * sc, 0.4, 0.14)
	TossFx.fling(root, TossFx.shard(), ItemProcFx.STEEL, c, 9, chest, {"aim": way, "out": 5.0, "up": 2.8, "size": 0.24 * sc, "heat": 1.0, "life": 0.75, "metal": 0.5})
	FlameFx.light(root, ["B8560A", c, "FFFFFF"], [[chest + way * 0.15, 0.6 * sc, 1.3 * sc, 0.0, (way + Vector3(0, 0.25, 0)).normalized()]], 0.32, Vector2.ZERO, false)
	PuffFx.burst(root, Color("4A443C"), Color("D8CDB8"), ItemProcFx._gust(chest, way, 5, 3.6, 0.7 * sc), 0.65, 0.4)
	ItemProcFx._sparks(root, chest, Color(2.0, 1.6, 0.7), 16, 5.0)


## Singularity Lens: a small collapsed star at their feet drags on them.
static func _lens(root: Node3D, c: Color, sc: float) -> void:
	var at := Vector3(0, 0.42, 0.62) * sc
	HoleFx.open(root, at, 0.2 * sc, [c.darkened(0.35), c, "FFFFFF"], 0.95, {"open": 0.14, "shut": 0.16, "spin": 2.0})
	var pull := []
	for i in 5:
		pull.append(ItemProcFx._hoop_at(1.35 * sc, (0.2 + 0.3 * i) * sc, 0.17 * sc, 0.09 * i, TAU * i / 5.0))
	StrandFx.up(root, StrandFx.arc(1.5), StrandFx.tint(c), pull, 0.6, {"swell": Vector2(1.0, 0.35), "spin": 4.0, "climb": -0.5, "wisp": 0.4})
	OrbitFx.hang(root, OrbitFx.scrap(), Color("4A4458"), c, OrbitFx.ring(7, 0.95 * sc, 0.4 * sc, Vector3.ONE * 0.2 * sc, 0.0, 0.5, 0.2), 0.85,
		{"from_r": 1.8, "to_r": 0.15, "to_y": -0.1, "spin": 4.5, "whirl": 3.0, "tumble": 3.0, "enter": 0.15, "leave": 0.35, "glow": 0.6})
	PaneFx.pool(root, c, 1.6 * sc, 0.9, 0.35)


## Phase Drive, out of the dark: two cuts of light cross on the target.
static func _opener(root: Node3D, c: Color, sc: float) -> void:
	for s: float in [-1.0, 1.0]:
		var hand := ItemProcFx._turned(root, Vector3(0, 1.0 * sc, -0.2 * sc), Vector3(0.12 * s, 0, 1).normalized(), 0.8 * s)
		RibbonFx.slash(hand, [c.darkened(0.45), c, "FFFFFF"], 1.5 * sc, 0.45 * sc, -1.8 * s, 1.8 * s, 0.1, 0.08, 0.3)
	PaneFx.up(root, PaneFx.shard(), ItemProcFx._glass(c), PaneFx.splinters(12, Vector3(0, 1.0 * sc, 0), 0.5 * sc, 0.09), 0.6, {"fly": 2.2, "glass": 0.7})
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(1.7 * sc, 0.4 * sc, 0.24, 0.08)], 0.45, {"swell": Vector2(0.15, 1.0)})
	PuffFx.burst(root, Color("1C1C3A"), c.lightened(0.3), PuffFx.ring(9, 0.35 * sc, 0.8 * sc, 2.8, 0.6, 0.08), 0.65, 0.4)
	PaneFx.pool(root, c, 1.8 * sc, 0.5, 0.55)


## Phase Drive reset: the drive's rings spin back up round the body.
static func _reset(root: Node3D, c: Color, sc: float) -> void:
	for i in 3:
		GearFx.turn(root, GearFx.ring_gear(), ItemProcFx.STEEL, Vector3(0, (0.3 + 0.55 * i) * sc, 0), (0.95 - 0.1 * i) * sc, 9.0 if i % 2 == 0 else -9.0, 0.75 + 0.1 * i, 0.18, c)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(0.98 * sc, 0.15, 0.26, 0.0), ItemProcFx._hoop_at(0.98 * sc, 0.15, 0.22, 0.14), ItemProcFx._hoop_at(0.98 * sc, 0.15, 0.18, 0.28)],
		0.6, {"climb": 2.8, "swell": Vector2(1.0, 0.8)})
	FlameFx.light(root, [c.darkened(0.45), c, "FFFFFF"], FlameFx.ring(6, 0.8 * sc, 0.5 * sc, 0.75 * sc), 0.55, Vector2.ZERO, false)
	PaneFx.pool(root, c, 1.7 * sc, 0.8, 0.45)


## Gravity Anchor: everything within reach is dragged in to a black heart.
static func _pull(root: Node3D, c: Color, sc: float, r: float) -> void:
	HoleFx.open(root, Vector3(0, 1.0 * sc, -0.55 * sc), 0.42 * sc, [c.darkened(0.35), c, "FFFFFF"], 0.95, {"open": 0.16, "shut": 0.2, "spin": 2.4, "tilt": 0.3})
	var arcs := []
	for i in 9:
		arcs.append(ItemProcFx._hoop_at(r * (0.78 + 0.2 * RiseFx.odd(i)), 0.2 + 0.9 * RiseFx.odd(i * 3), 0.26, 0.03 * i, TAU * i / 9.0))
	StrandFx.up(root, StrandFx.arc(0.8), StrandFx.tint(c), arcs, 0.65, {"swell": Vector2(1.0, 0.1), "spin": 2.6, "wisp": 0.4})
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(r, 0.2, 0.32, 0.0)], 0.5, {"swell": Vector2(1.0, 0.12)})
	for kind in 2:
		OrbitFx.hang(root, OrbitFx.rock(kind) if kind == 0 else OrbitFx.scrap(), Color("59616F"), c, OrbitFx.ring(9, r * 0.75, 0.35, Vector3.ONE * (0.34 + 0.06 * kind), 0.0, 0.6, 0.25, 0.35 * kind), 0.7,
			{"from_r": 1.0, "from_y": -0.5, "to_r": 0.08, "to_y": 0.6, "whirl": 1.6, "spin": 0.4, "tumble": 3.5, "enter": 0.14, "leave": 0.5, "glow": 0.3})
	PuffFx.burst(root, Color("3A3852"), c.lightened(0.45), PuffFx.ring(16, r * 0.8, 1.2, -r * 1.9, 0.3), 0.75, 0.4)
	PaneFx.pool(root, c, r * 0.6, 0.9, 0.3)


## Bastion Field: a wall of hard light runs up all round the rim, and every
## ally it protects keeps a set of plates for as long as the resists last.
static func _field(root: Node3D, u, c: Color, r: float, secs: float) -> void:
	PaneFx.up(root, PaneFx.panel(), ItemProcFx._glass(c), PaneFx.ring(16, r * 0.95, Vector2(r * 0.36, 1.25), 0.22, 0.0, 0.008), 1.1, {"unfold": 1.2, "glass": 0.3, "edge": 1.3, "tiles": 5.0, "leave": 0.4})
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(r, 0.2, 0.36, 0.0)], 0.55, {"swell": Vector2(0.1, 1.0)})
	PuffFx.burst(root, c.darkened(0.45), c.lightened(0.6), PuffFx.ring(14, r * 0.3, 1.1, r * 1.8, 0.35), 0.75, 0.3)
	PaneFx.pool(root, c, r, 0.7, 0.25)
	for ally in Game.units:
		if is_instance_valid(ally) and ally.alive and ally.get("is_champion") == true and ally.team == u.team \
				and Game.flat_dist(ally.global_position, u.global_position) <= r + ally.radius:
			hold(ally, c, secs, "plates")


## Momentum Core at full stacks: the flywheel catches with a kick of flame.
static func _surge(root: Node3D, c: Color, sc: float) -> void:
	FlameFx.light(root, ["A8280A", c.lerp(Color("FF9A3A"), 0.5), "FFF0C8"], FlameFx.ring(8, 0.7 * sc, 0.7 * sc, 1.15 * sc), 0.6)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(1.8 * sc, 0.6 * sc, 0.26, 0.0)], 0.45, {"swell": Vector2(0.35, 1.0)})
	PuffFx.burst(root, Color("4A3630"), Color("F0C8B0"), PuffFx.ring(9, 0.5 * sc, 0.8 * sc, 2.6, 0.5), 0.65, 0.35)
	ItemProcFx._grind(root, 0.8 * sc, Color(2.0, 1.1, 0.5), 16)
	PaneFx.pool(root, c, 1.8 * sc, 0.6, 0.5)


## Hull Plating: solid armor slams on from all sides.
static func _plating(root: Node3D, c: Color, sc: float) -> void:
	for row in 2:
		OrbitFx.hang(root, RiseFx.plate(), Color("77849A"), c, OrbitFx.ring(5, 0.86 * sc, (0.15 + 0.72 * row) * sc, Vector3(0.78, 0.8, 0.7) * sc, 0.07 * row, 0.0, 0.0, PI / 5.0 * row), 0.95,
			{"from_r": 2.6, "from_y": 0.3, "to_r": 0.9, "to_y": 0.0, "enter": 0.14, "leave": 0.2, "spin": 0.0, "bob": 0.0, "glow": 0.3, "trim": 0.88, "metal": 0.55, "rough": 0.4})
	ItemProcFx._grind(root, 0.9 * sc, Color(1.8, 1.7, 1.3), 18)
	PuffFx.burst(root, Color("59616F"), Color("E2E8F0"), PuffFx.ring(7, 0.8 * sc, 0.6 * sc, 1.4, 0.4, 0.12), 0.55, 0.35)
	PaneFx.pool(root, c, 1.4 * sc, 0.4, 0.4)


## Resonance Prism: tall facets ring the ally and hum.
static func _prism(root: Node3D, c: Color, sc: float) -> void:
	PaneFx.up(root, PaneFx.sail(), ItemProcFx._glass(c), PaneFx.ring(6, 0.95 * sc, Vector2(0.95, 1.95) * sc, -0.3, 0.0, 0.03), 1.05, {"unfold": 0.6, "glass": 0.4, "edge": 1.4, "spin": 1.6, "leave": 0.35})
	RiseFx.up(root, RiseFx.crystal(), c.darkened(0.4), c.lightened(0.5), RiseFx.ring(6, 1.05 * sc, Vector3(0.24, 0.5, 0.24) * sc, 0.25, 0.05, 0.3, 0.5), 0.95, 0.8)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(1.0 * sc, 0.4 * sc, 0.2, 0.1), ItemProcFx._hoop_at(1.0 * sc, 0.9 * sc, 0.16, 0.2), ItemProcFx._hoop_at(1.0 * sc, 1.4 * sc, 0.13, 0.3)],
		0.6, {"swell": Vector2(0.7, 1.35), "beads": 6.0})
	PaneFx.pool(root, c, 1.5 * sc, 0.9, 0.4)


## What stays on unit `u` in relic color `c` for `secs`: Bastion Field's
## "plates" or Momentum Core's spinning "wheel". One of each per unit: a new
## one replaces the old, and it ends when `u` falls.
static func hold(u, c: Color, secs: float, kind: String) -> void:
	if not AbilityFx._ok(u) or not AbilityFx.enabled():
		return
	var sc := AbilityFx._scale(u)
	var on := OrbitFx.wear(u, "RelicAura_" + kind, secs)
	on.global_basis = Basis.IDENTITY
	if kind == "plates":
		var plates := PaneFx.ring(4, 0.98 * sc, Vector2(0.62, 0.8) * sc, 0.0, 0.1, 0.05)
		for p in plates:
			p[0].origin.y = 0.5 * sc
		PaneFx.up(on, PaneFx.panel(), ItemProcFx._glass(c), plates, secs, {"unfold": 0.6, "glass": 0.32, "edge": 1.2, "spin": 1.1, "leave": 0.4})
		return
	GearFx.turn(on, GearFx.ring_gear(), Color("6A5A58"), Vector3(0, 0.62 * sc, 0), 0.9 * sc, 11.0, maxf(secs, 0.6), 0.2, c)
	StrandFx.up(on, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(0.92 * sc, 0.62 * sc, 0.2, 0.0)], secs, {"beads": 4.0, "spin": 9.0})
	var embers := AbilityFx.particles(on, {"tex": "spark", "col": Color(2.0, 0.95, 0.45), "size": 0.08, "amount": 12, "life": 0.5, "ring": [0.8 * sc, 0.95 * sc],
		"pos": Vector3(0, 0.62 * sc, 0), "dir": Vector3.UP, "spread": 50.0, "speed": 1.8, "gravity": Vector3(0, -4, 0)})
	embers.tangential_accel_min = 8.0
	embers.tangential_accel_max = 12.0


## A plain ring and glow on unit `u` in `rec`'s color that holds for `secs`,
## then fades. Only the Reactor Modules (visuals/reactor_fx.gd) still use it.
## One per unit and color: a new one replaces the old.
static func held_aura(u, rec: Dictionary, secs: float, sparks: bool) -> void:
	if not AbilityFx._ok(u) or not AbilityFx.enabled():
		return
	var nm := "RelicAura_" + str(rec.get("color", Color.WHITE).to_html())
	var old = u.get_node_or_null(nm)
	if old != null:
		old.name = nm + "_old"
		old.queue_free()
	var root := AbilityFx.attach_root(u, secs)
	if root == null:
		return
	root.name = nm
	var sc := AbilityFx._scale(u)
	var col: Color = rec.color
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, rec.accent, 1.25 * sc, 0.2)
	var inner := AbilityFx._still_ring(root, Vector3.ZERO, col, 0.9 * sc, 0.12)
	var glow := AbilityFx.sprite(Color(col, 0.6), 2.4 * sc, "dot", Vector3(0, 1.0 * sc, 0))
	root.add_child(glow)
	var rise := {"tex": "spark", "col": col, "pos": Vector3(0, 0.15, 0), "amount": 14 if sparks else 8,
		"life": 0.9, "speed": 1.6, "dir": Vector3.UP, "spread": 8.0, "size": 0.1 * sc,
		"ring": [0.9 * sc, 1.1 * sc], "gravity": Vector3.ZERO}
	AbilityFx.particles(root, rise)
	# A slow pulse, then a fade over the last half second.
	var tw := ring.create_tween().set_loops(int(ceil(secs / 0.8)))
	tw.tween_property(ring, "scale", Vector3(1.4 * sc, 1, 1.4 * sc), 0.4)
	tw.tween_property(ring, "scale", Vector3(1.25 * sc, 1, 1.25 * sc), 0.4)
	# Hold, then fade every part together over the last half second.
	var fade := root.create_tween().set_parallel(true)
	var delay := maxf(0.0, secs - 0.5)
	for n in [ring, inner]:
		var m: ShaderMaterial = n.material_override
		fade.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.5).set_delay(delay)
	fade.tween_property(glow, "transparency", 1.0, 0.5).set_delay(delay)
