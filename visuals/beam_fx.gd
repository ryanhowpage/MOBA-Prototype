class_name BeamFx
extends RefCounted
## Looks for the roadmap shot systems: beams (BeamEffect: Quasar's Pulse and
## Quasar), lenses (LensEffect: Lensing) and late shots (DelayedStrike:
## Tachyon's Lead Shot, Echo Round and Causality Loop), plus Tachyon's Pre-fire
## tracer. Presentation only: built with
## AbilityFx's primitives in each ability's FxCatalog recipe, team bands from
## AbilityFx.mark_zone and Game.team_color.


# ------------------------------------------------------------------- beams

## Draws a BeamEffect: a thin aiming line along its path while it charges (a
## channel beam keeps it, turning with its caster) and thin team edges at its
## real width. The Voyager's kit draws the light itself.
static func dress_beam(beam) -> void:
	if not is_instance_valid(beam) or not beam.is_inside_tree():
		return
	var d := BeamDraw.new()
	d.beam = beam
	d.rec = FxCatalog.recipe(beam.fx_style, "beam", beam)
	d.hostile = AbilityFx.is_hostile(beam.team)
	d.top_level = true
	beam.add_child(d)
	d.build()


static var _unit_box := BoxMesh.new()


## Draws one BeamEffect for as long as it lives.
class BeamDraw extends Node3D:
	var beam: Node
	var rec: Dictionary
	var hostile := false
	var _aim: Array[MeshInstance3D] = []
	var _band: Array[MeshInstance3D] = []
	var _edge: Array[MeshInstance3D] = []
	var _aim_mat: StandardMaterial3D
	## Points along the beam that light the ground (FxLights).
	var _lit: Array[Node3D] = []

	func build() -> void:
		var tc := Game.team_color(beam.team)
		var kit := FxKit.for_rec(rec)
		if kit != null:
			kit.dress(beam, self, rec)
		_aim_mat = DarkRelay.glow_mat(Color(rec.accent, 0.6), 1.4)
		_aim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var band_mat := DarkRelay.glow_mat(tc, 2.4 if hostile else 1.4)
		for i in 2:
			var aim := MeshInstance3D.new()
			aim.mesh = BeamFx._unit_box
			aim.material_override = _aim_mat
			aim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(aim)
			_aim.append(aim)
			var band := MeshInstance3D.new()
			band.mesh = BeamFx._unit_box
			band.material_override = band_mat
			band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(band)
			_band.append(band)
			var other := band.duplicate() as MeshInstance3D
			add_child(other)
			_edge.append(other)
		for i in 3:
			var lit := Node3D.new()
			lit.top_level = true
			add_child(lit)
			_lit.append(lit)
			FxLights.glow(lit, rec.color, 2.0, 0.7)
		_update()

	func _process(_delta: float) -> void:
		if beam == null or not is_instance_valid(beam):
			queue_free()
			return
		_update()

	func _update() -> void:
		var pts: PackedVector3Array = beam.points
		var charging: bool = not beam._fired
		var w: float = beam.width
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
				var side := basis.x * (w + bw) * 0.5
				var thin := Basis.from_scale(Vector3(bw * 0.7, 0.015, flat.length()))
				_band[i].global_transform = Transform3D(basis * thin, (a + b) * 0.5 + side + Vector3(0, 0.05, 0))
				_edge[i].global_transform = Transform3D(basis * thin, (a + b) * 0.5 - side + Vector3(0, 0.05, 0))
			_edge[i].visible = _band[i].visible
		_aim_mat.albedo_color.a = 0.55 if charging else 0.25
		for i in _lit.size():
			_lit[i].visible = not charging and pts.size() > 1
			if _lit[i].visible:
				var at := (i + 0.5) / _lit.size() * (pts.size() - 1)
				_lit[i].global_position = pts[int(at)].lerp(pts[int(at) + 1], at - int(at))


# ------------------------------------------------------------------ lenses

## Draws a LensEffect: a team band on the ground, with the Voyager's kit
## drawing the lens and its flare over it.
static func dress_lens(lens) -> void:
	if not is_instance_valid(lens) or not lens.is_inside_tree():
		return
	var rec := FxCatalog.recipe(lens.fx_style, "lens", lens)
	var d := Node3D.new()
	lens.add_child(d)
	var tc := Game.team_color(lens.team)
	var hostile := AbilityFx.is_hostile(lens.team)
	var m := AbilityFx.ground_decal(d, Vector3.ZERO, rec, 0.9, tc, rec.ground if rec.ground != "" else "rings")
	AbilityFx.mark_zone(m, lens.team, lens.ability)
	m.set_shader_parameter("progress", 1.0)
	m.set_shader_parameter("spin", 1.5)
	if hostile and not lens.has_meta("restored"):
		AbilityFx.shock_ring(d, Vector3.ZERO, tc, 1.0, 0.5, 0.14)
	var kit := FxKit.for_rec(rec)
	if kit != null:
		kit.dress(lens, d, rec)


# ------------------------------------------------------------- late shots

## Draws a DelayedStrike while it waits: on the ground a reticle closing in
## on the spot (point), or a clock ring ticking down over the target (unit).
static func dress_delayed(strike) -> void:
	if not is_instance_valid(strike) or not strike.is_inside_tree():
		return
	var rec := FxCatalog.recipe(strike.fx_style, "delayed_shot", strike)
	var d := DelayDraw.new()
	d.strike = strike
	d.rec = rec
	strike.add_child(d)
	d._show()
	var kit := FxKit.for_rec(rec) if rec.form == "kit" else null
	if strike.mode == "point":
		var edge: Color = AbilityFx.rim_for(strike.ability)[0]
		d.mat = AbilityFx.ground_decal(d, Vector3.ZERO, rec, strike.radius, edge, rec.ground if rec.ground != "" else "reticle")
		AbilityFx.mark_zone(d.mat, strike.team, strike.ability)
		d.mat.set_shader_parameter("progress", 0.0)
		if kit != null:
			kit.warn(strike, d, rec)
	else:
		if kit != null:
			kit.warn(strike, d, rec)
		# Over the target's head: a small ring of light that winds down.
		var ring := AbilityFx.sprite(rec.color, 0.7, "ring", Vector3(0, 2.4, 0))
		d.add_child(ring)
		d.dial = ring
		var tick := AbilityFx.sprite(rec.accent, 0.25, "frame", Vector3(0, 2.4, 0))
		d.add_child(tick)
		d.tick = tick


## A DelayedStrike landing, drawn by the Voyager's kit.
static func delayed_land(strike) -> void:
	var rec := FxCatalog.recipe(strike.fx_style, "delayed_shot", strike)
	var at: Vector3 = strike.global_position
	var kit := FxKit.for_rec(rec) if rec.form == "kit" else null
	if kit == null:
		return
	# The Voyager's own strike (Payload's comes down from orbit).
	var spot := AbilityFx.spawn_root(at, 1.4)
	if spot != null:
		var flash_mat: ShaderMaterial = null
		if strike.mode == "point":
			flash_mat = AbilityFx.ground_flash(spot, rec, strike.radius, rec.accent)
			AbilityFx.mark_zone(flash_mat, strike.team, strike.ability)
		kit.land(strike, spot, rec, flash_mat)


## Keeps a DelayedStrike's countdown look in step with its time.
class DelayDraw extends Node3D:
	var strike: Node
	var rec: Dictionary
	var mat: ShaderMaterial
	var dial: MeshInstance3D
	var tick: MeshInstance3D

	func _process(_delta: float) -> void:
		if strike == null or not is_instance_valid(strike):
			return
		var f: float = clampf(strike._time / maxf(strike.delay, 0.01), 0.0, 1.0)
		if mat != null:
			mat.set_shader_parameter("progress", f)
		if dial != null:
			dial.scale = Vector3.ONE * lerpf(1.0, 0.35, f)
		if tick != null:
			var a := -TAU * f
			tick.position = Vector3(sin(a) * 0.3, 2.4 + cos(a) * 0.3, 0)
		_show()

	## Gone once it lands, and hidden while the viewer can't see who it follows.
	func _show() -> void:
		visible = not strike._landed and (strike.mode != "unit" or AbilityFx.viewer_sees(strike.target))


# ------------------------------------------------------- passive looks

## Tachyon's Pre-fire: a hard, thin tracer straight to the target with a
## muzzle flash, the shot already there. True when it drew.
static func prefire(u, t, rec: Dictionary) -> bool:
	if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(t):
		return false
	var muzzle: Variant = GunShots.muzzle(u)
	var a: Vector3 = muzzle if muzzle != null else u.global_position + Vector3(0, 1.25, 0)
	var b := GunShots.landing(a, t)
	AbilityFx.beam(a, b, rec.color, 0.18, 0.045)
	AbilityFx.beam(a, b, Color.WHITE, 0.08, 0.02)
	var root := AbilityFx.spawn_root(a, 0.6)
	if root != null:
		AbilityFx.flash(root, Vector3.ZERO, rec.accent, 0.8, 0.15)
	# Where it hit: the shooter's own kit, or a plain burst.
	if AbilityFx._struck({"pe": "prefire"}, u, t, rec):
		return true
	var hit := AbilityFx.spawn_root(b, 0.6) if AbilityFx.viewer_sees(t) else null
	if hit != null:
		AbilityFx.burst(hit, Vector3.ZERO, rec, 0.5)
		AbilityFx.shock_ring(hit, Vector3(0, -0.9, 0), rec.color, 0.9, 0.3, 0.08)
	return true


## What Strafe's guns throw off as she attacks (Twin Rhythm): `gun` is "R",
## "L" or "both". The shot itself draws the round (StrafeGuns). True when it
## drew or will.
static func gun_burst(u, gun: String) -> bool:
	if not AbilityFx._ok(u):
		return false
	# Two frames on, once the arms have kicked back: a flash drawn on the
	# frame of the shot would start where the muzzle was, not where it is.
	var tree: SceneTree = u.get_tree()
	var who: WeakRef = weakref(u)
	# Bound arguments do not distinguish signal connections. Each shooter
	# needs its own callback when several bursts arrive on the same frame.
	var flash := func() -> void: _gun_flash(who, gun)
	tree.process_frame.connect(func() -> void:
		tree.process_frame.connect(flash, CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)
	return true


## The flashes of gun_burst. A gun nobody can see any more has no muzzle.
static func _gun_flash(who: WeakRef, gun: String) -> void:
	var u: Variant = who.get_ref()
	if not AbilityFx._ok(u):
		return
	for right: bool in [true, false]:
		if gun == ("L" if right else "R"):
			continue
		var at: Variant = GunShots.muzzle(u, 0 if right else 1)
		if at != null:
			var dir: Vector3 = u.global_transform.basis.z.normalized()
			if u.model != null and u.model.gun_aim != null and u.model.gun_aim.shot_direction != Vector3.ZERO:
				dir = u.model.gun_aim.shot_direction
			var side := Vector3.UP.cross(dir).normalized() * (1.0 if right else -1.0)
			StrafeGuns.muzzle(right, at, dir, side, VoyagerSkins.worn(u))
