class_name AirlockFx
extends RefCounted
## Airlock's own effects (Kestrel, Voyager Test): cold venting air and
## sealed doors. Overpressure's blast shoves a frost ring out from its
## target; Vent Drag's frost trail pulls its target back toward Airlock;
## Outer Door raises a tall pale ring wall with hazard bands and a countdown
## that both teams see, and it hisses open when it ends. Slate and frost
## white, alarm red on the door's last second.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (keyed on the recipe or the champion id "airlock"):
##   AbilityFx.cast     cast() for airlock:W and airlock:R
##   AbilityFx.passive  on_passive() for the kit's events (abilities/airlock_kit.gd):
##                      vent_blast, vent_drag (target = "tgt"), door_close
##                      (px/pz, r, dur), door_open (px/pz)

const FROST := Color(0.75, 0.92, 1.0)
const SLATE := Color(0.23, 0.31, 0.39)
const ALARM := Color(1.0, 0.28, 0.22)
const WHITE := Color(0.96, 0.99, 1.0)
## Numbers from the design, used when an event leaves one out.
const PUSH_R := 4.0
const DOOR_R := 4.0
const DOOR_SECS := 3.0

## Standing doors: key (rounded center) -> door node, so door_open finds it.
static var _doors := {}


## True for a unit built from data/airlock.tres.
static func is_airlock(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "airlock"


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
	match str(ev.get("st", "")):
		"airlock:W", "airlock:R":
			# The ring on its back cycles: a frost puff and a hiss ring.
			var root := AbilityFx.attach_root(u, 0.9)
			if root != null:
				AbilityFx.flash(root, Vector3(0, 1.2, -0.25), rec.accent, 1.3, 0.2)
				AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 1.5, 0.35, 0.07)
				_frost(root, Vector3(0, 1.2, -0.3), 0.6, 12)
			return true
	return false


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:airlock":
		return false
	var rec := FxCatalog.recipe("passive:airlock")
	var t = ev.get("tgt")
	match str(ev.get("pe", "")):
		"vent_blast":
			var at := _ground({}, t) if AbilityFx._ok(t) else _ground(ev, u)
			vent_blast(at, float(ev.get("r", PUSH_R)), rec)
		"vent_drag":
			if AbilityFx._ok(t):
				vent_drag(u, t)
		"door_close":
			door_close(_ground(ev, u), float(ev.get("r", DOOR_R)), float(ev.get("dur", DOOR_SECS)))
		"door_open":
			door_open(_ground(ev, u), float(ev.get("r", DOOR_R)))
		_:
			return false
	return true


## Overpressure: a cold shock from the target outward, a frost ring racing
## out to the push radius and frost streaks flying away from the center.
static func vent_blast(at: Vector3, r: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, 1.4)
	if root == null:
		return
	AbilityFx.flash(root, Vector3(0, 0.8, 0), WHITE, 1.6, 0.2)
	AbilityFx.nova(root, Vector3(0, 0.6, 0), FROST, 1.2, 0.3)
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, r, 0.55, 0.14)
	# The push edge lingers a moment, so the shove reads after the blast.
	var edge := AbilityFx._still_ring(root, Vector3.ZERO, Color(FROST, 0.8), r, 0.06)
	var tw := edge.create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(edge, "transparency", 1.0, 0.5)
	AbilityFx.particles(root, {"tex": "flake", "col": FROST, "amount": 36, "life": 0.5, "speed": r * 2.2,
		"dir": Vector3.FORWARD, "spread": 180.0, "size": 0.3, "damping": 3.0, "once": true,
		"explosive": 1.0, "pos": Vector3(0, 0.5, 0)})
	_frost(root, Vector3(0, 0.4, 0), 1.2, 18)


## Vent Drag: frost streams off the target back toward Airlock while it's
## pulled, and a cold puff where it was.
static func vent_drag(u, t) -> void:
	var root := AbilityFx.attach_root(t, 0.9)
	if root == null:
		return
	_frost(root, Vector3(0, 0.7, 0), 0.8, 12)
	if AbilityFx._ok(u):
		AbilityFx.beam(t.global_position + Vector3(0, 0.8, 0), u.global_position + Vector3(0, 1.0, 0), FROST, 0.4, 0.06)


## Outer Door: a pale ring wall of glass panels rises at `r`, banded with
## hazard stripes, with a countdown band that drains around its top and
## turns alarm red in the last second. Both teams see it.
static func door_close(at: Vector3, r: float, secs: float) -> void:
	var key := _key(at)
	var old = _doors.get(key)
	if old != null and is_instance_valid(old):
		old.queue_free()
	var door := DoorWall.new()
	door.radius = r
	door.life = secs
	if AbilityFx.spawn_into_world(door, at):
		_doors[key] = door
	var root := AbilityFx.spawn_root(at, 1.0)
	if root != null:
		AbilityFx.collapse_ring(root, Vector3.ZERO, FROST, r + 1.0, 0.25, 0.12)
		AbilityFx.particles(root, {"tex": "smoke", "col": Color(WHITE, 0.4), "amount": 30, "life": 0.8,
			"speed": 0.6, "ring": [r * 0.95, r * 1.05], "dir": Vector3.UP, "spread": 20.0, "size": 0.5,
			"grow": 1.8, "once": true, "explosive": 0.6})


## The door slides open: the wall sinks and a hiss of frost rolls out.
static func door_open(at: Vector3, r: float) -> void:
	var key := _key(at)
	var door = _doors.get(key)
	_doors.erase(key)
	if door != null and is_instance_valid(door):
		door.open()
	var root := AbilityFx.spawn_root(at, 1.2)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, FROST, r + 0.8, 0.4, 0.06)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(WHITE, 0.35), "amount": 24, "life": 0.9,
		"speed": 1.2, "ring": [r * 0.95, r * 1.05], "dir": Vector3.UP, "spread": 50.0, "size": 0.45,
		"grow": 2.0, "once": true, "explosive": 0.8})


static func _frost(root: Node3D, pos: Vector3, sc: float, n: int) -> void:
	AbilityFx.particles(root, {"tex": "flake", "col": FROST, "amount": n, "life": 0.7, "speed": 1.8 * sc,
		"dir": Vector3.UP, "spread": 90.0, "size": 0.14, "damping": 2.0, "once": true, "explosive": 1.0,
		"pos": pos, "gravity": Vector3(0, -0.6, 0)})


## The Outer Door wall: a translucent ring of panels with hazard bands and
## a countdown band around its top edge.
class DoorWall:
	extends Node3D
	var radius := 4.0
	var life := 3.0
	const HEIGHT := 1.6
	var _t := 0.0
	var _opening := -1.0
	var _wall: MeshInstance3D
	var _wall_mat: StandardMaterial3D
	var _band_mat: StandardMaterial3D
	var _count: MeshInstance3D
	var _count_mat: ShaderMaterial

	func _ready() -> void:
		_wall = MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = radius
		cyl.bottom_radius = radius
		cyl.height = HEIGHT
		cyl.radial_segments = 48
		cyl.cap_top = false
		cyl.cap_bottom = false
		_wall.mesh = cyl
		_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wall_mat = StandardMaterial3D.new()
		_wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_wall_mat.albedo_color = Color(FROST, 0.16)
		_wall.material_override = _wall_mat
		_wall.position.y = HEIGHT * 0.5
		add_child(_wall)
		# Panel seams and hazard bands at the foot and top.
		_band_mat = StandardMaterial3D.new()
		_band_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_band_mat.albedo_color = Color(1.0, 0.82, 0.25)
		_band_mat.emission_enabled = true
		_band_mat.emission = Color(1.0, 0.75, 0.2)
		_band_mat.emission_energy_multiplier = 1.2
		var seam_mat := StandardMaterial3D.new()
		seam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		seam_mat.albedo_color = Color(WHITE, 0.8)
		seam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var panels := 16
		for i in panels:
			var a := TAU * i / float(panels)
			var seam := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = Vector3(0.06, HEIGHT, 0.06)
			seam.mesh = bx
			seam.material_override = seam_mat
			seam.position = Vector3(cos(a) * radius, HEIGHT * 0.5, sin(a) * radius)
			add_child(seam)
			if i % 2 == 0:
				var stripe := MeshInstance3D.new()
				var sb := BoxMesh.new()
				sb.size = Vector3(0.5, 0.1, 0.05)
				stripe.mesh = sb
				stripe.material_override = _band_mat
				stripe.position = Vector3(cos(a + 0.1) * radius, 0.12, sin(a + 0.1) * radius)
				stripe.rotation.y = -a - 0.1 + PI * 0.5
				add_child(stripe)
		# Countdown: a ring drawn on top that drains as the door runs down.
		_count = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2, 2)
		_count.mesh = pm
		_count_mat = ShaderMaterial.new()
		_count_mat.shader = AbilityFx.RING_SHADER
		_count_mat.set_shader_parameter("color", Color(FROST, 0.9))
		_count_mat.set_shader_parameter("width", 0.05)
		_count_mat.set_shader_parameter("radius", 0.95)
		_count_mat.set_shader_parameter("alpha", 1.0)
		_count.material_override = _count_mat
		_count.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_count.position.y = 0.08
		_count.scale = Vector3(radius, 1, radius)
		add_child(_count)
		scale = Vector3(1, 0.05, 1)

	func open() -> void:
		if _opening < 0.0:
			_opening = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _opening >= 0.0:
			_opening += delta
			scale.y = maxf(1.0 - _opening / 0.3, 0.01)
			if _opening > 0.3:
				queue_free()
			return
		# Rises fast, then holds; opens itself if door_open never arrives.
		scale.y = minf(1.0, 0.05 + _t / 0.15)
		if _t > life + 0.5:
			open()
		var left := clampf(1.0 - _t / maxf(life, 0.05), 0.0, 1.0)
		_count.scale = Vector3(radius * (0.2 + 0.8 * left), 1, radius * (0.2 + 0.8 * left))
		var last := life - _t < 1.0
		var col := ALARM if last else FROST
		_count_mat.set_shader_parameter("color", Color(col, 0.9))
		_wall_mat.albedo_color = Color(col if last and fposmod(_t, 0.3) < 0.15 else FROST, 0.16)
