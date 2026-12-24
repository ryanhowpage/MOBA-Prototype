extends FxKit
## Every item's effects, for all the "item:" keys. The active abilities are
## here; the passives that go off on their own are in visuals/item_proc_fx.gd.
## It draws the whole of each cast, buff and hit (plain is off): real things
## that stand up off the deck, as with the Voyagers' own kits.

const STEEL := Color("66788C")
const DARK := Color("2E3642")
const COPPER := Color("B4703A")
const COLD := ["5A7F96", "BFE6F2", "FFFFFF"]
## How long a grapnel's cable may stay out (s).
const CABLE_TIME := 5.0
## Where Charge Beacon stands beside its caster, clear of the name plate.
const BEACON_AT := Vector3(-0.95, 0, 0.1)


func _init() -> void:
	shader = preload("res://visuals/fx_kits/item.gdshader")
	grounds = ["containment", "mending", "harness_guard", "clearing"]
	shapes = ["item_grapnel", "ion_bolt"]
	motes = false
	plain = false


func _id(rec: Dictionary) -> String:
	return str(rec.key).get_slice(":", 1)


func _active(id: String) -> AbilityData:
	var it := ItemProcFx.item(id)
	return it.active if it != null else null


func _glass(c: Color) -> Array:
	return ItemProcFx._glass(c)


# --------------------------------------------------------------- casting them

## The cast at the caster's feet, before anything that needs a direction.
func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var c: Color = rec.color
	var a: Color = rec.accent
	var id := _id(rec)
	match id:
		"amplifier_array":
			# Three rings of signal lift off the array.
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(1.5 * sc, 0.35, 0.22, 0.0), ItemProcFx._hoop_at(1.2 * sc, 0.6, 0.18, 0.09), ItemProcFx._hoop_at(0.9 * sc, 0.85, 0.15, 0.18)],
				0.7, {"swell": Vector2(0.3, 1.0), "climb": 1.2, "beads": 6.0, "spin": 1.5})
			PaneFx.pool(root, c, 1.8 * sc, 0.6, 0.45)
		"burst_capacitor":
			var bolts := ArcFx.crawl(7, 1.7 * sc, 0.42 * sc, 0.5)
			ArcFx.strike(root, ["B88A08", c, "FFFFFF"], bolts, 0.4, 0.25)
			PuffFx.burst(root, Color("6A6A60"), Color("FBF8DC"), PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 2.4, 0.5), 0.65, 0.4)
			PaneFx.pool(root, c, 1.9 * sc, 0.45, 0.55)
		"charge_beacon":
			_beacon(root, c, sc)
		"grapnel_launcher":
			PuffFx.burst(root, Color("5E6468"), Color("DCE2E4"), PuffFx.ring(6, 0.35 * sc, 0.6 * sc, 1.4, 0.7), 0.55, 0.45)
		"hardlight_cocoon":
			PaneFx.pool(root, c, 1.6 * sc, 0.7, 0.5)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(1.7 * sc, 0.15, 0.24, 0.0)], 0.5, {"swell": Vector2(1.0, 0.62), "climb": 2.6})
			PuffFx.burst(root, c.darkened(0.45), c.lightened(0.6), PuffFx.ring(9, 0.9 * sc, 0.8 * sc, 1.4, 0.4), 0.6, 0.3)
		"interceptor_harness":
			PuffFx.burst(root, Color("5E7680"), Color("E8FBFF"), PuffFx.ring(9, 0.5 * sc, 0.85 * sc, 2.4, 0.6), 0.7, 0.45)
		"ion_lance":
			ArcFx.strike(root, [c.darkened(0.45), c, "FFFFFF"], ArcFx.cage(5, 0.6 * sc, 1.5 * sc, 0.32 * sc, 0.5), 0.3, 0.25)
			PaneFx.pool(root, c, 1.3 * sc, 0.4, 0.5)
		"stasis_projector":
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(0.8 * sc, 0.9 * sc, 0.2, 0.0), ItemProcFx._hoop_at(0.8 * sc, 1.2 * sc, 0.14, 0.06)], 0.5, {"beads": 5.0, "spin": 4.0})
		"survey_drone":
			PuffFx.burst(root, Color("4C6A66"), Color("E6FFFA"), PuffFx.ring(5, 0.3 * sc, 0.5 * sc, 1.1, 1.1), 0.5, 0.35)
		"clarity_relay":
			_prism(root, c, sc)
		"mender_pylon", "quarantine_field":
			StrandFx.up(root, StrandFx.helix(0.8, 0.7), StrandFx.tint(c), [[Transform3D(Basis.from_scale(Vector3(0.6, 1.4, 0.6) * sc), Vector3.ZERO), 0.0, 0.24 * sc]], 0.55, {"draw_time": 0.2, "spin": 3.0})
		"phase_blinker":
			_phase_out(root, c, a, sc)
		"censer_heal":
			ItemProcFx.censer_heal(root, c, a, sc)
		_:
			ItemProcFx.draw(id, root, rec, sc)


func warm_extra(target: Node3D, rec: Dictionary) -> void:
	help(target, rec, 1.0, target, null)
	# Skip world-space placement of hits and arrivals.
	if _id(rec) in ItemProcFx.ON_HOLDER:
		ItemProcFx.draw(_id(rec), target, rec, 1.0)
	else:
		_deck_hit(target, rec, 1.0, target, null)
	match _id(rec):
		"survey_drone":
			_survey(target, rec.color, rec.accent)
		"phase_blinker":
			_phase_in(target, rec.color, rec.accent, 1.0)
		"grapnel_launcher", "ion_lance":
			acted({}, target, target, rec)


## The rest of the cast: where it is aimed, how far it reaches.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if not AbilityFx.viewer_sees(u):
		# Nothing where a hidden caster stands; an arrival below may still show.
		root.hide()
	var c: Color = rec.color
	var a: Color = rec.accent
	var sc := AbilityFx._scale(u)
	var aim := AbilityFx.aim_dir(ev, u)
	var chest := Vector3(0, 1.1 * sc, 0)
	match _id(rec):
		"grapnel_launcher":
			RayFx.hoop(root, chest + aim * 0.7, aim, a, 0.5 * sc, 0.3, 0.12)
			TossFx.fling(root, GearFx.nut(), STEEL, a, 4, chest + aim * 0.5, {"out": 2.0, "up": 2.8, "size": 0.12, "heat": 0.4, "life": 0.6, "metal": 0.7})
		"ion_lance":
			for i in 3:
				RayFx.hoop(root, chest + aim * (0.7 + 0.5 * i), aim, a if i == 1 else c, (0.62 - 0.12 * i) * sc, 0.3 + 0.07 * i, 0.12)
			RayFx.light(root, StrandFx.tint(c), [[chest + aim * 0.4, aim * 2.4, 0.6 * sc, 0.0]], 0.22, {"taper": 0.5})
		"survey_drone", "phase_blinker":
			# Online the caster may already stand where it lands: the event knows
			# where it took off.
			var from := Vector3(float(ev.get("x", u.global_position.x)), 0.0, float(ev.get("z", u.global_position.z)))
			var to := Vector3(float(ev.get("px", from.x)), 0.0, float(ev.get("pz", from.z))) - from
			var dest: Vector3 = from + to.limit_length(float(ev.get("rng", to.length())))
			var left_seen: bool = Game.viewer_sees_landing(int(u.team), from)
			if Game.flat_dist(root.global_position, from) > 0.5:
				root.global_position = Vector3(from.x, root.global_position.y, from.z)
				root.visible = root.visible and left_seen
			# An arrival in the fog stays hidden from the other team.
			if not Game.viewer_sees_landing(int(u.team), dest):
				return
			# Unseen on ground the viewer can see: the blinker is stealthed, so
			# where it lands stays secret too.
			if _id(rec) == "phase_blinker" and not AbilityFx.viewer_sees(u) and (left_seen or u.get("stealthed") == true):
				return
			if _id(rec) == "survey_drone":
				_survey(AbilityFx.spawn_root(dest, 1.7), c, a)
			else:
				_phase_in(AbilityFx.spawn_root(dest, 1.2), c, a, sc)


## An effect reaching `u`: the haste, the stasis, the guard, the cleanse. It
## rides on `u` and ends if they fall.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if not AbilityFx.viewer_sees(u):
		return true
	var c: Color = rec.color
	var a: Color = rec.accent
	GearFx.tie(root)
	match _id(rec):
		"censer_heal":
			ItemProcFx.censer_heal(root, c, a, sc)
		"amplifier_array":
			_amplify(root, c, a, sc)
			if AbilityFx._ok(src) and src != u:
				ArcFx.link(src, u, [c.darkened(0.4), c, "FFFFFF"], 0.4, 0.45)
		"burst_capacitor":
			_capacitors(root, c, sc)
		"charge_beacon":
			_heel_jets(root, c, a, sc)
		"hardlight_cocoon":
			_cocoon(u, c, a, sc)
		"stasis_projector":
			_projected(u, src, c, a, sc)
		"interceptor_harness":
			_guard(root, u, src, c, a, sc)
		"clarity_relay":
			# What clung to them cracks off, and clean light winds up.
			PaneFx.up(root, PaneFx.shard(), [c.darkened(0.7), c.darkened(0.35), c.lightened(0.5)], PaneFx.splinters(9, Vector3(0, 1.0 * sc, 0), 0.36 * sc, 0.12), 0.6, {"fly": 1.6, "glass": 0.8})
			StrandFx.up(root, StrandFx.helix(1.2, 0.75), StrandFx.tint(a), [[Transform3D(Basis.from_scale(Vector3(0.75, 1.9, 0.75) * sc), Vector3.ZERO), 0.1, 0.24 * sc], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.75, 1.9, 0.75) * sc), Vector3.ZERO), 0.1, 0.24 * sc]],
				0.85, {"draw_time": 0.28, "spin": 2.6, "wisp": 0.3})
	return true


## A passive going off on `u`. `root` is at its chest.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if not AbilityFx.viewer_sees(u):
		return
	var id := _id(rec)
	if id in ItemProcFx.ON_HOLDER:
		var on := AbilityFx.attach_root(u, 1.2)
		if on == null:
			return
		if not id in ItemProcFx.FACING:
			on.global_basis = Basis.IDENTITY
		GearFx.tie(on)
		ItemProcFx.draw(id, on, rec, sc)
		return
	root.global_position.y = 0.0
	_deck_hit(root, rec, sc, u, src)


func _deck_hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var id := _id(rec)
	if id == "ion_lance":
		_ion_hit(root, rec, sc, _way(u, src))
	elif id == "grapnel_launcher":
		ItemProcFx._sparks(root, Vector3(0, 1.0 * sc, 0), Color(1.9, 1.6, 0.6), 14, 4.0)
		TossFx.fling(root, TossFx.shard(), STEEL, rec.accent, 6, Vector3(0, 1.0 * sc, 0), {"out": 3.0, "up": 2.6, "size": 0.16 * sc, "heat": 0.6, "life": 0.6})
	else:
		ItemProcFx.draw(id, root, rec, sc, _way(u, src))
	if id == "anchor_bond" and AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		StrandFx.cord(src, u, 0.75, StrandFx.tint(rec.accent), ["2E3642", "8A98A8", "DCE3F2"], 0.26)


## Which way a hit on `u` came in, flat. It never gives away someone the
## viewer can't see.
func _way(u, src) -> Vector3:
	if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		var way: Vector3 = u.global_position - src.global_position
		way.y = 0.0
		if way.length() > 0.05:
			return way.normalized()
	return Vector3(0.8, 0, 0.6)


# --------------------------------------------------------------- the actives

## Six lit plates close round the chest and wind up.
func _amplify(root: Node3D, c: Color, a: Color, sc: float) -> void:
	root.global_basis = Basis.IDENTITY
	var plates := PaneFx.ring(6, 0.95 * sc, Vector2(0.52, 0.52) * sc, 0.0, 0.05)
	for p in plates:
		p[0].origin.y = 0.95 * sc
	PaneFx.up(root, PaneFx.hex(), _glass(c), plates, 1.1, {"gather": 0.0, "glass": 0.45, "edge": 1.3, "spin": 3.2})
	var spikes := []
	for i in 6:
		var t := TAU * i / 6.0
		spikes.append([Vector3(sin(t) * 0.55, 0.15, cos(t) * 0.55) * sc, Vector3(sin(t) * 0.12, 1.9 * (1.0 - 0.35 * maxf(cos(t), 0.0)), cos(t) * 0.12) * sc, 0.17 * sc, 0.04 * i])
	RayFx.light(root, [c.darkened(0.35), a.lerp(c, 0.45), "FFFFFF"], spikes, 0.6, {"taper": 0.7})
	PaneFx.pool(root, c, 1.4 * sc, 0.8, 0.4)


## Copper cells whirl round the waist, dumping their charge.
func _capacitors(root: Node3D, c: Color, sc: float) -> void:
	root.global_basis = Basis.IDENTITY
	OrbitFx.hang(root, _cell(), COPPER, c, OrbitFx.ring(4, 0.82 * sc, 0.6 * sc, Vector3(0.24, 0.52, 0.24) * sc, 0.0, 0.0), 0.95,
		{"spin": 9.0, "from_r": 0.3, "to_r": 1.8, "enter": 0.14, "leave": 0.25, "bob": 0.0, "glow": 1.4, "trim": 0.72, "metal": 0.7, "near": 1.0})
	ArcFx.strike(root, ["B88A08", c, "FFFFFF"], ArcFx.cage(6, 0.85 * sc, 1.7 * sc, 0.36 * sc, 0.4, 0.08), 0.6, 0.35)


## A beacon punches up out of the deck and its pulse rolls out over the team.
func _beacon(root: Node3D, c: Color, sc: float) -> void:
	var post := Node3D.new()
	root.add_child(post)
	post.position = BEACON_AT * sc + Vector3(0, -1.6 * sc, 0)
	AbilityFx._mesh(post, AbilityFx._cyl(0.09 * sc, 1.35 * sc), DarkRelay.hull_mat(STEEL), Vector3(0, 0.68 * sc, 0), Vector3.ZERO)
	AbilityFx._mesh(post, AbilityFx._cyl(0.2 * sc, 0.18 * sc), DarkRelay.hull_mat(DARK), Vector3(0, 0.09 * sc, 0), Vector3.ZERO)
	GearFx.prop(post, GearFx.lamp(), c, Transform3D(Basis.from_scale(Vector3.ONE * 0.5 * sc), Vector3(0, 1.32 * sc, 0)), 1.4, c)
	var tw := post.create_tween()
	tw.tween_property(post, "position:y", 0.0, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(1.0)
	tw.tween_property(post, "position:y", -1.9 * sc, 0.2)
	var reach := 8.0
	var data := _active("charge_beacon")
	if data != null:
		reach = maxf(data.radius, data.ally_radius) if maxf(data.radius, data.ally_radius) > 0.0 else reach
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(reach, 0.3, 0.34, 0.12), ItemProcFx._hoop_at(reach * 0.8, 0.5, 0.24, 0.24)], 0.6, {"swell": Vector2(0.06, 1.0)})
	ArcFx.strike(root, ["B88A08", c, "FFFFFF"], [[(BEACON_AT + Vector3(0, 1.6, 0)) * sc, Vector3(0.7, 0.1, 0.1) * sc, 0.4, 0.12], [(BEACON_AT + Vector3(0, 1.6, 0)) * sc, Vector3(-0.8, 0.1, -0.4) * sc, 0.4, 0.15], [(BEACON_AT + Vector3(0, 1.6, 0)) * sc, Vector3(0.2, 0.1, -1.6) * sc, 0.4, 0.18]], 0.4, 0.3)
	var foot := PuffFx.ring(7, 0.3 * sc, 0.65 * sc, 1.9, 0.6)
	for p in foot:
		p[0] += BEACON_AT * sc
	PuffFx.burst(root, Color("6A6A60"), Color("F6F4E0"), foot, 0.6, 0.45)


## Charge spilling off both heels as they take off.
func _heel_jets(root: Node3D, c: Color, a: Color, sc: float) -> void:
	var jets := []
	for s: float in [-1.0, 1.0]:
		jets.append([Vector3(s * 0.2, 0.28, -0.2) * sc, 0.45 * sc, 1.35 * sc, 0.0, Vector3(s * 0.12, 0.12, -1.0).normalized()])
	FlameFx.light(root, ["B8860A", c, a], jets, 0.75, Vector2.ZERO, false)
	ArcFx.strike(root, ["B88A08", c, "FFFFFF"], ArcFx.cage(4, 0.6 * sc, 1.4 * sc, 0.3 * sc, 0.5, 0.04), 0.45, 0.35)
	PuffFx.burst(root, Color("77745E"), Color("FFFDE6"), ItemProcFx._gust(Vector3(0, 0.25, -0.35) * sc, Vector3.FORWARD, 6, 2.8, 0.6 * sc), 0.6, 0.3)


## Hardlight tiles close from the deck to the crown, hold for the whole
## stasis and burst when it ends.
func _cocoon(u, c: Color, a: Color, sc: float) -> void:
	var secs := _stasis_time("hardlight_cocoon", 2.0)
	var on := OrbitFx.wear(u, "ItemCocoon", secs)
	on.global_basis = Basis.IDENTITY
	PaneFx.up(on, PaneFx.hex(), _glass(c), PaneFx.dome(1.22 * sc, 0.7 * sc, Vector3(0, 0.2, 0), 0.24), secs + 0.1, {"glass": 0.32, "edge": 1.5, "leave": 0.1})
	var c0 := c
	on.on_break = func(at: Node3D) -> void: _shatter(at, c0, sc)
	StrandFx.up(on, StrandFx.hoop(), StrandFx.tint(a.lerp(c, 0.5)), [ItemProcFx._hoop_at(1.26 * sc, 0.12, 0.2, 0.0)], secs, {"beads": 6.0, "spin": 0.8})


## Three projector plates stand round the ally with a beam from the caster.
func _projected(u, src, c: Color, a: Color, sc: float) -> void:
	var secs := _stasis_time("stasis_projector", 1.5)
	var on := OrbitFx.wear(u, "ItemProjector", secs)
	on.global_basis = Basis.IDENTITY
	PaneFx.up(on, PaneFx.panel(), _glass(c), PaneFx.ring(3, 1.15 * sc, Vector2(1.25, 1.9) * sc, -0.12, 0.0, 0.05, PI), secs + 0.1, {"unfold": 0.9, "glass": 0.34, "edge": 1.5, "tiles": 5.0, "leave": 0.1})
	RiseFx.up(on, RiseFx.crystal(), DARK, c, RiseFx.ring(3, 1.2 * sc, Vector3(0.3, 0.5, 0.3) * sc, 0.0, 0.0, 0.0, PI / 3.0), secs, 0.9, 0.45)
	var c0 := c
	on.on_break = func(at: Node3D) -> void: _shatter(at, c0, sc)
	if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		StrandFx.cord(src, u, 0.5, StrandFx.tint(a.lerp(c, 0.4)), [], 0.5)


func _shatter(root: Node3D, c: Color, sc: float) -> void:
	PaneFx.up(root, PaneFx.shard(), _glass(c), PaneFx.splinters(14, Vector3(0, 1.0 * sc, 0), 0.5 * sc), 0.6, {"fly": 1.9, "glass": 0.7})
	PaneFx.pool(root, c, 1.6 * sc, 0.4, 0.5)


func _stasis_time(id: String, fallback: float) -> float:
	var data := _active(id)
	return data.duration if data != null and data.duration > 0.0 else fallback


## Hard-light plates turn to face what comes at the ally.
func _guard(root: Node3D, u, src, c: Color, a: Color, sc: float) -> void:
	root.global_basis = Basis.IDENTITY
	PaneFx.up(root, PaneFx.panel(), _glass(c), PaneFx.ring(5, 1.05 * sc, Vector2(0.85, 1.35) * sc, 0.1, 0.0, 0.03), 1.0, {"unfold": 0.7, "glass": 0.34, "edge": 1.3, "spin": 0.7})
	PaneFx.pool(root, c, 1.4 * sc, 0.7, 0.4)
	if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		StrandFx.cord(src, u, 0.9, StrandFx.tint(c), ["1D3A44", "7FB4C2", "E8FBFF"], 0.3)


## Interceptor Harness: riding its own jets behind a pane of hard light.
func dash(u, rec: Dictionary) -> bool:
	if _id(rec) != "interceptor_harness":
		return false
	var sc := AbilityFx._scale(u)
	var c: Color = rec.color
	var lead := WakeFx.lead(u, 0.0)
	if lead != null:
		var bow := []
		for i in 3:
			var t := 0.75 * (i - 1)
			bow.append([Transform3D(Basis(Vector3.UP, t) * Basis(Vector3.RIGHT, -0.25) * Basis.from_scale(Vector3(0.85, 1.5, 1.0) * sc), Vector3(sin(t), 0.15, cos(t)) * 0.95 * sc), 0.0])
		PaneFx.up(lead, PaneFx.panel(), _glass(c), bow, 60.0, {"glass": 0.4, "edge": 1.4})
		var jets := []
		for s: float in [-1.0, 1.0]:
			jets.append([Vector3(s * 0.28, 1.15, -0.3) * sc, 0.6 * sc, 1.9 * sc, -0.3, Vector3(s * 0.1, 0.0, -1.0).normalized()])
		FlameFx.light(lead, [c.darkened(0.45), c, "FFFFFF"], jets, 60.0, Vector2.ZERO, false)
	WakeFx.behind(u, 1.0, func(root: Node3D, way: Vector3, _n: int) -> void:
		var side := way.cross(Vector3.UP)
		PuffFx.burst(root, Color("5E7680"), Color("E8FBFF"), [[side * 0.25 + Vector3(0, 0.35, 0), side * 1.2 + Vector3.UP * 0.6, 0.9, 0.0], [-side * 0.25 + Vector3(0, 0.35, 0), -side * 1.2 + Vector3.UP * 0.6, 0.85, 0.04]], 0.65, 0.4), 0.9)
	return true


## Ion Lance biting: a bright hole with the charge running out of it.
func _ion_hit(root: Node3D, rec: Dictionary, sc: float, way: Vector3) -> void:
	var c: Color = rec.color
	var chest := Vector3(0, 1.0 * sc, 0)
	RayFx.light(root, StrandFx.tint(c), [[chest - way * 0.9 * sc, way * 2.6 * sc, 0.6 * sc, 0.0]], 0.25, {"taper": 0.5})
	RayFx.hoop(root, chest, way, rec.accent, 1.1 * sc, 0.35, 0.12)
	RayFx.hoop(root, chest + way * 0.6 * sc, way, c, 0.7 * sc, 0.4, 0.12)
	var bolts := ArcFx.cage(5, 0.7 * sc, 1.6 * sc, 0.34 * sc)
	bolts.append_array(ArcFx.crawl(4, 1.3 * sc, 0.3, 0.4))
	ArcFx.strike(root, [c.darkened(0.45), c, "FFFFFF"], bolts, 0.45, 0.3)
	PaneFx.pool(root, c, 1.4 * sc, 0.45, 0.5)


## The drone's arrival: a ring of light combs the ground as far as it will see.
func _survey(root: Node3D, c: Color, a: Color) -> void:
	if root == null:
		return
	var data := _active("survey_drone")
	var wait: float = data.delay if data != null else 0.5
	PuffFx.burst(root, Color("4C6A66"), Color("E6FFFA"), PuffFx.ring(8, 0.3, 0.7, 1.9, 0.3), 0.6, 0.35)
	# A cone of light from its lens down to the deck, then the sweep.
	var fan := []
	for i in 9:
		var t := TAU * i / 9.0
		fan.append([Transform3D(Basis(Vector3.UP, t) * Basis(Vector3.RIGHT, 0.62) * Basis.from_scale(Vector3(1, 1.75, 1)), Vector3(sin(t), 0, cos(t)) * 1.02).translated(Vector3.ZERO), 0.03 * i, 0.09])
	for f in fan:
		# Each line leans in to the lens over the middle.
		var foot: Vector3 = f[0].origin
		var up := Vector3(0, 1.45, 0) - foot
		f[0] = Transform3D(Basis(Quaternion(Vector3.UP, up.normalized())) * Basis.from_scale(Vector3(1, up.length(), 1)), foot)
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(c), fan, wait + 0.6, {"beads": 4.0, "bead_speed": -2.0})
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(a.lerp(c, 0.5)), [ItemProcFx._hoop_at(1.02, 0.08, 0.16, 0.05)], wait + 0.5, {"beads": 5.0, "spin": 3.0})
	var r: float = data.radius if data != null and data.radius > 0.0 else 8.0
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(r, 0.35, 0.3, wait), ItemProcFx._hoop_at(r * 0.75, 0.6, 0.2, wait + 0.1)], 0.7, {"swell": Vector2(0.1, 1.0)})


## Folds shut where they were...
func _phase_out(root: Node3D, c: Color, a: Color, sc: float) -> void:
	var slices := []
	for i in 5:
		var y := 0.35 + 0.36 * i
		slices.append([Transform3D(Basis(Vector3.UP, 0.7 * i) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(1.5 - 0.12 * absf(i - 2), 1.5 - 0.12 * absf(i - 2), 1.0) * sc * 0.75), Vector3(0, y * sc, 0)), 0.03 * i])
	PaneFx.up(root, PaneFx.hex(), _glass(c), slices, 0.42, {"glass": 0.4, "edge": 1.4, "leave": 0.25, "spin": 5.0})
	PuffFx.burst(root, Color("1E1238"), c.darkened(0.1), PuffFx.ring(9, 0.95 * sc, 0.75 * sc, -2.6, 0.5), 0.5, 0.5)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(a.lerp(c, 0.6)), [ItemProcFx._hoop_at(1.5 * sc, 0.5 * sc, 0.2, 0.0), ItemProcFx._hoop_at(1.5 * sc, 1.2 * sc, 0.16, 0.05)], 0.4, {"swell": Vector2(1.0, 0.05), "spin": 6.0})


## ...and opens again where they come out.
func _phase_in(root: Node3D, c: Color, a: Color, sc: float) -> void:
	if root == null:
		return
	PaneFx.up(root, PaneFx.shard(), _glass(c), PaneFx.splinters(13, Vector3(0, 1.0 * sc, 0), 0.55 * sc, 0.05), 0.6, {"fly": 1.8, "glass": 0.75})
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(c), [ItemProcFx._hoop_at(1.5 * sc, 0.5 * sc, 0.24, 0.05), ItemProcFx._hoop_at(1.2 * sc, 1.2 * sc, 0.18, 0.1)], 0.55, {"swell": Vector2(0.1, 1.0), "spin": -4.0})
	PuffFx.burst(root, Color("1E1238"), a, PuffFx.ring(9, 0.3 * sc, 0.8 * sc, 2.6, 0.7, 0.04), 0.7, 0.45)
	PaneFx.pool(root, c, 1.6 * sc, 0.6, 0.5)


## A tall prism turns over the caster while clean light rolls out.
func _prism(root: Node3D, c: Color, sc: float) -> void:
	var hub := AbilityFx.Spin.new()
	hub.rate = 5.0
	hub.position = Vector3(0, 0, -0.85) * sc
	root.add_child(hub)
	RiseFx.up(hub, RiseFx.crystal(), c.darkened(0.2), Color("F4FFFF"), [[Transform3D(Basis.from_scale(Vector3(0.62, 1.75, 0.62) * sc), Vector3.ZERO), 0.0]], 1.05, 1.1)
	RayFx.light(root, [c.darkened(0.2), "E8FFFF", "FFFFFF"], [[Vector3(0, 0.2, -0.85) * sc, Vector3(0, 2.0 * sc, 0), 0.9 * sc, 0.0]], 0.5, {"taper": 0.3})
	var data := _active("clarity_relay")
	var r: float = data.radius if data != null and data.radius > 0.0 else 7.0
	var tints := [c, Color("FFE9A8"), Color("BFFBF6")]
	for i in 3:
		StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(tints[i]), [ItemProcFx._hoop_at(r * (0.97 - 0.1 * i), 0.25 + 0.3 * i, 0.32, 0.07 * i)], 0.65, {"swell": Vector2(0.06, 1.0), "wisp": 0.25})
	PuffFx.burst(root, c.darkened(0.2), Color("FFFFFF"), PuffFx.ring(12, 0.8, 1.1, 5.0, 0.4), 0.7, 0.25)


# ------------------------------------------------------------- shots and zones

func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var c: Color = rec.color
	if rec.shape == "item_grapnel":
		# Three hooks round a steel shank, points back.
		for i in 3:
			var arm := Node3D.new()
			arm.rotation.z = TAU * i / 3.0
			node.add_child(arm)
			GearFx.prop(arm, GearFx.hook(), STEEL, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * maxf(w, 0.5) * 1.15), Vector3(0, 0.12, 0.15)), 0.15, rec.accent)
		AbilityFx._mesh(node, AbilityFx._cyl(0.08, 0.6), DarkRelay.hull_mat(STEEL), Vector3(0, 0, 0.05), Vector3(90, 0, 0))
		return
	# A lance of ions: a white core, coils of light round it and a crackle.
	RayFx.light(node, StrandFx.tint(c), [[Vector3(0, 0, 0.9), Vector3(0, 0, -2.6), w * 0.95, -0.3]], 60.0, {"taper": 0.5, "foot": 0.02})
	var coils := []
	for i in 3:
		coils.append([Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * w * (0.72 - 0.12 * i)), Vector3(0, 0, 0.3 - 0.55 * i)), -0.3, 0.13])
	StrandFx.up(node, StrandFx.hoop(), StrandFx.tint(rec.accent.lerp(c, 0.4)), coils, 60.0, {"beads": 3.0, "bead_speed": 3.0, "taper": 0.0})
	ArcFx.strike(node, [c.darkened(0.45), c, "FFFFFF"], [[Vector3(0, 0, 0.8), Vector3(0, 0, -1.6), w * 0.9, -0.3], [Vector3(0, 0, 0.4), Vector3(0, 0, -2.4), w * 0.7, -0.3]], 60.0, 0.2)
	WakeFx.after(node, 1.1, func(root: Node3D, way: Vector3, n: int) -> void:
		RayFx.hoop(root, Vector3(0, 1.0, 0), way, c, 0.42 + 0.1 * (n % 2), 0.45, 0.12)
		ArcFx.strike(root, [c.darkened(0.45), c, "FFFFFF"], [[Vector3(0, 1.0, 0) - way * 0.6, Vector3(0, 1.0, 0) + way * 0.6, 0.4, 0.0]], 0.3, 0.4), 0.6)


## The grapnel's steel cable, back to whoever fired it.
func tether(shot, rec: Dictionary) -> bool:
	if rec.shape != "item_grapnel" or not AbilityFx._ok(shot.caster):
		return false
	var line := StrandFx.cord(shot.caster, shot, CABLE_TIME, [], ["2A3038", "8A98A8", "EEF3F8"], 0.42)
	if line != null:
		# The shot flies at chest height already.
		line.to_up = 0.0
		line.pay_out = 0.01
	return true


## Interceptor Harness coming down on its ally: the shock that slows, as far
## as it reaches, so its rim is the dotted slow one. Clarity Relay's zone only
## marks how far it helps (see _prism), so its rim is never the damage orange.
func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	if _id(rec) == "clarity_relay":
		mat.set_shader_parameter("edge_color", rec.accent)
	if _id(rec) != "interceptor_harness":
		return
	mat.set_shader_parameter("edge_color", AbilityFx.SLOW_EDGE)
	mat.set_shader_parameter("rim_style", 2)
	var r: float = area.radius
	RiseFx.up(root, RiseFx.slab(), Color("59616F"), rec.color, RiseFx.ring(9, r * 0.42, Vector3(0.75, 0.6, 0.6), 0.65, 0.0, 0.45), 0.75, 0.3, 0.8)
	PuffFx.burst(root, Color("5E7680"), Color("E8FBFF"), PuffFx.ring(16, r * 0.35, 1.05, r * 1.8, 0.4), 0.8, 0.45)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), [ItemProcFx._hoop_at(r * 0.97, 0.25, 0.3, 0.0)], 0.45, {"swell": Vector2(0.2, 1.0)})


func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var wait: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4)
	if _id(rec) == "mender_pylon":
		_pylon(zone, rec.color, rec.accent, r, wait, last)
	elif _id(rec) == "quarantine_field":
		_quarantine(zone, rec.color, rec.accent, r, wait, last)


## A mending mast with four arms, light winding up it and out to the edge.
func _pylon(zone: Node3D, c: Color, a: Color, r: float, wait: float, last: float) -> void:
	var mast := Node3D.new()
	zone.add_child(mast)
	mast.position.y = -2.3
	mast.scale = Vector3.ONE * 1.25
	AbilityFx._mesh(mast, AbilityFx._cyl(0.1, 1.5), DarkRelay.hull_mat(Color("DCE8E6")), Vector3(0, 0.75, 0), Vector3.ZERO)
	AbilityFx._mesh(mast, AbilityFx._cyl(0.26, 0.2), DarkRelay.hull_mat(STEEL), Vector3(0, 0.1, 0), Vector3.ZERO)
	var arms := AbilityFx.Spin.new()
	arms.rate = 1.6
	arms.position.y = 1.2
	mast.add_child(arms)
	for i in 4:
		var turn := Basis(Vector3.UP, TAU * i / 4.0)
		GearFx.prop(arms, RiseFx.plate(), Color("DCE8E6"), Transform3D(turn * Basis(Vector3.RIGHT, 0.55) * Basis.from_scale(Vector3(0.42, 0.62, 0.42)), turn * Vector3(0, 0, 0.24)), 0.1, c)
	GearFx.prop(arms, RiseFx.crystal(), c, Transform3D(Basis.from_scale(Vector3(0.3, 0.75, 0.3)), Vector3(0, 0.1, 0)), 2.2, c)
	var tw := mast.create_tween()
	tw.tween_property(mast, "position:y", 0.0, maxf(wait, 0.16)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(maxf(last - 0.3, 0.01))
	tw.tween_property(mast, "position:y", -2.4, 0.25)
	PuffFx.burst(zone, Color("5E7A72"), Color("E8FFF6"), PuffFx.ring(9, 0.3, 0.75, 2.2, 0.4), 0.6, 0.4)
	StrandFx.up(zone, StrandFx.helix(1.4, 0.4), StrandFx.tint(c), [[Transform3D(Basis.from_scale(Vector3(0.72, 2.1, 0.72)), Vector3.ZERO), wait, 0.24], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.72, 2.1, 0.72)), Vector3.ZERO), wait + 0.05, 0.24]],
		last, {"draw_time": 0.3, "spin": 2.2, "wisp": 0.35})
	# A soft wave goes out to the rim each second, when it heals.
	var waves := []
	for i in maxi(roundi(last), 1):
		waves.append(ItemProcFx._hoop_at(r * 0.92, 0.3, 0.26, wait + i))
	StrandFx.up(zone, StrandFx.hoop(), StrandFx.tint(c), waves, 0.95, {"swell": Vector2(0.08, 1.0), "wisp": 0.3})
	var motes_up := AbilityFx.particles(zone, {"tex": "plus", "col": c.lightened(0.3) * 1.2, "size": 0.2, "amount": 16, "life": 1.3, "ring": [r * 0.2, r * 0.85],
		"dir": Vector3.UP, "spread": 5.0, "speed": 0.9, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.15, 0), "add": true})
	_stop_with(motes_up, wait + last - 0.6)


## Sealed off: emitters round the rim with hard light between them, and the
## sterile gas they pump lying low inside.
func _quarantine(zone: Node3D, c: Color, a: Color, r: float, wait: float, last: float) -> void:
	var posts := 12
	RiseFx.up(zone, RiseFx.crystal(), DARK, c, RiseFx.ring(posts, r * 0.86, Vector3(0.34, 0.95, 0.34), 0.0, 0.0, 0.0), wait + last, 0.9, 0.62)
	var walls := PaneFx.ring(posts, r * 0.85, Vector2(r * 0.42, 0.72), 0.0, wait, 0.012, PI / posts)
	PaneFx.up(zone, PaneFx.panel(), _glass(c), walls, last, {"unfold": 1.2, "glass": 0.2, "edge": 1.0, "tiles": 4.0})
	var gas := []
	for i in 14:
		var t := TAU * i / 14.0
		gas.append([Vector3(sin(t), 0, cos(t)) * r * (0.3 + 0.42 * RiseFx.odd(i * 5)) + Vector3(0, 0.1, 0), Vector3(cos(t) * 0.6, 0.35, -sin(t) * 0.6), 1.5, wait + 0.05 * RiseFx.odd(i)])
	VentFx.open(zone, c.darkened(0.35), a, gas, last, 0.24, 3, {"rise": 0.05})
	var drift := AbilityFx.particles(zone, {"tex": "hex", "col": c.lightened(0.25), "size": 0.16, "amount": 22, "life": 1.4, "ring": [r * 0.1, r * 0.8],
		"dir": Vector3.UP, "spread": 20.0, "speed": 0.7, "gravity": Vector3.ZERO, "pos": Vector3(0, 0.2, 0), "add": true})
	_stop_with(drift, wait + last - 0.6)


## Lets a stream of particles run out before its zone goes.
func _stop_with(p: CPUParticles3D, secs: float) -> void:
	var tw := p.create_tween()
	tw.tween_interval(maxf(secs, 0.05))
	tw.tween_property(p, "emitting", false, 0.0)


## A charge cell, one unit tall: a can with a ribbed cap.
func _cell() -> ArrayMesh:
	return RiseFx._made("item_cell", func(st: SurfaceTool) -> void:
		var rows := [[0.0, 0.42], [0.06, 0.5], [0.66, 0.5], [0.7, 0.36], [0.76, 0.36], [0.8, 0.46], [0.94, 0.46], [1.0, 0.3]]
		var at := func(y: int, i: int) -> Vector3:
			var t := TAU * i / 10.0
			return Vector3(cos(t) * rows[y][1], rows[y][0], sin(t) * rows[y][1])
		for y in rows.size() - 1:
			for i in 10:
				RiseFx._face(st, [at.call(y, i), at.call(y + 1, i), at.call(y + 1, i + 1), at.call(y, i + 1)])
		var top := []
		for i in 10:
			top.append(at.call(rows.size() - 1, 9 - i))
		RiseFx._face(st, top))
