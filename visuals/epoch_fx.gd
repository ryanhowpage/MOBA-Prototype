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


## Her solid clockwork (visuals/fx_kits/epoch.gd), or what the skin `by` wears
## has instead. `by` is her, or anything with her team. Colors come out in that
## skin's until _done().
static func _kit(by) -> FxKit:
	return FxKit.script_for(FxCatalog.recipe("epoch:W", "", by))


static func _done() -> void:
	SkinKit.painting = null


## The kit of the skin recipe `rec` is drawn in, when that skin draws all of her
## itself (End Of Days: it has a strike()), or null. Every other skin uses the
## drawing here, with its own pieces or tones.
static func own(rec: Dictionary) -> FxKit:
	var kit := SkinKit.effects(rec.get("skin", ""))
	return kit if kit != null and kit.has_method("strike") else null


## True for a unit built from data/epoch.tres.
static func is_epoch(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "epoch"


# ------------------------------------------------------------ basic attack

## Epoch's basic attack: a small solid clock hand on a brass hub, built along
## -Z under `shot` (Projectile turns it to face its flight). Returns the node to pose.
static func attack_bolt(shot: Node3D) -> Node3D:
	var v := Node3D.new()
	v.name = "EpochBolt"
	shot.add_child(v)
	if own(FxCatalog.recipe("passive:epoch", "", shot.get("source"))) != null:
		return v  # its bolt() draws the whole shot
	_kit(shot.get("source")).get_script().solid_hand(v, 0.75, 0.9, 0.35)
	v.add_child(AbilityFx.sprite(Color(SkinKit.toned(CYAN), 0.4), 0.3, "dot", Vector3(0, 0, 0.1)))
	_done()
	return v


## Where Epoch's basic attack lands: a tiny tick-mark flash (four short
## ticks snapping out like the marks on a dial).
static func attack_hit(target, by = null) -> void:
	if own(FxCatalog.recipe("passive:epoch", "", by)) != null:
		return
	if not AbilityFx.enabled() or target == null or not is_instance_valid(target):
		return
	var root := AbilityFx.spawn_root(target.global_position + Vector3(0, 1.0, 0), 0.5)
	if root == null:
		return
	_kit(by)
	AbilityFx.flash(root, Vector3.ZERO, SkinKit.toned(CYAN), 0.7, 0.15)
	AbilityFx.particles(root, {"pos": Vector3.ZERO, "col": SkinKit.toned(IVORY), "amount": 4, "life": 0.2, "speed": 2.2,
		"size": 0.16, "tex": "hand", "once": true, "spread": 180.0, "damping": 6.0, "add": true})
	_done()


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
	var rec := FxCatalog.recipe("passive:epoch/clock", "", src)
	var light := CYAN if own(rec) == null else Color(rec.color)
	if light != CYAN:
		c.tint(light)
	if fresh and AbilityFx.enabled():
		var root := AbilityFx.attach_root(t, 0.6)
		if root != null:
			_kit(src)
			var at := Vector3(0, EpochClock.HEIGHT, 0)
			AbilityFx.flash(root, at, SkinKit.toned(light), 1.3, 0.2)
			AbilityFx.particles(root, {"pos": at, "col": SkinKit.toned(IVORY), "amount": 12, "life": 0.3, "speed": 1.6,
				"size": 0.14, "tex": "hand", "once": true, "spread": 180.0, "damping": 5.0, "add": true})
			_done()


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
	var rec := FxCatalog.recipe("passive:epoch/strike", "", src)
	var mine := own(rec)
	if mine != null:
		mine.call("strike", root, rec, n, mult, sc)
		return
	var kit := _kit(src)
	if not kit.hour_strikes(root, sc, n):
		bell(root, Vector3(0, EpochClock.HEIGHT, 0), sc, kit)
	AbilityFx.flash(root, Vector3(0, 1.3, 0), SkinKit.toned(BELL_WHITE), 1.6 * sc, 0.25)
	# Sound rolling off the bell down over the target, one ring per chime.
	var heights := []
	for i in clampi(n, 1, 4) + 1:
		heights.append(2.1 - 0.5 * i)
	kit.hoops(root, 1.35 * sc, heights, 0.07, 0.5, Vector2(0.2, 1.0), 0.24)
	kit.cogs(root, 4 + n, 0.75 * sc, 0.5 * sc, 0.6, 0.4)
	kit.parts(root, 3 + 2 * n, Vector3(0, 1.4, -0.2), 0.26 * sc, 2.8, 3.4)
	# Shards of dial: ivory clock hands and cyan glass flung out.
	var s := AbilityFx.motif_spec(rec, "burst", sc)
	s["pos"] = Vector3(0, 1.1, 0)
	s["amount"] = 8 + 4 * n
	AbilityFx.particles(root, s)
	AbilityFx.particles(root, {"pos": Vector3(0, 1.1, 0), "col": SkinKit.toned(CYAN), "amount": 6 + 3 * n, "life": 0.6,
		"speed": 3.4 * sc, "size": 0.14, "tex": "shard", "once": true, "spread": 180.0,
		"gravity": Vector3(0, -7, 0), "spin": true, "add": true})
	if mult > 1.01:
		midnight_column(root, n, mult, kit)
	_done()


## Midnight's strike at one target: a tall cyan-white column and a ring of
## bell light on the ground.
static func midnight_column(root: Node3D, n: int, mult: float, kit: FxKit) -> void:
	var w := 0.55 + 0.08 * n + 0.2 * (mult - 2.0)
	RayFx.light(root, ["0A6E84", "4DF3FF", "F2FFFF"], [RayFx.column(Vector3.ZERO, w * 2.6, 12.0)], 0.8, {"flow": 12.0, "floor": w * 1.5})
	kit.hours(root, 1.5 + 0.12 * n, 0.95, 0.0, 0.9)
	AbilityFx.shock_ring(root, Vector3(0, 0.02, 0), SkinKit.toned(BELL_WHITE), 1.5 + 0.15 * n, 0.6, 0.1)
	AbilityFx.shock_ring(root, Vector3(0, 0.02, 0), SkinKit.toned(BRASS), 1.1 + 0.12 * n, 0.5, 0.06)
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


## A brass bell at `pos` under `root` with light in its mouth: it drops into
## place, swings on its crown as it rings, and is gone.
static func bell(root: Node3D, pos: Vector3, sc := 1.0, kit: FxKit = null, lit := CYAN) -> Node3D:
	var hang := Node3D.new()
	hang.name = "Bell"
	hang.position = pos + Vector3(0, 0.45, 0) * sc
	root.add_child(hang)
	var brass := ((kit if kit != null else FxKit.of("epoch")).get_script() as GDScript).metal(SkinKit.toned(BRASS)) as StandardMaterial3D
	brass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shell := AbilityFx._mesh(hang, bell_mesh(), brass, Vector3(0, -0.5, 0) * sc, Vector3.ZERO)
	shell.scale = Vector3.ONE * sc
	var lip := TorusMesh.new()
	lip.inner_radius = 0.49 * sc
	lip.outer_radius = 0.61 * sc
	AbilityFx._mesh(hang, lip, DarkRelay.glow_mat(SkinKit.toned(lit), 2.2), Vector3(0, -0.98, 0) * sc, Vector3.ZERO)
	var clapper := SphereMesh.new()
	clapper.radius = 0.13 * sc
	clapper.height = 0.26 * sc
	AbilityFx._mesh(hang, clapper, DarkRelay.glow_mat(SkinKit.toned(IVORY), 1.6), Vector3(0, -1.1, 0) * sc, Vector3.ZERO)
	hang.scale = Vector3.ONE * 0.3
	hang.create_tween().tween_property(hang, "scale", Vector3.ONE, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var sw := hang.create_tween()
	for swing in [0.55, -0.42, 0.28, -0.12]:
		sw.tween_property(hang, "rotation:z", swing, 0.13).set_trans(Tween.TRANS_SINE)
	sw.tween_property(hang, "scale", Vector3.ONE * 0.01, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	sw.tween_callback(hang.queue_free)
	return hang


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


# --------------------------------------------------------------------- Q

## Second Hand's projectile head: a long ivory clock hand on a brass hub,
## spinning flat in the air as it flies (a pinwheel seen from the camera). Built under the shot's FxHead (local +Z forward).
static func second_hand_head(head: Node3D, rec: Dictionary, w: float) -> void:
	var mine := own(rec)
	if mine != null:
		mine.head(head, rec, w)
		return
	var spin := Node3D.new()
	spin.name = "SecondHand"
	head.add_child(spin)
	var len := maxf(w * 2.6, 1.6)
	FxKit.script_for(rec).get_script().solid_hand(spin, len * 0.8, 1.5)
	RayFx.light(head, ["0A6E84", rec.color, "F2FFFF"], [[Vector3(0, 0, 0.2), Vector3(0, 0, -3.4), w * 1.3, 0.0]], 60.0,
		{"flow": 8.0, "foot": 0.1, "tip": 0.7, "taper": 0.6})
	var tw := spin.create_tween().set_loops()
	tw.tween_property(spin, "rotation:y", -TAU, 0.32).from(0.0)
	# Ticks shed from the tip as it turns.
	AbilityFx.particles(spin, {"pos": Vector3(0, 0, -len * 0.55), "col": rec.accent, "amount": 16,
		"life": 0.3, "speed": 0.1, "size": 0.14, "tex": "hand", "world": true, "add": true, "spin": true})
	_done()


# --------------------------------------------------------------------- W

## Wind Up's dial: a clock face of light on the ground inside the
## telegraph, its hand sweeping once around over the delay; when it lands
## the dial pulses (see wind_up_land()).
static func wind_up_dial(tel: Node3D, area) -> void:
	if own(FxCatalog.recipe("epoch:W", "area", area)) != null:
		return
	var r: float = area.radius
	_kit(area)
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
	_done()


## Wind Up landing: the dial pulses outward and every clock inside visibly
## winds a notch (the clock events that follow draw the new chime).
static func wind_up_land(area) -> void:
	if own(FxCatalog.recipe("epoch:W", "area", area)) != null:
		return
	var root := AbilityFx.spawn_root(area.global_position, 1.0)
	if root == null:
		return
	var r: float = area.radius
	_kit(area)
	var dial := _clock_quad(root, r * 2.0, false)
	dial.position = Vector3(0, 0.1, 0)
	var m := dial.material_override as ShaderMaterial
	m.set_shader_parameter("hand_angle", 0.0)
	m.set_shader_parameter("hand2", 1.0)
	m.set_shader_parameter("chimes", 4.0)
	m.set_shader_parameter("face_alpha", 0.3)
	var tw := dial.create_tween().set_parallel()
	tw.tween_property(dial, "scale", Vector3.ONE, 0.4).from(Vector3.ONE * 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("flash", v), 0.8, 0.0, 0.4)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.6).set_ease(Tween.EASE_IN)
	AbilityFx.shock_ring(root, Vector3(0, 0.03, 0), SkinKit.toned(BRASS), r, 0.4, 0.06)
	_done()


# --------------------------------------------------------------------- E and R

## Epoch's casts with a look of their own: Leap Second and Midnight. True if
## handled (AbilityFx.cast then skips its generic flash).
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	var mine := own(rec)
	if mine != null and ev.get("st", "") in ["epoch:E", "epoch:R"]:
		var here := AbilityFx.spawn_root(AbilityFx.cast_origin(ev, u), 1.6)
		if here != null:
			mine.cast(here, rec, AbilityFx._scale(u))
			mine.acted(ev, u, here, rec)
		return true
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


## Leap Second: where she was, a moment frozen in glass (and a faint ":60")
## that breaks at once; where she lands, a
## crisp tock (a tick line dropping in and a snap of dial ticks on the
## ground). No trail or afterimage between the two.
static func leap_second(u, ev: Dictionary, aim: Vector3, rec: Dictionary) -> void:
	# The cast event comes before the blink moves her (as AbilityFx's
	# generic blink assumes): she is still at the start.
	var from := AbilityFx.cast_origin(ev, u)
	var rng: float = float(ev.get("rng", 5.0))
	var to := Vector3(aim.x - from.x, 0.0, aim.z - from.z)
	var dest := AbilityFx.cast_landing(ev, Vector3(from.x, 0.0, from.z) + to.limit_length(rng))
	var sc := AbilityFx._scale(u)
	var kit := FxKit.script_for(rec)
	var a := AbilityFx.spawn_root(Vector3(from.x, 0.0, from.z), 1.1)
	if a != null:
		if not kit.moment_skipped(a, sc):
			# The moment she skipped stays behind in glass, then breaks.
			RiseFx.up(a, RiseFx.crystal(), Color("1C7F92"), Color("C9FBFF"),
				RiseFx.ring(7, 0.5 * sc, Vector3(0.42, 1.75, 0.42) * sc, 0.12), 0.34, 0.7)
			TossFx.fling(a, TossFx.shard(), Color("7FD8E4"), CYAN, 16, Vector3(0, 1.0, 0) * sc,
				{"size": 0.32, "out": 2.6, "up": 2.8, "life": 0.75, "heat": 0.7, "delay": 0.2, "ring": 0.4})
		var label := Label3D.new()
		label.text = ":60"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 64
		label.pixel_size = 0.008
		label.outline_size = 10
		label.modulate = Color(SkinKit.toned(CYAN), 0.85)
		label.outline_modulate = Color(0.04, 0.07, 0.11, 0.7)
		label.position = Vector3(0, 2.3 * sc, 0)
		a.add_child(label)
		var lw := label.create_tween()
		lw.tween_interval(0.18)
		lw.tween_property(label, "modulate:a", 0.0, 0.25)
		AbilityFx.particles(a, {"pos": Vector3(0, 1.0 * sc, 0), "col": SkinKit.toned(IVORY), "amount": 10, "life": 0.4,
			"speed": 1.2, "size": 0.14, "tex": "square", "once": true, "spread": 180.0, "damping": 12.0, "add": true})
	if not ev.has("px") or not Game.viewer_sees_landing(u.team, dest):
		return
	var b := AbilityFx.spawn_root(dest, 0.8)
	if b != null:
		RayFx.light(b, ["0A6E84", "4DF3FF", "F2FFFF"], [RayFx.column(Vector3.ZERO, 0.45, 5.0)], 0.25, {"flow": 12.0, "tip": 0.7})
		kit.cogs(b, 7, 1.0 * sc, 0.72 * sc, 0.6, 0.45)
		kit.hoops(b, 1.25 * sc, [0.1, 0.5], 0.06, 0.4)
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
	_done()


## Midnight: the halo over Epoch grows large and both its hands swing up to
## twelve over the delay; her own player sees the reach ring; every one of
## her clocks within reach swings to twelve too. Then each clock's strike
## event raises its column (strike()). A light screen shake for the caster
## when it fires.
static func midnight(u, reach: float, delay: float, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	var halo_root := AbilityFx.attach_root(u, delay + 0.6)
	if halo_root != null:
		var kit := FxKit.script_for(rec)
		var halo := Halo.new()
		halo.kit = kit
		halo.delay = delay
		halo.up = 3.0 * sc
		halo.size = 0.8 * sc
		halo_root.add_child(halo)
		kit.hours(halo_root, 1.3 * sc, 0.8 * sc, delay * 0.9, delay + 0.3)
		_done()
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
static func reach_ring(u, reach: float, delay: float, light := CYAN) -> void:
	var root := AbilityFx.attach_root(u, delay + 0.25)
	if root == null:
		return
	_kit(u)
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	ring.mesh = pm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.RING_SHADER
	m.set_shader_parameter("color", SkinKit.toned(light))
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
		tick.material_override = DarkRelay.glow_mat(SkinKit.toned(BRASS), 2.0)
		tick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tick.position = Vector3(sin(a), 0.0, -cos(a)) * (reach - 0.6) + Vector3(0, 0.08, 0)
		tick.rotation.y = -a
		root.add_child(tick)
	var hand := MeshInstance3D.new()
	hand.mesh = AbilityFx._box(Vector3(0.08, 0.02, reach * 0.8))
	hand.material_override = DarkRelay.glow_mat(SkinKit.toned(light), 1.4)
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.position = Vector3(0, 0, -reach * 0.4)
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 0.07, 0)
	root.add_child(pivot)
	pivot.add_child(hand)
	var tw := pivot.create_tween()
	tw.tween_property(pivot, "rotation:y", 0.0, delay).from(TAU * 0.25).set_trans(Tween.TRANS_SINE)
	_done()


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


## Midnight's clock over Epoch: a brass ring with its hours and two solid
## hands, tipped back to face the camera. It grows over `delay` while the
## hands swing up to twelve, then flares and folds away.
class Halo extends Node3D:
	var delay := 1.0
	var size := 1.0
	var up := 3.0
	var kit: FxKit
	var _t := 0.0
	var _long := Node3D.new()
	var _short := Node3D.new()
	var _face: ShaderMaterial

	func _ready() -> void:
		name = "MidnightHalo"
		var made: GDScript = kit.get_script()
		var brass: StandardMaterial3D = made.metal(SkinKit.toned(BRASS))
		for band in [[0.94, 1.08], [0.66, 0.70]]:
			var ring := TorusMesh.new()
			ring.inner_radius = band[0] * size
			ring.outer_radius = band[1] * size
			ring.rings = 40
			ring.ring_segments = 8
			AbilityFx._mesh(self, ring, brass, Vector3.ZERO, Vector3(90, 0, 0))
		for i in 12:
			var a := TAU * i / 12.0
			var mark := AbilityFx._box(Vector3(0.09 if i % 3 == 0 else 0.05, 0.24 if i % 3 == 0 else 0.15, 0.1) * size)
			AbilityFx._mesh(self, mark, DarkRelay.glow_mat(SkinKit.toned(IVORY), 1.5), Vector3(sin(a), cos(a), 0) * 0.84 * size, Vector3(0, 0, -rad_to_deg(a)))
		for arm in [[_long, 0.8], [_short, 0.52]]:
			var hand: MeshInstance3D = AbilityFx._mesh(arm[0], made.hand(), made.metal(SkinKit.toned(IVORY)), Vector3(0, 0, 0.06), Vector3.ZERO)
			hand.scale = Vector3(0.75, arm[1], 0.75) * size
			add_child(arm[0])
		AbilityFx._mesh(self, AbilityFx._cyl(0.09 * size, 0.16), brass, Vector3(0, 0, 0.06), Vector3(90, 0, 0))
		var glass := EpochFx._clock_quad(self, 1.9 * size, false)
		glass.rotation_degrees.x = 90
		_face = glass.material_override
		_face.set_shader_parameter("face_alpha", 0.35)
		_face.set_shader_parameter("chimes", 0.0)
		_process(0.0)

	func _process(delta: float) -> void:
		_t += delta
		# It faces the camera whichever way she turns, and stands behind her.
		global_position = (get_parent() as Node3D).global_position + Vector3(0, up, -0.9)
		global_rotation = Vector3(-0.75, 0, 0)
		var k := clampf(_t / delay, 0.0, 1.0)
		var turn := 1.0 - k * k * (3.0 - 2.0 * k)
		_long.rotation.z = turn * TAU * 1.25
		_short.rotation.z = turn * TAU * 0.35
		_face.set_shader_parameter("hand_angle", -_long.rotation.z)
		var out := clampf((_t - delay) / 0.35, 0.0, 1.0)
		_face.set_shader_parameter("flash", 0.6 * k * k)
		_face.set_shader_parameter("alpha", 1.0 - out)
		scale = Vector3.ONE * maxf(lerpf(0.45, 1.25, 1.0 - pow(1.0 - k, 3.0)) * (1.0 + 0.3 * sin(out * PI)) * (1.0 - out * out), 0.01)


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
	_tint(m)
	m.set_shader_parameter("billboard", billboard)
	m.render_priority = 8
	mi.material_override = m
	parent.add_child(mi)
	return mi


## A clock face in the colors of the skin being drawn.
static func _tint(m: ShaderMaterial) -> void:
	if SkinKit.painting == null:
		return
	m.set_shader_parameter("tick_color", SkinKit.toned(CYAN))
	m.set_shader_parameter("rim_color", SkinKit.toned(BRASS))
	m.set_shader_parameter("face_color", SkinKit.toned(Color(0.04, 0.07, 0.11)))


## The same for the clock `by` set over an enemy.
static func dress_clock(m: ShaderMaterial, by) -> void:
	_kit(by)
	_tint(m)
	_done()
