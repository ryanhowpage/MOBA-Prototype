class_name AirlockFx
extends RefCounted
## Airlock's own events (Kestrel, Voyager Test). What they look like is in its
## kit (visuals/fx_kits/airlock.gd); this file says when and where, and keeps
## the two things that stay: the standing Outer Door and the seals round an
## enemy who is Cut Off.
## Presentation only: AbilityFx and AirlockKit call in here and nothing touches
## the simulation.
##
## Hooks (keyed on the recipe or the champion id "airlock"):
##   AbilityFx.cast     cast() for airlock:W and airlock:R
##   AbilityFx.passive  on_passive() for the kit's events (abilities/airlock_kit.gd):
##                      vent_blast, vent_drag (target = "tgt"), door_close
##                      (px/pz, r, dur), door_open (px/pz)
##   AirlockKit         door_zone() for each door that stands, on every client,
##                      and seal() for its isolation mark

const KIT := preload("res://visuals/fx_kits/airlock.gd")
const DOOR_SHADER := preload("res://visuals/fx_kits/airlock_door.gdshader")
const LAMP := Color("A9E2F4")
## Orange enough to stay clear of the red team.
const ALARM := Color("FF9A1F")
## Numbers from the design, used when an event leaves one out.
const PUSH_R := 4.0
const FUSE := 0.25
const DRAG := 2.0
const DOOR_R := 4.0
const DOOR_SECS := 3.0

## Standing doors: key (rounded center) -> door node, so door_open finds it.
static var _doors := {}


## True for a unit built from data/airlock.tres.
static func is_airlock(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "airlock"


## His kit, or that of the skin `by` wears (a unit, a door: anything with a
## team) when it builds on his.
static func _kit(by = null) -> KIT:
	var kit := FxKit.for_rec(FxCatalog.recipe("passive:airlock", "", by))
	if kit is ToneKit:
		kit = kit.kit
	return kit as KIT if kit is KIT else FxKit.of("airlock") as KIT


static func _ground(ev: Dictionary, u) -> Vector3:
	if ev.has("px") and ev.has("pz"):
		return Vector3(float(ev.px), 0.0, float(ev.pz))
	if ev.has("x") and ev.has("z"):
		return Vector3(float(ev.x), 0.0, float(ev.z))
	if AbilityFx._ok(u):
		var p: Vector3 = u.global_position
		return Vector3(p.x, 0.0, p.z)
	return Vector3.ZERO


static func _key(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x * 2.0), roundi(at.z * 2.0))


# ------------------------------------------------------------------ casts

## Draws airlock:W and airlock:R (the door itself comes with door_close).
## Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	if not AbilityFx._ok(u):
		return false
	var st := str(ev.get("st", ""))
	if not st in ["airlock:W", "airlock:R"]:
		return false
	var root := AbilityFx.spawn_root(_ground({}, u), 1.2)
	if root == null:
		return true
	_kit(u).cast(root, rec, AbilityFx._scale(u))
	_kit(u).cycle(root, AbilityFx.aim_dir(ev, u), AbilityFx._scale(u), st == "airlock:R")
	if st == "airlock:W":
		var t = AbilityFx.lock_target(u, Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 0.0))), float(ev.get("rng", 5.0)))
		if AbilityFx._ok(t) and AbilityFx.viewer_sees(t):
			var on := AbilityFx.attach_root(t, FUSE + 0.3)
			if on != null:
				_kit(u).pressurize(on, AbilityFx._scale(t), FUSE)
	return true


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:airlock":
		return false
	var t = ev.get("tgt")
	match str(ev.get("pe", "")):
		"vent_blast":
			# Where it went off, which the event says; a unit without one is
			# only for older events and effect stages.
			vent_blast(_ground(ev, t if AbilityFx._ok(t) else u), float(ev.get("r", PUSH_R)), int(u.team), u)
		"vent_drag":
			if AbilityFx._ok(t) and AbilityFx._ok(u):
				vent_drag(u, t, _ground(ev, t))
		"door_close":
			door_close(_ground(ev, u), float(ev.get("r", DOOR_R)), float(ev.get("dur", DOOR_SECS)), int(u.team), u)
		"door_open":
			door_open(_ground(ev, u), float(ev.get("r", DOOR_R)), u)
		_:
			return false
	return true


## Overpressure going off at `at`: everyone but the target is thrown outward.
## Not drawn on deck the viewer can't see, which would point at the target.
static func vent_blast(at: Vector3, r: float, team := -1, by = null) -> void:
	if team >= 0 and not Game.viewer_sees_landing(team, at):
		return
	var root := AbilityFx.spawn_root(at, 1.4)
	if root != null:
		_kit(by).breach(root, r, FxCatalog.recipe("airlock:W", "", by))


## Vent Drag: Airlock runs its target through and the vacuum behind it pulls
## the target along. `from` is where the target stood.
static func vent_drag(u, t, from: Vector3) -> void:
	if AbilityFx.viewer_sees(u):
		_kit(u).rush(u)
	if not AbilityFx.viewer_sees(t):
		return
	var way: Vector3 = (from - u.global_position) * Vector3(1, 0, 1)
	# Online its dash may have begun already: then it faces the way it goes.
	if way.length() < 0.4 or u.get("dashing") == true and u.puppet:
		way = -u.global_basis.z * Vector3(1, 0, 1)
	var root := AbilityFx.spawn_root(from, 1.0)
	if root != null and way.length() > 0.01:
		var e = u.abilities.get("E") if u.get("abilities") is Dictionary else null
		_kit(u).vacuum(root, way.normalized(), e.pull_distance if e is AbilityData and e.pull_distance > 0.0 else DRAG, AbilityFx._scale(t))


# ------------------------------------------------------------- Outer Door

## The door that stands for `zone`, an AirlockKit: the real one, or a client's
## copy, which also covers someone who joins or rejoins while it stands.
static func door_zone(zone) -> void:
	var door := _raise(zone.global_position, zone.ability.radius, zone.left, zone.caster if is_instance_valid(zone.caster) else null)
	if door != null:
		door.zone = zone
		door.zoned = true
		if is_instance_valid(zone.caster):
			door.paint(zone.caster.team)


## Outer Door slams shut: solid segments out of the deck at the real edge.
## The stripes round it wear the team's color.
static func door_close(at: Vector3, r: float, secs: float, team := -1, by = null) -> void:
	var door := _raise(at, r, secs, by)
	if door != null and team >= 0:
		door.paint(team)
	var root := AbilityFx.spawn_root(at, 1.2)
	if root != null:
		_kit(by).door_shut(root, r)


## The door at `at`, raised unless one already stands there.
static func _raise(at: Vector3, r: float, secs: float, by = null) -> DoorWall:
	var key := _key(at)
	var old = _doors.get(key)
	if old != null and is_instance_valid(old) and not old.is_queued_for_deletion() and not old.is_open():
		return old
	var door := DoorWall.new()
	door.radius = r
	door.life = secs
	door.by = by
	if not AbilityFx.spawn_into_world(door, Vector3(at.x, 0.0, at.z)):
		return null
	_doors[key] = door
	return door


## The door slides down and the air inside rushes out over it.
static func door_open(at: Vector3, r: float, by = null) -> void:
	var key := _key(at)
	var door = _doors.get(key)
	_doors.erase(key)
	if door != null and is_instance_valid(door):
		door.open()
	var root := AbilityFx.spawn_root(at, 1.3)
	if root != null:
		_kit(by).door_opened(root, r)


## The Outer Door while it stands: a ring of solid segments, lower toward the
## camera so the duel inside stays in view. Lamps along the top go out one by
## one as its time runs down, the far side shows the seconds, and in the last
## one every lamp turns to a flashing alarm.
class DoorWall:
	extends Node3D
	const SEGMENTS := 18
	const TALL := 1.7
	const LOW := 0.5
	const THICK := 0.15
	var radius := 4.0
	var life := 3.0
	## The AirlockKit it stands for, once it is known.
	var zone = null
	var zoned := false
	## Airlock, whose skin may bring a wall of its own.
	var by = null
	## Materials of a skin's own wall that wear the team's color.
	var stripes: Array[StandardMaterial3D] = []
	var _t := 0.0
	var _opening := -1.0
	var _warned := false
	## The alarm's sound, his skin's own if it has one.
	var _alarm := "champions/airlock_r_alarm"
	var _mat: ShaderMaterial
	var _track: ShaderMaterial
	var _digits: Label3D
	static var _meshes := {}

	func _ready() -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _segment(radius)
		mm.instance_count = SEGMENTS
		for i in SEGMENTS:
			# Place 0 is the far side: the lamps go out clockwise from there.
			var a := TAU * i / SEGMENTS
			var near := smoothstep(-0.25, 0.85, -cos(a))
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI - a), Vector3.ZERO))
			mm.set_instance_custom_data(i, Color(0.09 * RiseFx.odd(i * 5), lerpf(TALL, LOW, near), (i + 0.5) / SEGMENTS, RiseFx.odd(i * 3)))
		var wall := MultiMeshInstance3D.new()
		wall.multimesh = mm
		wall.custom_aabb = AABB(Vector3(-radius - 0.5, 0, -radius - 0.5), Vector3(radius * 2.0 + 1.0, TALL + 0.3, radius * 2.0 + 1.0))
		_mat = ShaderMaterial.new()
		_mat.shader = DOOR_SHADER
		_mat.set_shader_parameter("steel", KIT.STEEL)
		_mat.set_shader_parameter("panel", KIT.PANEL)
		_mat.set_shader_parameter("lamp", LAMP)
		_mat.set_shader_parameter("alarm", ALARM)
		_mat.set_shader_parameter("full", TALL)
		wall.material_override = _mat
		add_child(wall)
		var rec := FxCatalog.recipe("airlock:R", "", by)
		_alarm = Audio._ability_part("airlock:R", "alarm", by)
		by = null
		# A skin's own wall (FxKit.dress with this node) stands in the same
		# place, with the team's stripe in a material it adds to `stripes`. It
		# asks left() and is_open(); the track, the seconds and the alarm stay.
		if rec.has("skin") and FxKit.for_rec(rec) != null and FxKit.for_rec(rec).dress(self, self, rec):
			wall.visible = false
		# The track lies just inside and outside the wall, which stands on the
		# real edge: rail 0.80 of a decal this wide.
		_track = AbilityFx.ground_decal(self, Vector3.ZERO, rec, radius / 0.75, rec.accent, "door_track")
		_track.set_shader_parameter("edge_width", 0.0)
		_track.set_shader_parameter("intensity", 0.8)
		_track.set_shader_parameter("progress", 0.0)
		_digits = Label3D.new()
		_digits.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_digits.font_size = 96
		_digits.outline_size = 22
		_digits.outline_modulate = Color("141A1F")
		_digits.pixel_size = 0.008
		_digits.position = Vector3(0, TALL + 0.55, -radius)
		add_child(_digits)
		# Seals never quite hold: thin air off the far segments.
		var vents := []
		for i in 6:
			var a := PI * (i + 0.5) / 6.0
			var way := Vector3(cos(a), 0.0, -sin(a))
			vents.append([way * (radius + 0.2) + Vector3(0, 0.2, 0), way * 0.8 + Vector3(0, 0.35, 0), 0.5, 0.2 + 0.1 * RiseFx.odd(i)])
		VentFx.open(self, KIT.AIR[0], KIT.AIR[1], vents, maxf(life - 0.3, 0.4), 0.28, 4)
		_show()

	## Whose door it is: the stripes under its head.
	func paint(team: int) -> void:
		_mat.set_shader_parameter("team", Game.team_color(team))
		_mat.set_shader_parameter("owned", 1.0)
		for m in stripes:
			m.albedo_color = Game.team_color(team)
			m.emission = Game.team_color(team)

	func open() -> void:
		if _opening < 0.0:
			_opening = 0.0

	func is_open() -> bool:
		return _opening >= 0.0

	## Seconds until it opens.
	func left() -> float:
		if zoned:
			return maxf(zone.left, 0.0) if is_instance_valid(zone) and not zone.is_queued_for_deletion() else 0.0
		return maxf(life - _t, 0.0)

	func _process(delta: float) -> void:
		_t += delta
		if _opening >= 0.0:
			_opening += delta
			if _opening > 0.35:
				queue_free()
				return
		elif left() <= 0.0 and (zoned or _t > life + 0.5):
			# Opens by itself if door_open never comes: a frame's grace for it.
			open()
		_show()

	func _show() -> void:
		var secs := left()
		var last := secs < 1.0 and life > 1.0
		var warn := 0.0
		if last and not _warned and _opening < 0.0:
			_warned = true
			# Four beeps, one to a flash.
			Audio.play_at(_alarm, global_position, -4.0)
		if last or _opening >= 0.0:
			# Four flashes, the last of them as it opens.
			warn = 0.15 + 0.85 * smoothstep(0.35, 0.75, 0.5 + 0.5 * cos(TAU * 4.0 * secs))
		_mat.set_shader_parameter("age", _t)
		_mat.set_shader_parameter("opening", _opening)
		_mat.set_shader_parameter("left", secs / maxf(life, 0.05))
		_mat.set_shader_parameter("warn", warn)
		_track.set_shader_parameter("color", ALARM if warn > 0.5 else LAMP)
		_track.set_shader_parameter("fade", minf(_t / 0.15, 1.0) * (1.0 - clampf(_opening / 0.3, 0.0, 1.0)))
		_digits.text = str(ceili(secs))
		_digits.modulate = ALARM if last else Color("EAF6FB")
		_digits.visible = _t > 0.15 and _opening < 0.0 and secs > 0.0

	## One segment, facing +Z on a ring `r` wide, from y = 0 up to TALL.
	static func _segment(r: float) -> ArrayMesh:
		if _meshes.has(r):
			return _meshes[r]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := PI / SEGMENTS - 0.012
		# Its outline from the outside foot over the head to the inside foot:
		# [out from the ring, height], and what each face is made of.
		var line := [Vector2(THICK, 0), Vector2(THICK, TALL - 0.2), Vector2(THICK * 1.35, TALL - 0.17), Vector2(THICK * 1.35, TALL - 0.07),
			Vector2(THICK * 0.8, TALL), Vector2(THICK * 0.42, TALL), Vector2(-THICK * 0.42, TALL), Vector2(-THICK * 0.8, TALL), Vector2(-THICK * 1.35, TALL - 0.07), Vector2(-THICK * 1.35, TALL - 0.17), Vector2(-THICK, TALL - 0.2), Vector2(-THICK, 0)]
		var paint := [Color.BLACK, Color.GREEN, Color.GREEN, Color.GREEN, Color.GREEN, Color.RED, Color.GREEN, Color.GREEN, Color.GREEN, Color.GREEN, Color.BLACK]
		var steps := 4
		for f in paint.size():
			var p: Vector2 = line[f]
			var q: Vector2 = line[f + 1]
			var out := Vector2(q.y - p.y, p.x - q.x).normalized()
			for s in steps:
				var quad := []
				for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
					var x := float(s + c.x) / steps
					var a := lerpf(-half, half, x)
					var e := q if c.y == 1 else p
					var way := Vector3(sin(a), 0, cos(a))
					quad.append([way * (r + e.x) + Vector3(0, e.y, 0), way * out.x + Vector3(0, out.y, 0), Vector2(x, e.y)])
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(paint[f])
					st.set_normal(quad[k][1])
					st.set_uv(quad[k][2])
					st.add_vertex(quad[k][0])
		# Its two ends, so no gap shows through it.
		for side: float in [-1.0, 1.0]:
			var way := Vector3(sin(half * side), 0, cos(half * side))
			var n := Vector3(cos(half * side), 0, -sin(half * side)) * side
			for k in range(1, line.size() - 1):
				var tri := [0, k + 1, k] if side > 0.0 else [0, k, k + 1]
				for i: int in tri:
					st.set_color(Color.GREEN)
					st.set_normal(n)
					st.set_uv(Vector2(0.5 + 0.5 * side, line[i].y))
					st.add_vertex(way * (r + line[i].x) + Vector3(0, line[i].y, 0))
		_meshes[r] = st.commit()
		return _meshes[r]


# ---------------------------------------------------------------- Cut Off

## The mark on an enemy who is Cut Off, for Airlock's side only (AirlockKit
## decides who may see it): four door seals standing round their feet.
static func seal(t) -> Node3D:
	var s := Seals.new()
	s.name = "AirlockIsolation"
	s.ring = t.radius + 0.28
	return s


class Seals extends Node3D:
	var ring := 0.85
	var _t := 0.0

	func _ready() -> void:
		var glow := DarkRelay.glow_mat(LAMP, 1.5)
		var hull := DarkRelay.hull_mat(KIT.PANEL)
		for i in 4:
			var arm := Node3D.new()
			arm.rotation.y = TAU * (i + 0.5) / 4.0
			add_child(arm)
			# A curved clamp in three plates, its lamp along the inner edge.
			for k: float in [-1.0, 0.0, 1.0]:
				var way := Vector3(sin(k * 0.3), 0, cos(k * 0.3))
				var tall := 0.20 if k == 0.0 else 0.13
				AbilityFx._mesh(arm, AbilityFx._box(Vector3(ring * 0.31, tall, 0.09)), hull, way * (ring + 0.05) + Vector3(0, tall * 0.5, 0), Vector3(0, rad_to_deg(k * 0.3), 0))
				AbilityFx._mesh(arm, AbilityFx._box(Vector3(ring * 0.27, 0.035, 0.05)), glow, way * (ring - 0.005) + Vector3(0, tall, 0), Vector3(0, rad_to_deg(k * 0.3), 0))
		visibility_changed.connect(func() -> void:
			if visible:
				_t = 0.0)

	## Opens a hand's width and shuts again.
	func clamp_down() -> void:
		_t = minf(_t, 0.08)

	func _process(delta: float) -> void:
		if not visible:
			return
		_t += delta
		# They close in from outside and stop dead.
		var shut := clampf(_t / 0.16, 0.0, 1.0)
		scale = Vector3.ONE * lerpf(1.9, 1.0, shut * shut)
		rotation.y = 0.8 * (1.0 - shut)
