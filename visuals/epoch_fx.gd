class_name EpochFx
extends RefCounted
## Epoch's own effects (The Master Clock, DEV): her clock-hand basic attack,
## the clock over each marked enemy (EpochClock), the bell-shaped strike
## burst, Second Hand's spinning hand, Wind Up's ground dial, Leap Second's
## frozen tick and Midnight's halo, range ring and strike columns. Clock-face
## cyan with ivory and brass. Presentation only: AbilityFx, FxDirector and
## Projectile call in here, and nothing touches the simulation.
##
## Hooks (all keyed on the recipe or the champion id "epoch"):
##   Projectile._ready      attack_bolt() for Epoch's basic attack, attack_hit() on landing
##   AbilityFx.passive      on_passive() for "clock" and "strike" passive events
##   AbilityFx.cast         cast() for epoch:E (Leap Second) and epoch:R (Midnight)
##   AbilityFx.dress_shot   second_hand_head() for epoch:Q
##   AbilityFx.dress_area   wind_up_dial() for epoch:W

const CYAN := Color(0.30, 0.95, 1.0)
const IVORY := Color("F4EBD0")
const BRASS := Color("D9B25A")
const BELL_WHITE := Color("E8FDFF")
const CLOCK_SHADER := preload("res://visuals/shaders/epoch_clock.gdshader")
## Midnight's reach when the ability can't be read (13 m in the spec).
const MIDNIGHT_RANGE := 13.0

static var _bell_mesh: ArrayMesh
static var _hand_mesh: ArrayMesh


## True for a unit built from data/epoch.tres.
static func is_epoch(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "epoch"


# ------------------------------------------------------------ basic attack

## Epoch's basic attack: a small ivory clock hand with a cyan hub and a thin
## light trail, built along -Z under `shot` (Projectile turns it to face its
## flight). Returns the node to pose.
static func attack_bolt(shot: Node3D) -> Node3D:
	var v := Node3D.new()
	v.name = "EpochBolt"
	shot.add_child(v)
	var blade := MeshInstance3D.new()
	blade.mesh = hand_mesh()
	blade.material_override = DarkRelay.glow_mat(IVORY, 2.4)
	blade.scale = Vector3(1.0, 0.9, 0.9)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(blade)
	var hub := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.05
	t.outer_radius = 0.09
	t.rings = 12
	t.ring_segments = 6
	hub.mesh = t
	hub.material_override = DarkRelay.glow_mat(CYAN, 3.2)
	hub.position = Vector3(0, 0, 0.12)
	hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(hub)
	v.add_child(AbilityFx.sprite(Color(CYAN, 0.5), 0.3, "dot", Vector3(0, 0, 0.1)))
	if AbilityFx.enabled():
		var f := AbilityFx.Follow.new()
		f.target = shot
		f.linger = 0.3
		if AbilityFx.spawn_into_world(f, shot.global_position):
			AbilityFx.particles(f, {"pos": Vector3.ZERO, "col": CYAN, "amount": 14, "life": 0.22,
				"speed": 0.05, "size": 0.12, "world": true, "tex": "dot", "add": true})
	return v


## Where Epoch's basic attack lands: a tiny tick-mark flash (four short
## ticks snapping out like the marks on a dial).
static func attack_hit(target) -> void:
	if not AbilityFx.enabled() or target == null or not is_instance_valid(target):
		return
	var root := AbilityFx.spawn_root(target.global_position + Vector3(0, 1.0, 0), 0.5)
	if root == null:
		return
	AbilityFx.flash(root, Vector3.ZERO, CYAN, 0.7, 0.15)
	AbilityFx.particles(root, {"pos": Vector3.ZERO, "col": IVORY, "amount": 4, "life": 0.2, "speed": 2.2,
		"size": 0.16, "tex": "hand", "once": true, "spread": 180.0, "damping": 6.0, "add": true})


# --------------------------------------------------------- passive events

## A Strike the Hour event: "clock" (set or changed) or "strike". True if
## it was Epoch's and is handled here.
static func on_passive(ev: Dictionary, root: Node3D) -> bool:
	var pe: String = ev.get("pe", "")
	if not str(ev.get("st", "")).begins_with("passive:epoch") or not pe in ["clock", "strike"]:
		return false
	if root != null:
		root.queue_free()
	var src = ev.get("unit")
	var t = ev.get("tgt")
	if t == null or not is_instance_valid(t):
		return true
	if pe == "clock":
		clock_set(src, t, float(ev.get("dur", 3.0)), int(ev.get("n", 1)), int(ev.get("uid", 0)))
	else:
		strike(src, t, int(ev.get("n", 1)), float(ev.get("mult", 1.0)), int(ev.get("uid", 0)))
	return true


## Puts or updates `src`'s clock over `t`. A new clock lands with a clack:
## a small flash and a ring of tick marks at the face.
static func clock_set(src, t, secs: float, n: int, uid := 0) -> void:
	var fresh := EpochClock.find(t, src, uid) == null
	var c := EpochClock.on(t, src, uid)
	c.set_state(secs, n)
	if fresh and AbilityFx.enabled():
		var root := AbilityFx.attach_root(t, 0.6)
		if root != null:
			var at := Vector3(0, EpochClock.HEIGHT, 0)
			AbilityFx.flash(root, at, CYAN, 1.3, 0.2)
			AbilityFx.particles(root, {"pos": at, "col": IVORY, "amount": 12, "life": 0.3, "speed": 1.6,
				"size": 0.14, "tex": "hand", "once": true, "spread": 180.0, "damping": 5.0, "add": true})


## A clock striking: the face flares and goes, and a cyan-white bell rings
## at the target with dial shards flying, bigger with more chimes. A
## Midnight strike (`mult` over 1) also raises a tall column of light with
## a ring of bell light at its foot.
static func strike(src, t, n: int, mult := 1.0, uid := 0) -> void:
	var c := EpochClock.find(t, src, uid)
	if c != null:
		c.strike()
	if not AbilityFx.enabled():
		return
	var sc: float = 0.75 + 0.18 * clampi(n, 1, 4)
	var base: Vector3 = t.global_position
	var root := AbilityFx.spawn_root(Vector3(base.x, 0.0, base.z), 1.6)
	if root == null:
		return
	var rec := FxCatalog.recipe("passive:epoch/strike")
	bell(root, Vector3(0, 1.0, 0), sc)
	AbilityFx.flash(root, Vector3(0, 1.3, 0), BELL_WHITE, 1.6 * sc, 0.25)
	# Sound rings rolling off the bell's mouth, one per chime.
	for i in clampi(n, 1, 4):
		var ring := AbilityFx.shock_ring(root, Vector3(0, 0.55 + 0.05 * i, 0), CYAN if i % 2 == 0 else IVORY,
			(1.0 + 0.3 * i) * sc, 0.45 + 0.08 * i, 0.07)
		ring.visible = false
		var ring_ref: WeakRef = weakref(ring)
		root.get_tree().create_timer(0.06 * i, false).timeout.connect(func() -> void:
			var ring_now = ring_ref.get_ref()
			if ring_now != null:
				ring_now.visible = true)
	# Shards of dial: ivory clock hands and cyan glass flung out.
	var s := AbilityFx.motif_spec(rec, "burst", sc)
	s["pos"] = Vector3(0, 1.1, 0)
	s["amount"] = 8 + 4 * n
	AbilityFx.particles(root, s)
	AbilityFx.particles(root, {"pos": Vector3(0, 1.1, 0), "col": CYAN, "amount": 6 + 3 * n, "life": 0.6,
		"speed": 3.4 * sc, "size": 0.14, "tex": "shard", "once": true, "spread": 180.0,
		"gravity": Vector3(0, -7, 0), "spin": true, "add": true})
	if mult > 1.01:
		midnight_column(root, n, mult)


## Midnight's strike at one target: a tall cyan-white column and a ring of
## bell light on the ground.
static func midnight_column(root: Node3D, n: int, mult: float) -> void:
	var w := 0.55 + 0.08 * n + 0.2 * (mult - 2.0)
	AbilityFx.pillar(root, Vector3.ZERO, BELL_WHITE, 8.0, w, 0.7)
	AbilityFx.pillar(root, Vector3.ZERO, CYAN, 9.5, w * 0.55, 0.55)
	AbilityFx.shock_ring(root, Vector3(0, 0.02, 0), BELL_WHITE, 2.4 + 0.3 * n, 0.6, 0.12)
	AbilityFx.shock_ring(root, Vector3(0, 0.02, 0), BRASS, 1.6 + 0.2 * n, 0.5, 0.06)
	# A face of light at the column's foot, both hands at twelve.
	var dial := _clock_quad(root, 2.2 + 0.25 * n, false)
	dial.position = Vector3(0, 0.08, 0)
	var m := dial.material_override as ShaderMaterial
	m.set_shader_parameter("hand2", 1.0)
	m.set_shader_parameter("chimes", float(n))
	m.set_shader_parameter("face_alpha", 0.0)
	m.set_shader_parameter("flash", 0.4)
	var tw := dial.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.9).set_ease(Tween.EASE_IN)


## A ringing bell of light at `pos` under `root`: a fresnel bell shell that
## swells, swings side to side and fades.
static func bell(root: Node3D, pos: Vector3, sc := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = bell_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.BUBBLE_SHADER
	m.set_shader_parameter("color", BELL_WHITE.lerp(CYAN, 0.35))
	mi.material_override = m
	mi.position = pos
	mi.scale = Vector3.ONE * 0.5 * sc
	root.add_child(mi)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * 1.25 * sc, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.6).set_ease(Tween.EASE_IN)
	var sw := mi.create_tween()
	sw.tween_property(mi, "rotation:z", 0.22, 0.1)
	sw.tween_property(mi, "rotation:z", -0.16, 0.16)
	sw.tween_property(mi, "rotation:z", 0.08, 0.16)
	sw.tween_property(mi, "rotation:z", 0.0, 0.16)
	return mi


## A bell shape about 1 m tall (crown at +0.5, mouth at -0.5), lathed.
static func bell_mesh() -> ArrayMesh:
	if _bell_mesh != null:
		return _bell_mesh
	var prof := [Vector2(0.0, 0.52), Vector2(0.14, 0.5), Vector2(0.24, 0.42), Vector2(0.29, 0.25),
		Vector2(0.31, 0.05), Vector2(0.36, -0.2), Vector2(0.46, -0.4), Vector2(0.56, -0.5)]
	var seg := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		for j in prof.size() - 1:
			var p0: Vector2 = prof[j]
			var p1: Vector2 = prof[j + 1]
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v01 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v10 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			st.add_vertex(v00)
			st.add_vertex(v01)
			st.add_vertex(v10)
			st.add_vertex(v01)
			st.add_vertex(v11)
			st.add_vertex(v10)
	st.generate_normals()
	_bell_mesh = st.commit()
	return _bell_mesh


## A clock hand along -Z: a long tapered blade with a diamond tip, a short
## tail behind the hub. About 1 m long at scale 1.
static func hand_mesh() -> ArrayMesh:
	if _hand_mesh != null:
		return _hand_mesh
	var pts := [Vector2(0, -0.62), Vector2(0.09, -0.48), Vector2(0.035, -0.42), Vector2(0.05, 0.0),
		Vector2(0.03, 0.22), Vector2(0.07, 0.3), Vector2(0, 0.36)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 0.03
	# Two faces (top and bottom) of a flat outline, mirrored left and right.
	for top in [h, -h]:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			for side in [1.0, -1.0]:
				st.add_vertex(Vector3(0, top, a.y))
				st.add_vertex(Vector3(a.x * side, top, a.y))
				st.add_vertex(Vector3(b.x * side, top, b.y))
				st.add_vertex(Vector3(0, top, a.y))
				st.add_vertex(Vector3(b.x * side, top, b.y))
				st.add_vertex(Vector3(0, top, b.y))
	st.generate_normals()
	_hand_mesh = st.commit()
	return _hand_mesh


# --------------------------------------------------------------------- Q

## Second Hand's projectile head: a long glowing clock hand spinning flat in
## the air as it flies (a pinwheel seen from the camera), with an ivory core
## and a brass hub. Built under the shot's FxHead (local +Z forward).
static func second_hand_head(head: Node3D, rec: Dictionary, w: float) -> void:
	var spin := Node3D.new()
	spin.name = "SecondHand"
	head.add_child(spin)
	var len := maxf(w * 2.6, 1.6)
	var blade := MeshInstance3D.new()
	blade.mesh = hand_mesh()
	blade.material_override = DarkRelay.glow_mat(rec.color, 2.6)
	blade.scale = Vector3(len * 1.1, len, len)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin.add_child(blade)
	var core := MeshInstance3D.new()
	core.mesh = hand_mesh()
	core.material_override = DarkRelay.glow_mat(rec.accent.lerp(Color.WHITE, 0.3), 3.0)
	core.scale = Vector3(len * 0.45, len * 1.2, len * 0.92)
	core.position = Vector3(0, 0.02, 0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin.add_child(core)
	var hub := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.1
	t.outer_radius = 0.17
	hub.mesh = t
	hub.material_override = DarkRelay.glow_mat(BRASS, 2.6)
	hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin.add_child(hub)
	var tw := spin.create_tween().set_loops()
	tw.tween_property(spin, "rotation:y", -TAU, 0.32).from(0.0)
	# Ticks shed from the tip as it turns.
	AbilityFx.particles(spin, {"pos": Vector3(0, 0, -len * 0.55), "col": rec.accent, "amount": 16,
		"life": 0.3, "speed": 0.1, "size": 0.14, "tex": "hand", "world": true, "add": true, "spin": true})


# --------------------------------------------------------------------- W

## Wind Up's dial: a clock face of light on the ground inside the
## telegraph, its hand sweeping once around over the delay; when it lands
## the dial pulses (see wind_up_land()).
static func wind_up_dial(tel: Node3D, area) -> void:
	var r: float = area.radius
	var dial := _clock_quad(tel, r * 2.0, false)
	dial.name = "WindUpDial"
	dial.position = Vector3(0, 0.09, 0)
	var m := dial.material_override as ShaderMaterial
	m.set_shader_parameter("face_alpha", 0.25)
	m.set_shader_parameter("chimes", 0.0)
	m.set_shader_parameter("alpha", 0.0)
	var d: float = maxf(area.delay, 0.1)
	var tw := dial.create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 0.0, 0.95, minf(0.15, d * 0.3))
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("hand_angle", v), 0.0, TAU, d)
	# The brass key turning in the air over the dial's center.
	var key := MeshInstance3D.new()
	var kt := TorusMesh.new()
	kt.inner_radius = 0.16
	kt.outer_radius = 0.26
	key.mesh = kt
	key.material_override = DarkRelay.glow_mat(BRASS, 2.2)
	key.position = Vector3(0, 1.4, 0)
	key.rotation_degrees = Vector3(90, 0, 0)
	key.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tel.add_child(key)
	var kw := key.create_tween()
	kw.tween_property(key, "rotation:y", TAU, d).set_trans(Tween.TRANS_QUAD)


## Wind Up landing: the dial pulses outward and every clock inside visibly
## winds a notch (the clock events that follow draw the new chime).
static func wind_up_land(area) -> void:
	var root := AbilityFx.spawn_root(area.global_position, 1.0)
	if root == null:
		return
	var r: float = area.radius
	var dial := _clock_quad(root, r * 2.0, false)
	dial.position = Vector3(0, 0.1, 0)
	var m := dial.material_override as ShaderMaterial
	m.set_shader_parameter("hand_angle", 0.0)
	m.set_shader_parameter("hand2", 1.0)
	m.set_shader_parameter("chimes", 4.0)
	m.set_shader_parameter("face_alpha", 0.3)
	var tw := dial.create_tween().set_parallel()
	tw.tween_property(dial, "scale", Vector3.ONE * 1.18, 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("flash", v), 0.8, 0.0, 0.4)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.6).set_ease(Tween.EASE_IN)
	AbilityFx.shock_ring(root, Vector3(0, 0.03, 0), BRASS, r * 1.3, 0.4, 0.06)


# --------------------------------------------------------------------- E and R

## Epoch's casts with a look of their own: Leap Second and Midnight. True if
## handled (AbilityFx.cast then skips its generic flash).
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	match ev.get("st", ""):
		"epoch:E":
			var origin: Vector3 = u.global_position
			var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
			leap_second(u, ev, aim, rec)
			return true
		"epoch:R":
			midnight(u, midnight_reach(ev, u), maxf(float(ev.get("dl", 1.0)), 0.1), rec)
			return true
	return false


## How far Midnight's telegraph reaches. The cast event's reach comes first:
## a remote puppet's abilities lack its talents (Witching Hour's +3 m).
static func midnight_reach(ev: Dictionary, u) -> float:
	if ev.has("ar"):
		var ev_r := maxf(float(ev["ar"]), float(ev.get("rng", 0.0)))
		if ev_r > 0.0:
			return ev_r
	var ab = u.get("abilities") if u != null else null
	if ab is Dictionary and ab.has("R") and ab["R"] != null:
		var a = ab["R"]
		var r := maxf(float(a.radius), float(a.cast_range))
		if r > 0.0:
			return r
	return MIDNIGHT_RANGE


## Leap Second: where she was, one frozen frame (a hard bracket of light
## around her outline and a faint ":60"), gone at once; where she lands, a
## crisp tock (a tick line dropping in and a snap of dial ticks on the
## ground). No trail or afterimage between the two.
static func leap_second(u, ev: Dictionary, aim: Vector3, rec: Dictionary) -> void:
	# The cast event comes before the blink moves her (as AbilityFx's
	# generic blink assumes): she is still at the start.
	var from: Vector3 = u.global_position
	var rng: float = float(ev.get("rng", 5.0))
	var to := Vector3(aim.x - from.x, 0.0, aim.z - from.z)
	var dest := Vector3(from.x, 0.0, from.z) + to.limit_length(rng)
	var sc := AbilityFx._scale(u)
	var a := AbilityFx.spawn_root(Vector3(from.x, 0.0, from.z), 0.6)
	if a != null:
		var frame := AbilityFx.sprite(Color(IVORY, 1.0), 2.4 * sc, "frame", Vector3(0, 1.1 * sc, 0))
		a.add_child(AbilityFx.sprite(Color(CYAN, 0.6), 1.6 * sc, "dot", Vector3(0, 1.1 * sc, 0)))
		a.add_child(frame)
		var label := Label3D.new()
		label.text = ":60"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 64
		label.pixel_size = 0.008
		label.outline_size = 10
		label.modulate = Color(CYAN, 0.85)
		label.outline_modulate = Color(0.04, 0.07, 0.11, 0.7)
		label.position = Vector3(0, 2.3 * sc, 0)
		a.add_child(label)
		# A frozen frame: on, hold, gone. No fade, so it reads as a skipped tick.
		var frame_ref: WeakRef = weakref(frame)
		a.get_tree().create_timer(0.12, false).timeout.connect(func() -> void:
			var frame_now = frame_ref.get_ref()
			if frame_now != null:
				frame_now.visible = false)
		var lw := label.create_tween()
		lw.tween_interval(0.18)
		lw.tween_property(label, "modulate:a", 0.0, 0.25)
		AbilityFx.particles(a, {"pos": Vector3(0, 1.0 * sc, 0), "col": IVORY, "amount": 10, "life": 0.4,
			"speed": 1.2, "size": 0.14, "tex": "square", "once": true, "spread": 180.0, "damping": 12.0, "add": true})
	var b := AbilityFx.spawn_root(dest, 0.8)
	if b != null:
		AbilityFx.beam(dest + Vector3(0, 3.0, 0), dest + Vector3(0, 0.1, 0), BELL_WHITE, 0.18, 0.04)
		var dial := _clock_quad(b, 2.4, false)
		dial.position = Vector3(0, 0.08, 0)
		var m := dial.material_override as ShaderMaterial
		m.set_shader_parameter("face_alpha", 0.0)
		m.set_shader_parameter("chimes", 0.0)
		m.set_shader_parameter("skip_tick", 2.0)
		m.set_shader_parameter("hand_angle", TAU * 2.0 / 12.0)
		var tw := dial.create_tween().set_parallel()
		tw.tween_property(dial, "scale", Vector3.ONE * 1.25, 0.35).from(Vector3.ONE * 0.7).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.45).set_ease(Tween.EASE_IN)
		AbilityFx.flash(b, Vector3(0, 1.0, 0), rec.color, 1.1, 0.18)


## Midnight: the halo over Epoch grows large and both its hands swing up to
## twelve over the delay; her own player sees the reach ring; every one of
## her clocks within reach swings to twelve too. Then each clock's strike
## event raises its column (strike()). A light screen shake for the caster
## when it fires.
static func midnight(u, reach: float, delay: float, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	var halo_root := AbilityFx.attach_root(u, delay + 0.6)
	if halo_root != null:
		var halo := _clock_quad(halo_root, 1.4 * sc, true)
		halo.position = Vector3(0, 3.2 * sc, 0)
		var m := halo.material_override as ShaderMaterial
		m.set_shader_parameter("hand2", 1.0)
		m.set_shader_parameter("hand_angle", TAU * 0.75)
		m.set_shader_parameter("hand2_angle", TAU * 0.35)
		m.set_shader_parameter("chimes", 4.0)
		var tw := halo.create_tween().set_parallel()
		tw.tween_property(halo, "scale", Vector3.ONE * 1.9, delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("hand_angle", v), TAU * 0.75, TAU, delay).set_trans(Tween.TRANS_SINE)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("hand2_angle", v), TAU * 0.35, TAU, delay).set_trans(Tween.TRANS_SINE)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("flash", v), 0.0, 0.7, delay).set_ease(Tween.EASE_IN)
		tw.chain().tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.4)
		AbilityFx.crown(halo_root, rec, sc)
	if u == Game.player:
		reach_ring(u, reach, delay)
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.create_timer(delay, false).timeout.connect(func() -> void: shake(0.12, 0.3))
	for c in EpochClock.all_of(u):
		var host = c.get_parent()
		if host != null and Game.flat_dist(host.global_position, u.global_position) <= reach + 1.0:
			c.swing_to_midnight(delay)


## The reach ring Epoch's own player sees during Midnight's delay: a brass
## and cyan ring at `reach` that follows her, its ticks closing like a
## minute hand over the delay.
static func reach_ring(u, reach: float, delay: float) -> void:
	var root := AbilityFx.attach_root(u, delay + 0.25)
	if root == null:
		return
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	ring.mesh = pm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.RING_SHADER
	m.set_shader_parameter("color", CYAN)
	m.set_shader_parameter("width", 0.012)
	m.set_shader_parameter("radius", 0.985)
	m.set_shader_parameter("alpha", 0.9)
	ring.material_override = m
	ring.scale = Vector3(reach, 1.0, reach)
	ring.position = Vector3(0, 0.08, 0)
	root.add_child(ring)
	# Twelve brass ticks just inside the ring, a minute hand of light
	# sweeping up to twelve over the delay.
	for i in 12:
		var a := TAU * i / 12.0
		var tick := MeshInstance3D.new()
		tick.mesh = AbilityFx._box(Vector3(0.12 if i % 3 == 0 else 0.07, 0.02, 0.9 if i % 3 == 0 else 0.55))
		tick.material_override = DarkRelay.glow_mat(BRASS, 2.0)
		tick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tick.position = Vector3(sin(a), 0.0, -cos(a)) * (reach - 0.6) + Vector3(0, 0.08, 0)
		tick.rotation.y = -a
		root.add_child(tick)
	var hand := MeshInstance3D.new()
	hand.mesh = AbilityFx._box(Vector3(0.08, 0.02, reach * 0.8))
	hand.material_override = DarkRelay.glow_mat(CYAN, 1.4)
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.position = Vector3(0, 0, -reach * 0.4)
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 0.07, 0)
	root.add_child(pivot)
	pivot.add_child(hand)
	var tw := pivot.create_tween()
	tw.tween_property(pivot, "rotation:y", 0.0, delay).from(TAU * 0.25).set_trans(Tween.TRANS_SINE)


## A light camera shake (Midnight's strike, for the caster only).
static func shake(strength: float, secs: float) -> void:
	var cam: Camera3D = Game.camera if is_instance_valid(Game.camera) else null
	if cam == null:
		return
	var tw := cam.create_tween()
	var steps := 6
	for i in steps:
		var f := 1.0 - float(i) / steps
		tw.tween_property(cam, "h_offset", randf_range(-1.0, 1.0) * strength * f, secs / steps)
		tw.parallel().tween_property(cam, "v_offset", randf_range(-1.0, 1.0) * strength * f, secs / steps)
	tw.tween_property(cam, "h_offset", 0.0, 0.05)
	tw.parallel().tween_property(cam, "v_offset", 0.0, 0.05)


# ------------------------------------------------------------- primitives

## A clock face quad `size` across under `parent`: billboarded, or lying
## flat on the ground.
static func _clock_quad(parent: Node3D, size: float, billboard: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	if not billboard:
		q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = CLOCK_SHADER
	m.set_shader_parameter("billboard", billboard)
	m.render_priority = 8
	mi.material_override = m
	parent.add_child(mi)
	return mi
