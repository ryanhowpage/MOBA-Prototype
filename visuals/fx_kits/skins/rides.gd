extends "res://visuals/fx_kits/launchpad.gd"
## What Launchpad's skins share (Ski Lodge, Turtle Island, Olympus): when each
## thing happens, how far it reaches and who may see it, as in
## visuals/launchpad_fx.gd. A skin draws the pictures: what leaves the deck,
## what is left along the way, what a landing throws up, the pad, the posts of
## the countdown and what stands round a rider. Presentation only.

const RIDES := preload("res://visuals/fx_kits/skins/rides.gd")
const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const M := preload("res://visuals/fx_kits/skins/myths.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")


# ------------------------------------------------- the pictures, by skin

## Flame Trench down +Z, `half` radians to each side and `far` meters long.
func trench(_root: Node3D, _half: float, _far: float, _rec: Dictionary) -> void:
	pass


## Hot Trench's floor for `secs`: what lies there the whole time.
func bed(_node: Node3D, _half: float, _far: float, _secs: float, _rec: Dictionary) -> void:
	pass


## The same floor, every half second. `burns` on the beats that hurt.
func beat(_node: Node3D, _half: float, _far: float, _burns: bool, _rec: Dictionary) -> void:
	pass


## The floor's color at the grate and at the far edge.
func bed_floor(_rec: Dictionary) -> Array:
	return [Color(0.5, 0.2, 0.03, 0.6), Color(0.16, 0.08, 0.03, 0.5)]


## What carries someone in the air, from `nozzles`. Returns what burns until it
## lands (anything with a `power`).
func stream(_node: Node3D, _nozzles: Array, _high: float, _size: float, _secs: float, _rec: Dictionary) -> Array:
	return []


## What a flight leaves on the deck every meter or so. `way` is the last step.
func track(_root: Node3D, _way: Vector3, _size: float, _n: int, _rec: Dictionary) -> void:
	pass


## Someone goes up. `big` is over 1 for Launchpad's own Go for Launch.
func lift(_root: Node3D, _sc: float, _big: float, _rec: Dictionary) -> void:
	pass


## Someone comes down on `r` meters. `big` is Go for Launch's.
func down(_root: Node3D, _r: float, _big: bool, _rec: Dictionary) -> void:
	pass


## The air that gets to the deck before they do.
func coming(_tel: Node3D, _r: float, _delay: float, _rec: Dictionary) -> void:
	pass


## Clear the Pad's ring round whoever landed: the piece that stands there. This
## and the meshes below are PropFx ones.
func fence(_rec: Dictionary) -> ArrayMesh:
	return null


func fence_light(_rec: Dictionary) -> Array:
	return StrandFx.tint(YELLOW)


## Puffs of dust, snow or spray: [low, high].
func cloud(_rec: Dictionary) -> Array:
	return STEAM


## The pad: "plate" and "stand" (four at its edge, reaching in toward -Z), and
## the "glow" in its middle.
func pad_parts(_rec: Dictionary) -> Dictionary:
	return {}


## The countdown's posts: "post", its "lamp" color, how high and how wide the
## lamp is, and what "burns" under the deck at the end.
func count_parts(_rec: Dictionary) -> Dictionary:
	return {}


# ------------------------------------------------------------------ events

func own(ev: Dictionary, u, rec: Dictionary) -> bool:
	match str(ev.get("st", "")):
		"launchpad:E":
			if not AbilityFx._ok(u):
				return false
			var root := AbilityFx.spawn_root(LaunchpadFx._ground({}, u), 1.6)
			if root != null:
				AbilityFx.cast_form(root, rec, AbilityFx._scale(u))
			fly(u, LaunchpadFx.HOP, 1.0, rec)
			return true
		"passive:launchpad":
			return _event(ev, u, rec)
	return false


func _event(ev: Dictionary, u, rec: Dictionary) -> bool:
	var t = ev.get("tgt")
	var seen: bool = AbilityFx._ok(t) and AbilityFx.viewer_sees(t)
	match str(ev.get("pe", "")):
		"pad_launch", "liftoff":
			var up: bool = ev.pe == "liftoff"
			if seen:
				var sc := AbilityFx._scale(t)
				var root := AbilityFx.spawn_root(LaunchpadFx._ground({}, t), 1.6)
				if root != null:
					lift(root, sc, 1.45 if up and t == u else 1.0, rec)
				fly(t, float(ev.get("dur", LaunchpadFx.FLIGHT if up else 0.6)), sc, rec)
		"pad_land":
			if AbilityFx._ok(t):
				var p = u.data.passive if u != null and is_instance_valid(u) and u.get("data") != null else null
				var secs: float = p.duration if p != null and p.duration > 0.0 else LaunchpadFx.GUARD_SECS
				guard(OrbitFx.wear(t, "ClearThePad", secs + 0.1), secs, AbilityFx._scale(t), LaunchpadFx.is_launchpad(t), rec)
		"ignition_land":
			_come_down(LaunchpadFx._ground(ev, u), float(ev.get("r", LaunchpadFx.LAND_R)), u, "launchpad:E")
		"touchdown":
			_come_down(LaunchpadFx._ground(ev, u), float(ev.get("r", LaunchpadFx.TOUCH_R)), u, "launchpad:R")
		"countdown":
			pass  # its zone draws it
		_:
			return false
	return true


## A landing with its real reach on the floor, in the lander's team marks.
func _come_down(at: Vector3, r: float, u, key: String) -> void:
	if not is_instance_valid(u) or not Game.viewer_sees_landing(int(u.team), at):
		return
	var root := AbilityFx.spawn_root(at, 1.9)
	if root == null:
		return
	var rec := FxCatalog.recipe(key, "", u)
	rec["ground"] = "scorch"
	AbilityFx.mark_zone(AbilityFx.ground_flash(root, rec, r, AbilityFx.DAMAGE_EDGE), int(u.team), null)
	down(root, r, key == "launchpad:R", rec)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	down(root, area.radius, area.radius >= 3.0, rec)


func _incoming(area, tel: Node3D, rec: Dictionary) -> void:
	coming(tel, area.radius, area.delay, rec)


func cone(area, root: Node3D, rec: Dictionary) -> bool:
	var half := deg_to_rad(float(area.angle) * 0.5)
	if area.get_parent() is LaunchpadZone:
		var floor_ := Stay.new()
		floor_.kit = self
		floor_.rec = rec
		floor_.zone = area.get_parent()
		area.add_child(floor_)
		floor_.build(half, area.length)
	else:
		trench(root, half, area.length, rec)
	return true


## Hot Trench in a skin: the floor in its color, the edges in the team's, and
## the skin's own picture beating on it for as long as it hurts.
class Stay extends Node3D:
	var kit
	var rec: Dictionary
	var zone: LaunchpadZone
	var _half := 0.5
	var _far := 5.0
	var _t := 0.0
	var _beat := 0
	var _floor: StandardMaterial3D

	func build(half: float, far: float) -> void:
		_half = half
		_far = far
		var cols: Array = kit.bed_floor(rec)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 14:
			for p in [[0.0, 0.0], [lerpf(-half, half, (i + 1) / 14.0), far], [lerpf(-half, half, i / 14.0), far]]:
				st.set_color(cols[0] if p[1] == 0.0 else cols[1])
				st.add_vertex(Vector3(sin(p[0]) * p[1], 0.03, cos(p[0]) * p[1]))
		_floor = StandardMaterial3D.new()
		_floor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_floor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_floor.vertex_color_use_as_albedo = true
		_floor.cull_mode = BaseMaterial3D.CULL_DISABLED
		AbilityFx._mesh(self, st.commit(), _floor, Vector3.ZERO, Vector3.ZERO)
		var hostile := AbilityFx.is_hostile(zone.team)
		var edge := DarkRelay.glow_mat(Game.team_color(zone.team), 2.4 if hostile else 1.5)
		var wide := 0.14 if hostile else 0.07
		for side in [-1.0, 1.0]:
			var a: float = side * half
			AbilityFx._mesh(self, AbilityFx._box(Vector3(wide, 0.03, far)), edge, Vector3(sin(a), 0, cos(a)) * far * 0.5 + Vector3(0, 0.07, 0), Vector3(0, rad_to_deg(a), 0))
		for i in 12:
			var a := lerpf(-half, half, (i + 0.5) / 12.0)
			AbilityFx._mesh(self, AbilityFx._box(Vector3(2.05 * half * far / 12.0, 0.03, wide)), edge, Vector3(sin(a), 0, cos(a)) * far + Vector3(0, 0.07, 0), Vector3(0, rad_to_deg(a), 0))
		kit.bed(self, half, far, maxf(zone.time_left(), 0.4), rec)

	func _process(delta: float) -> void:
		if not is_instance_valid(zone):
			return
		_t += delta
		visible = Game.viewer_sees_landing(zone.team, zone.global_position)
		var left := zone.time_left()
		var now := int(zone._time * 2.0)
		if now > _beat:
			_beat = now
			if visible and left > 0.3:
				kit.beat(self, _half, _far, now % 2 == 0, rec)
		_floor.albedo_color.a = clampf(_t / 0.35, 0.0, 1.0) * clampf(left / 0.35, 0.0, 1.0)


## Places in a cone, row by row and wider as it widens: [where, 0 to 1 of the
## way out, which way it lies].
static func spots(half: float, far: float, rows: int, first := 3, inner := 0.24) -> Array:
	var out := []
	for row in rows:
		var k := inner + (0.93 - inner) * row / maxf(rows - 1, 1)
		var count := first + row
		for i in count:
			var odd := RiseFx.odd(row * 11 + i * 3)
			var a := half * 0.88 * (2.0 * i / maxf(count - 1, 1) - 1.0) + (odd - 0.5) * 0.08
			var way := Vector3(sin(a), 0, cos(a))
			out.append([way * far * (k + (odd - 0.5) * 0.05), k, way])
	return out


# ---------------------------------------------------------------- in the air

## The flight of `u`: what carries it and what it leaves behind, for `secs`.
func fly(u, secs: float, sc: float, rec: Dictionary) -> void:
	var w := Wake.new()
	w.kit = self
	w.rec = rec
	w.u = u
	w.secs = secs
	var mine := LaunchpadFx.is_launchpad(u)
	w.size = 1.15 if mine else 0.85 * sc
	if AbilityFx.spawn_into_world(w, u.global_position):
		w.build([Vector3(-0.45, 0, 0.35), Vector3(0.45, 0, 0.35), Vector3(-0.45, 0, -0.35), Vector3(0.45, 0, -0.35)] if mine
			else [Vector3(-0.18, 0, 0), Vector3(0.18, 0, 0)], 0.6 if mine else 0.3)


## Follows a launched unit the way Launchpad's exhaust does (Exhaust), and never
## shows where the viewer can't see.
class Wake extends Node3D:
	const STEP := 0.85
	var kit
	var rec: Dictionary
	var u
	var secs := 0.6
	var size := 1.0
	var _t := 0.0
	var _last := Vector3.INF
	var _n := 0
	var _burning: Array = []

	func build(nozzles: Array, high: float) -> void:
		_burning = kit.stream(self, nozzles, high, size, secs, rec)
		_follow()

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(u) or _t > secs + 0.15:
			queue_free()
			return
		_follow()
		for f in _burning:
			f.power = maxf(clampf((secs - _t) / 0.12, 0.0, 1.0), 0.02)

	func _follow() -> void:
		var here := Vector3(u.global_position.x, 0, u.global_position.z)
		visible = AbilityFx.viewer_sees(u)
		if _last == Vector3.INF:
			_last = here
			rotation.y = u.rotation.y
		global_position = Vector3(here.x, u.global_position.y + float(u.pad_model_lift), here.z)
		var way := here - _last
		if way.length() > 0.04:
			basis = Basis.looking_at(-way.normalized(), Vector3.UP)
		if way.length() < STEP:
			return
		var from := _last
		_last = here
		_n += 1
		if way.length() > 6.0 or not visible or not Game.viewer_sees_landing(int(u.team), from):
			return
		var root := AbilityFx.spawn_root(from, 1.3)
		if root != null:
			kit.track(root, way, size, _n, rec)


# ------------------------------------------------------------ things that stand

func warn(area, tel: Node3D, rec: Dictionary) -> void:
	match str(area.get("mode")):
		"pad":
			# An online copy has no ability to read the slow from.
			var slow := AbilityData.new()
			slow.slow_pct = 0.2
			AbilityFx.mark_zone(tel.mat, area.team, area.ability if area.ability != null else slow)
			var deck := Deck.new()
			deck.zone = area
			tel.add_child(deck)
			deck.build(pad_parts(rec), cloud(rec))
		"countdown":
			var posts := Posts.new()
			posts.zone = area
			tel.add_child(posts)
			posts.build(count_parts(rec), cloud(rec))
		_:
			_incoming(area, tel, rec)


## A skin's launch pad: it drops in, its four stands come up and swing out at
## each launch, and the light in its middle flares.
class Deck extends Node3D:
	const DROP := 0.2
	var zone: LaunchpadZone
	var _plate: Node3D
	var _stands: Array[Node3D] = []
	var _hot: StandardMaterial3D
	var _t := 0.0
	var _open := 0.0
	var _seen := 0

	func build(parts: Dictionary, puffs: Array) -> void:
		var r := zone.radius * PLATE
		_plate = Node3D.new()
		add_child(_plate)
		_plate.scale = Vector3(r, 1, r)
		AbilityFx._mesh(_plate, RIDES.turned(parts.plate), LAUNCHPAD._painted(), Vector3.ZERO, Vector3.ZERO)
		_hot = DarkRelay.glow_mat(parts.glow, 1.6)
		var lamp := CylinderMesh.new()
		lamp.top_radius = parts.get("glow_r", 0.3)
		lamp.bottom_radius = lamp.top_radius
		lamp.height = 0.02
		lamp.radial_segments = 24
		lamp.rings = 1
		AbilityFx._mesh(_plate, parts.get("grate", lamp), _hot, Vector3(0, parts.get("glow_y", 0.13), 0), Vector3.ZERO)
		for i in 4:
			var a := PI / 4.0 + i * PI / 2.0
			var way := Vector3(sin(a), 0, cos(a))
			var one := Node3D.new()
			add_child(one)
			one.position = way * r * 0.98
			one.rotation.y = a
			AbilityFx._mesh(one, RIDES.turned(parts.stand), LAUNCHPAD._painted(), Vector3.ZERO, Vector3.ZERO)
			_stands.append(one)
		PuffFx.burst(self, puffs[0], puffs[1], PuffFx.ring(12, r * 0.9, 0.5, 3.0, 0.4, DROP), 0.6, 0.5)

	func _process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(zone):
			return
		if zone.used.size() > _seen:
			_seen = zone.used.size()
			_open = 1.0
		_open = move_toward(_open, 0.0, delta * 1.6)
		var fall := clampf(_t / DROP, 0.0, 1.0)
		var left := clampf(zone.time_left() / 0.35, 0.0, 1.0)
		_plate.position.y = 1.6 * (1.0 - fall * fall) - 0.16 * (1.0 - left)
		var up := smoothstep(DROP, DROP + 0.16, _t) * left
		for s in _stands:
			s.scale = Vector3(1, maxf(up, 0.01), 1)
			s.rotation.x = 0.6 * smoothstep(0.0, 0.5, _open)
			s.visible = up > 0.02
		_hot.emission_energy_multiplier = 1.4 + 0.4 * sin(_t * 4.0) + 3.0 * _open


## A skin's countdown: six posts round everyone who is coming along, lit pair
## by pair, clouds blowing harder and harder, and at last what will carry them.
class Posts extends Node3D:
	const COUNTS := 3
	var zone: LaunchpadZone
	var _lamps: Array[StandardMaterial3D] = []
	var _burns: FlameFx.Fire
	var _lit := 0
	var _col := Color.WHITE

	func build(parts: Dictionary, puffs: Array) -> void:
		var r := zone.radius * 0.97
		_col = parts.lamp
		for i in COUNTS:
			_lamps.append(DarkRelay.glow_mat(_col, 0.1))
		var bulb := SphereMesh.new()
		bulb.radius = parts.r
		bulb.height = 2.0 * float(parts.r)
		bulb.radial_segments = 10
		bulb.rings = 5
		for i in COUNTS * 2:
			var a := TAU * (i + 0.5) / (COUNTS * 2)
			var way := Vector3(sin(a), 0, cos(a))
			var post := Node3D.new()
			add_child(post)
			post.position = way * r
			post.rotation.y = a
			post.scale = Vector3(1, 1.0 - 0.3 * maxf(way.z, 0.0), 1)
			AbilityFx._mesh(post, RIDES.turned(parts.post), LAUNCHPAD._painted(), Vector3.ZERO, Vector3.ZERO)
			AbilityFx._mesh(post, bulb, _lamps[i % COUNTS], parts.at, Vector3.ZERO)
		for k in COUNTS:
			var from := zone.delay * k / COUNTS
			var vents := []
			for i in 4 + 2 * k:
				var a := TAU * (i + 0.5 * k) / (4 + 2 * k)
				var way := Vector3(sin(a), 0, cos(a))
				vents.append([way * 0.7 + Vector3(0, 0.25, 0), way * (0.9 + 0.6 * k) + Vector3(0, 0.15, 0), 0.75 + 0.3 * k, from + 0.01 * i])
			VentFx.open(self, puffs[0], puffs[1], vents, zone.delay - from, 0.38 + 0.05 * k, 4)
		_burns = FlameFx.light(self, parts.burns, FlameFx.ring(12, 1.05, 0.8, 1.5), 60.0, Vector2.ZERO, false)
		_burns.power = 0.02

	func _process(_delta: float) -> void:
		if not is_instance_valid(zone):
			return
		var k := clampf(zone._time / maxf(zone.delay, 0.05), 0.0, 1.0)
		var count := mini(int(k * COUNTS) + 1, COUNTS)
		for i in range(_lit, count):
			_lamps[i].emission_energy_multiplier = 3.4
			for side in 2:
				var a := TAU * (i + side * COUNTS + 0.5) / (COUNTS * 2)
				AbilityFx.flash(self, Vector3(sin(a), 0, cos(a)) * zone.radius * 0.97 + Vector3(0, 1.0, 0), _col, 1.0, 0.3)
		_lit = maxi(_lit, count)
		_burns.power = maxf(smoothstep(0.5, 1.0, k) * 1.2, 0.02)


## Clear the Pad: `fence()` stands round whoever landed for as long as they are
## protected.
func guard(root: Node3D, secs: float, sc: float, wide: bool, rec: Dictionary) -> void:
	var ring := Node3D.new()
	root.add_child(ring)
	var r := 1.3 * sc if wide else 1.02 * sc
	var puffs := cloud(rec)
	PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(10, 0.6 * r, 0.8, 2.2, 0.4), 0.6, 0.4)
	var count := 7 if wide else 5
	var mesh := fence(rec)
	for i in count:
		var a := TAU * i / count
		var b := AbilityFx._mesh(ring, turned(mesh), _painted(), Vector3(sin(a) * r, 0.03, cos(a) * r), Vector3.ZERO)
		b.rotation.y = a
		b.scale = Vector3(0.01, 0.01, 0.01)
		var tw := b.create_tween()
		tw.tween_interval(0.03 * i + 0.01)
		tw.tween_property(b, "scale", Vector3.ONE * sc, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(maxf(secs - 0.35 - 0.03 * i, 0.05))
		tw.tween_property(b, "scale", Vector3(sc, 0.01, sc), 0.15).set_ease(Tween.EASE_IN)
		tw.tween_callback(b.hide)
	ring.create_tween().tween_property(ring, "rotation:y", 0.7 * secs, secs)
	StrandFx.up(root, StrandFx.hoop(), fence_light(rec), [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.62 * sc, 0)), 0.05, 0.07 * sc]], secs)


# ------------------------------------------------------------------- meshes

static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


## `mesh`, made with PropFx, for Launchpad's own paint, which only shows the
## front of a face: every one is turned the way its light says it looks.
static func turned(mesh: ArrayMesh) -> ArrayMesh:
	var key := "ride_%d" % mesh.get_instance_id()
	if not _made.has(key):
		var a := mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in range(0, v.size(), 3):
			if (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).dot(n[i]) > 0.0:
				var was := v[i + 1]
				v[i + 1] = v[i + 2]
				v[i + 2] = was
				var way := n[i + 1]
				n[i + 1] = n[i + 2]
				n[i + 2] = way
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_made[key] = m
	return _made[key]


## A bank of something loose thrown up in a ring, uneven along its top: one
## unit in radius and in height, `wide` across, lower toward the camera. `low` to
## `high` is its paint from the deck up.
static func berm(key: String, low: String, high: String, wide := 0.36) -> ArrayMesh:
	return PropFx.made("berm_%s_%.2f" % [key, wide], func(st: SurfaceTool) -> void:
		var shape := [Vector2(-0.52, 0.0), Vector2(-0.36, 0.40), Vector2(-0.16, 0.82), Vector2(0.06, 0.92), Vector2(0.28, 0.50), Vector2(0.48, 0.0)]
		var n := 60
		var at := func(i: int, k: int) -> Vector3:
			var a := TAU * posmod(i, n) / n
			var wave := 0.72 + 0.15 * sin(a * 5.0 + 1.0) + 0.10 * sin(a * 11.0 + 2.6) + 0.07 * sin(a * 17.0)
			var q: Vector2 = shape[k]
			var r := 1.0 + q.x * wide * (0.7 + 0.4 * wave) + 0.02 * sin(a * 7.0)
			return Vector3(sin(a) * r, q.y * wave * (1.0 - 0.3 * maxf(cos(a), 0.0)), cos(a) * r)
		var last := shape.size() - 1
		for i in n:
			for k in last:
				for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var x: int = i + c[0]
					var y: int = k + c[1]
					var along: Vector3 = at.call(x + 1, y) - at.call(x - 1, y)
					var over: Vector3 = at.call(x, mini(y + 1, last)) - at.call(x, maxi(y - 1, 0))
					st.set_color(Color(Color(low).lerp(Color(high), smoothstep(0.1, 0.7, shape[y].y)), 0.0))
					st.set_normal(over.cross(along).normalized())
					st.add_vertex(at.call(x, y)))


static func _c(hex: String) -> Color:
	return PropFx.paint(hex)


## A face whose corners are given the other way round, as they stand seen from
## outside: up the left side and down the right.
static func faced(st: SurfaceTool, v: Array, col: Color) -> void:
	var back := v.duplicate()
	back.reverse()
	PropFx.face(st, back, col)


## A round post or drum from `a` to `b`, `r` wide at the foot and `r2` at the top.
static func rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, r2: float, col: Color, sides := 8) -> void:
	var way := (b - a).normalized()
	var x := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(way)
	for i in sides:
		var p := []
		for k in 2:
			var t := TAU * (i + k) / sides
			var out := x * cos(t) + z * sin(t)
			p.append([a + out * r, b + out * r2])
		faced(st, [p[0][0], p[0][1], p[1][1], p[1][0]], col)
		faced(st, [b, p[1][1], p[0][1]], col)
		faced(st, [a, p[0][0], p[1][0]], col)
