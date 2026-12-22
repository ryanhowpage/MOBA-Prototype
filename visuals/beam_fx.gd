class_name BeamFx
extends RefCounted
## Looks for the roadmap shot systems: beams (BeamEffect: Quasar's Pulse and
## Quasar), lenses (LensEffect: Lensing) and late shots (DelayedStrike:
## Tachyon's Lead Shot, Echo Round and Causality Loop), plus Tachyon's Pre-fire
## tracer and the stance flashes of Solstice. Presentation only: built with
## AbilityFx's primitives in each ability's FxCatalog recipe, team bands from
## AbilityFx.mark_zone and Game.team_color.


# ------------------------------------------------------------------- beams

## Draws a BeamEffect: a thin aiming line along its path while it charges,
## then a thick glowing column of light (a line beam flashes and fades; a
## channel beam stays, pulsing, and turns with its caster).
static func dress_beam(beam) -> void:
	if not is_instance_valid(beam) or not beam.is_inside_tree():
		return
	var d := BeamDraw.new()
	d.beam = beam
	d.rec = FxCatalog.recipe(beam.fx_style, "beam")
	d.hostile = AbilityFx.is_hostile(beam.team)
	d.top_level = true
	beam.add_child(d)
	d.build()


## The cylinder that draws one segment from `a` to `b` (world positions).
static func place_segment(mi: MeshInstance3D, a: Vector3, b: Vector3, radius: float) -> void:
	var len := a.distance_to(b)
	if len < 0.05:
		mi.visible = false
		return
	mi.visible = true
	mi.global_transform = Transform3D(AbilityFx._basis_along(b - a) * Basis.from_scale(Vector3(radius, len, radius)), (a + b) * 0.5)


static var _unit_box := BoxMesh.new()
static var _unit_segment: CylinderMesh


static func _segment_mesh(parent: Node3D, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if _unit_segment == null:
		_unit_segment = CylinderMesh.new()
		_unit_segment.top_radius = 1.0
		_unit_segment.bottom_radius = 1.0
		_unit_segment.height = 1.0
		_unit_segment.radial_segments = 10
		_unit_segment.cap_top = false
		_unit_segment.cap_bottom = false
	mi.mesh = _unit_segment
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _beam_mat(col: Color, scroll: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.BEAM_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("scroll", scroll)
	m.set_shader_parameter("alpha", 0.0)
	return m


## Draws one BeamEffect for as long as it lives.
class BeamDraw extends Node3D:
	var beam: Node
	var rec: Dictionary
	var hostile := false
	var _aim: Array[MeshInstance3D] = []
	var _glow: Array[MeshInstance3D] = []
	var _core: Array[MeshInstance3D] = []
	var _band: Array[MeshInstance3D] = []
	var _aim_mat: StandardMaterial3D
	var _band_mat: StandardMaterial3D
	var _glow_mat: ShaderMaterial
	var _core_mat: ShaderMaterial
	var _sparks: CPUParticles3D
	var _flashed := false
	var _t := 0.0

	func build() -> void:
		var tc := Game.team_color(beam.team)
		_aim_mat = DarkRelay.glow_mat(Color(rec.accent, 0.6), 1.4)
		_aim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_band_mat = DarkRelay.glow_mat(tc, 2.4 if hostile else 1.4)
		_glow_mat = BeamFx._beam_mat(rec.color, 6.0)
		_core_mat = BeamFx._beam_mat(rec.accent.lerp(Color.WHITE, 0.5), 9.0)
		for i in 2:
			var aim := MeshInstance3D.new()
			aim.mesh = BeamFx._unit_box
			aim.material_override = _aim_mat
			aim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(aim)
			_aim.append(aim)
			var band := MeshInstance3D.new()
			band.mesh = BeamFx._unit_box
			band.material_override = _band_mat
			band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(band)
			_band.append(band)
			_glow.append(BeamFx._segment_mesh(self, _glow_mat))
			_core.append(BeamFx._segment_mesh(self, _core_mat))
		var s := AbilityFx.motif_spec(rec, "aura", 1.0, true)
		s.erase("ring")
		s["world"] = true
		s["amount"] = 40
		s["box"] = Vector3(0.3, 0.3, 0.3)
		s["speed"] = 1.4
		s["spread"] = 180.0
		_sparks = AbilityFx.particles(self, s)
		_sparks.emitting = false
		_update(0.0)

	func _process(delta: float) -> void:
		if beam == null or not is_instance_valid(beam):
			queue_free()
			return
		_t += delta
		_update(delta)

	func _update(_delta: float) -> void:
		var pts: PackedVector3Array = beam.points
		var live: bool = beam.is_live()
		var charging: bool = not beam._fired
		var w: float = beam.width
		var lift := Vector3(0, 1.0, 0)
		for i in 2:
			var has := i < pts.size() - 1
			var a: Vector3 = pts[i] if has else Vector3.ZERO
			var b: Vector3 = pts[i + 1] if has else Vector3.ZERO
			# Aiming line and team band on the ground while it charges.
			var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
			var on_ground := has and flat.length() > 0.05
			for m in [_aim[i], _band[i]]:
				m.visible = on_ground and (charging or beam.channel)
			if on_ground:
				var basis := Basis.looking_at(flat.normalized(), Vector3.UP)
				_aim[i].global_transform = Transform3D(basis * Basis.from_scale(Vector3(w * (0.25 if charging else 0.12), 0.02, flat.length())), (a + b) * 0.5 + Vector3(0, 0.08, 0))
				var bw: float = (0.16 if hostile else 0.08)
				_band[i].global_transform = Transform3D(basis * Basis.from_scale(Vector3(w + bw, 0.015, flat.length())), (a + b) * 0.5 + Vector3(0, 0.05, 0))
			if has:
				BeamFx.place_segment(_glow[i], a + lift, b + lift, w * 0.5)
				BeamFx.place_segment(_core[i], a + lift, b + lift, w * 0.18)
			else:
				_glow[i].visible = false
				_core[i].visible = false
		var alpha := 0.0
		if beam.channel:
			if live:
				alpha = 0.75 + 0.25 * sin(_t * 22.0)
			elif beam.ended:
				alpha = clampf(1.0 - (beam._time - beam._ended_at) / BeamEffect.LINGER, 0.0, 1.0) * 0.8
		elif not charging:
			alpha = clampf(1.0 - (beam._time - beam.delay) / BeamEffect.LINGER, 0.0, 1.0)
		_glow_mat.set_shader_parameter("alpha", alpha)
		_core_mat.set_shader_parameter("alpha", alpha)
		_aim_mat.albedo_color.a = 0.55 if charging else 0.25
		if (live or (not charging and not beam.channel)) and not _flashed:
			_flashed = true
			_fire_flash(pts)
		if _sparks != null and pts.size() >= 2:
			_sparks.emitting = live
			var last := pts.size() - 1
			_sparks.global_position = pts[last] + lift
			if beam.channel:
				_sparks.global_position = pts[0].lerp(pts[last], fposmod(_t * 1.7, 1.0)) + lift

	## The moment it strikes: a flash at the source, a burst at each end and
	## a shock ring at the bend (Lensing).
	func _fire_flash(pts: PackedVector3Array) -> void:
		if pts.size() < 2:
			return
		var root := AbilityFx.spawn_root(pts[0], 1.0)
		if root == null:
			return
		AbilityFx.flash(root, Vector3(0, 1.0, 0), rec.accent, 1.8, 0.25)
		AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 1.4, 0.35)
		for i in range(1, pts.size()):
			var end := AbilityFx.spawn_root(pts[i], 0.9)
			if end == null:
				continue
			AbilityFx.burst(end, Vector3(0, 1.0, 0), rec, 0.9)
			if i < pts.size() - 1:
				AbilityFx.shock_ring(end, Vector3.ZERO, rec.accent, 1.6, 0.4)
				AbilityFx.flash(end, Vector3(0, 1.0, 0), Color.WHITE, 1.4, 0.2)


# ------------------------------------------------------------------ lenses

## Draws a LensEffect: a ring of bent light standing over the spot, slowly
## turning, with motes spiraling in and a team band on the ground under it.
static func dress_lens(lens) -> void:
	if not is_instance_valid(lens) or not lens.is_inside_tree():
		return
	var rec := FxCatalog.recipe(lens.fx_style, "lens")
	var d := LensDraw.new()
	d.lens = lens
	lens.add_child(d)
	var tc := Game.team_color(lens.team)
	var hostile := AbilityFx.is_hostile(lens.team)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.48
	tor.outer_radius = 0.56
	tor.rings = 32
	ring.mesh = tor
	ring.material_override = DarkRelay.glow_mat(rec.color, 2.6)
	ring.rotation_degrees = Vector3(90, 0, 0)
	ring.position = Vector3(0, 1.2, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(ring)
	d.ring = ring
	var inner := MeshInstance3D.new()
	var disc := SphereMesh.new()
	disc.radius = 0.46
	disc.height = 0.12
	inner.mesh = disc
	inner.material_override = _lens_glass(rec)
	inner.rotation_degrees = Vector3(90, 0, 0)
	inner.position = Vector3(0, 1.2, 0)
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(inner)
	var m := AbilityFx.ground_decal(d, Vector3.ZERO, rec, 0.9, tc, rec.ground if rec.ground != "" else "rings")
	AbilityFx.mark_zone(m, lens.team, lens.ability)
	m.set_shader_parameter("progress", 1.0)
	m.set_shader_parameter("spin", 1.5)
	var s := AbilityFx.motif_spec(rec, "aura", 1.0, true)
	s["ring"] = [0.8, 0.9]
	s["radial"] = -2.0
	s["pos"] = Vector3(0, 1.2, 0)
	s["dir"] = Vector3.ZERO
	s["amount"] = 14
	AbilityFx.particles(d, s)
	if hostile:
		AbilityFx.shock_ring(d, Vector3.ZERO, tc, 1.0, 0.5, 0.14)


static func _lens_glass(rec: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.BUBBLE_SHADER
	m.set_shader_parameter("color", rec.accent)
	m.set_shader_parameter("alpha", 0.55)
	m.set_shader_parameter("power", 1.6)
	return m


## Turns the lens ring, and flares it when a beam bends there.
class LensDraw extends Node3D:
	var lens: Node
	var ring: MeshInstance3D
	var _flared := false

	func _process(delta: float) -> void:
		if lens == null or not is_instance_valid(lens):
			return
		if ring != null:
			ring.rotate_y(delta * 1.6)
			var left: float = lens.time_left()
			ring.scale = Vector3.ONE * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.008))
			if left < 0.6:
				ring.scale *= maxf(left / 0.6, 0.05)
		if lens.used and not _flared:
			_flared = true
			var root := AbilityFx.spawn_root(lens.global_position, 0.8)
			if root != null:
				var rec := FxCatalog.recipe(lens.fx_style, "lens")
				AbilityFx.nova(root, Vector3(0, 1.2, 0), rec.accent, 1.4, 0.35)
				AbilityFx.burst(root, Vector3(0, 1.2, 0), rec, 1.0)


# ------------------------------------------------------------- late shots

## Draws a DelayedStrike while it waits: on the ground a reticle closing in
## on the spot (point), or a clock ring ticking down over the target (unit).
static func dress_delayed(strike) -> void:
	if not is_instance_valid(strike) or not strike.is_inside_tree():
		return
	var rec := FxCatalog.recipe(strike.fx_style, "delayed_shot")
	var d := DelayDraw.new()
	d.strike = strike
	d.rec = rec
	strike.add_child(d)
	if strike.mode == "point":
		var edge: Color = AbilityFx.rim_for(strike.ability)[0]
		d.mat = AbilityFx.ground_decal(d, Vector3.ZERO, rec, strike.radius, edge, rec.ground if rec.ground != "" else "reticle")
		AbilityFx.mark_zone(d.mat, strike.team, strike.ability)
		d.mat.set_shader_parameter("progress", 0.0)
		# A ring that closes on the spot as the shot gets there.
		d.closer = AbilityFx.collapse_ring(d, Vector3.ZERO, rec.accent, strike.radius * 2.2, 0.0, 0.06)
		var s := AbilityFx.motif_spec(rec, "aura", 1.0, true)
		s["ring"] = [strike.radius * 0.9, strike.radius]
		s["radial"] = -strike.radius * 2.0
		s["pos"] = Vector3(0, 0.2, 0)
		s["amount"] = 14
		AbilityFx.particles(d, s)
	else:
		# Over the target's head: a small ring of light that winds down.
		var ring := AbilityFx.sprite(rec.color, 0.7, "ring", Vector3(0, 2.4, 0))
		d.add_child(ring)
		d.dial = ring
		var tick := AbilityFx.sprite(rec.accent, 0.25, "frame", Vector3(0, 2.4, 0))
		d.add_child(tick)
		d.tick = tick


## A DelayedStrike landing: a tracer streaks in from where it was fired,
## then a flash and a burst where it hits.
static func delayed_land(strike) -> void:
	var rec := FxCatalog.recipe(strike.fx_style, "delayed_shot")
	var at: Vector3 = strike.global_position
	var top := at + Vector3(0, 1.0, 0)
	var from: Vector3 = strike.origin + Vector3(0, 1.3, 0)
	if strike.caster != null and is_instance_valid(strike.caster) and strike.mode == "unit":
		from = strike.caster.global_position + Vector3(0, 1.3, 0)
	AbilityFx.beam(from, top, rec.accent, 0.22, 0.05 if strike.mode == "unit" else 0.09)
	var root := AbilityFx.spawn_root(at, 1.0)
	if root == null:
		return
	if strike.mode == "point":
		AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, strike.radius * 1.2, 0.4, 0.09)
		var gm := AbilityFx.ground_flash(root, rec, strike.radius, rec.accent)
		AbilityFx.mark_zone(gm, strike.team, strike.ability)
		AbilityFx.flash(root, Vector3(0, 0.6, 0), Color.WHITE, strike.radius * 1.3, 0.2)
		AbilityFx.pillar(root, Vector3.ZERO, rec.accent, 3.0, strike.radius * 0.3, 0.3)
		var b := AbilityFx.motif_spec(rec, "burst", 1.2)
		b["pos"] = Vector3(0, 0.5, 0)
		AbilityFx.particles(root, b)
	else:
		AbilityFx.flash(root, Vector3(0, 1.1, 0), rec.accent, 1.0, 0.2)
		AbilityFx.burst(root, Vector3(0, 1.1, 0), rec, 0.6)


## Keeps a DelayedStrike's countdown look in step with its time.
class DelayDraw extends Node3D:
	var strike: Node
	var rec: Dictionary
	var mat: ShaderMaterial
	var closer: MeshInstance3D
	var dial: MeshInstance3D
	var tick: MeshInstance3D

	func _process(_delta: float) -> void:
		if strike == null or not is_instance_valid(strike):
			return
		var f: float = clampf(strike._time / maxf(strike.delay, 0.01), 0.0, 1.0)
		if mat != null:
			mat.set_shader_parameter("progress", f)
		if closer != null:
			var ring := closer.material_override as ShaderMaterial
			ring.set_shader_parameter("radius", lerpf(0.95, 0.08, f * f))
			ring.set_shader_parameter("alpha", lerpf(1.0, 0.2, f))
		if dial != null:
			dial.scale = Vector3.ONE * lerpf(1.0, 0.35, f)
		if tick != null:
			var a := -TAU * f
			tick.position = Vector3(sin(a) * 0.3, 2.4 + cos(a) * 0.3, 0)
		if strike._landed:
			visible = false


# ------------------------------------------------------- passive looks

## Tachyon's Pre-fire: a hard, thin tracer straight to the target with a
## muzzle flash, the shot already there. True when it drew.
static func prefire(u, t, rec: Dictionary) -> bool:
	if not AbilityFx._ok(u) or not AbilityFx._ok(t):
		return false
	var muzzle: Variant = GunShots.muzzle(u)
	var a: Vector3 = muzzle if muzzle != null else u.global_position + Vector3(0, 1.25, 0)
	var b := GunShots.landing(a, t)
	AbilityFx.beam(a, b, rec.color, 0.18, 0.045)
	AbilityFx.beam(a, b, Color.WHITE, 0.08, 0.02)
	var root := AbilityFx.spawn_root(a, 0.6)
	if root != null:
		AbilityFx.flash(root, Vector3.ZERO, rec.accent, 0.8, 0.15)
	var hit := AbilityFx.spawn_root(b, 0.6)
	if hit != null:
		AbilityFx.burst(hit, Vector3.ZERO, rec, 0.5)
		AbilityFx.shock_ring(hit, Vector3(0, -0.9, 0), rec.color, 0.9, 0.3, 0.08)
	return true


## A dual-wielder's basic attack (Strafe's Twin Rhythm): a three-round burst
## of thin tracers from the gun that fired, `gun` "R" (right hand, the
## "/right_shot" recipe, hot orange), "L" (left hand, "/left_shot", pale
## cyan) or "both" (one burst from each hand). The rounds fan a little so
## the burst reads as three shots. True when it drew.
static func gun_burst(u, t, gun: String) -> bool:
	if not AbilityFx._ok(u) or not AbilityFx._ok(t):
		return false
	var st := "passive:" + FxCatalog.champion_id(u)
	var hands: Array = []
	if gun == "R" or gun == "both":
		hands.append([1.0, FxCatalog.recipe(FxCatalog.passive_key(st, "right_shot"))])
	if gun == "L" or gun == "both":
		hands.append([-1.0, FxCatalog.recipe(FxCatalog.passive_key(st, "left_shot"))])
	# Two frames on, once the arms have kicked back: a tracer drawn on the
	# frame of the shot would start where the muzzle was, not where it is.
	var tree: SceneTree = u.get_tree()
	tree.process_frame.connect(func() -> void:
		tree.process_frame.connect(_tracers.bind(weakref(u), weakref(t), hands), CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)
	return true


## The rounds of gun_burst: `hands` holds [side, recipe] per gun that fired.
static func _tracers(who: WeakRef, at: WeakRef, hands: Array) -> void:
	var u: Variant = who.get_ref()
	var t: Variant = at.get_ref()
	if not AbilityFx._ok(u) or not AbilityFx._ok(t):
		return
	var side: Vector3 = u.global_transform.basis.x.normalized()
	var strafe := StrafeKit.owns(u)
	for h in hands:
		var rec: Dictionary = h[1]
		var barrel: Variant = GunShots.muzzle(u, 0 if h[0] > 0.0 else 1)
		if strafe and barrel != null:
			# Her two guns have a look each; the shot itself draws the round.
			StrafeGuns.muzzle(h[0] > 0.0, barrel, u.global_transform.basis.z.normalized(), side * float(h[0]))
			continue
		var a: Vector3 = barrel if barrel != null else u.global_position + Vector3(0, 1.15, 0) + side * (0.28 * float(h[0]))
		var b := GunShots.landing(a, t)
		for k in 3:
			var off := side * (float(k) - 1.0) * 0.12 + Vector3(0, (float(k) - 1.0) * 0.05, 0)
			AbilityFx.beam(a, b + off, rec.color, 0.1 + 0.03 * k, 0.03)
		AbilityFx.beam(a, b, Color.WHITE, 0.08, 0.012)
		var muzzle := AbilityFx.spawn_root(a, 0.4)
		if muzzle != null:
			AbilityFx.flash(muzzle, Vector3.ZERO, rec.accent, 0.45 if barrel == null else 0.22, 0.1)
			var casings := AbilityFx.motif_spec(rec, "burst", 0.5)
			casings["pos"] = Vector3.ZERO
			AbilityFx.particles(muzzle, casings)


## Quasar's Feed: a charge flickers into her core; a full core flares and
## a spent one bursts out in the cast.
static func feed(u, pe: String, rec: Dictionary, root: Node3D) -> void:
	var sc := AbilityFx._scale(u)
	match pe:
		"feed_core":
			AbilityFx.collapse_ring(root, Vector3(0, 1.2 * sc, 0), rec.color, 0.9 * sc, 0.3, 0.12)
			AbilityFx.flash(root, Vector3(0, 1.3 * sc, 0), rec.color, 0.6 * sc, 0.2)
		"core_full":
			AbilityFx.nova(root, Vector3(0, 1.3 * sc, 0), rec.accent, 1.2 * sc, 0.5)
			AbilityFx.pillar(root, Vector3.ZERO, rec.color, 3.2 * sc, 0.25 * sc, 0.5)
		"core_spent":
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, 1.8 * sc, 0.4, 0.1)
			AbilityFx.flash(root, Vector3(0, 1.3 * sc, 0), Color.WHITE, 1.2 * sc, 0.2)


## Solstice changing stance: a sunburst for Day, a falling ring of moonlight
## for Night, both for dual stance.
static func stance(u, pe: String, root: Node3D) -> void:
	var sc := AbilityFx._scale(u)
	var sun := Color("FFC860")
	var moon := Color("976FFF")
	if pe in ["day", "dual"]:
		AbilityFx.nova(root, Vector3(0, 1.3 * sc, 0), sun, 1.3 * sc, 0.45)
		AbilityFx.particles(root, {"tex": "star", "col": sun, "pos": Vector3(0, 1.3 * sc, 0), "amount": 14,
			"life": 0.6, "speed": 2.4, "spread": 180.0, "size": 0.2 * sc, "once": true})
	if pe in ["night", "dual"]:
		AbilityFx.collapse_ring(root, Vector3(0, 0.05, 0), moon, 1.8 * sc, 0.45, 0.1)
		AbilityFx.particles(root, {"tex": "star", "col": moon.lightened(0.3), "box": Vector3(0.6, 0.2, 0.6) * sc,
			"pos": Vector3(0, 2.4 * sc, 0), "amount": 12, "life": 0.9, "speed": 1.2, "dir": Vector3.DOWN,
			"spread": 15.0, "size": 0.16 * sc, "once": true})
