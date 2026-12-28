extends "res://entities/models/solstice.gd"
## Solstice in Longest Day: a priest at sunrise, a full eclipse and a sky split
## down the middle. Day is always her right side (-X), night her left (+X). New
## joints for the animation (all of them carry something in every form):
##   _sleeve_l, _sleeve_r           the long sleeves, from the elbow; they hang
##                                  down when an arm is raised.
##   _sleeve_l_low, _sleeve_r_low   their lower half.
##   _day_front, _day_back          the overrobe's four panels, on _robe: the two
##   _night_front, _night_back      halves can be folded over each other.
##   _disc                          behind her head: a half risen sun (form 1),
##                                  the eclipse (form 2), the wheel of day and
##                                  night (form 3). Turn it round Z.
##   _wheel                         the calendar round her waist; turn it round Y.
##   _tiles[0..11]                  its twelve tiles, January in front, each on
##                                  its own hinge at the top edge.
## The eclipse and the globe of sky are cards drawn by shaders; they turn to the
## camera by themselves, so only their place and scale matter.

const ECLIPSE := preload("res://visuals/skins/solstice_longest_day_eclipse.gdshader")
const GLOBE := preload("res://visuals/skins/solstice_longest_day_globe.gdshader")
const CLOTH := preload("res://visuals/skins/solstice_longest_day_cloth.gdshader")

var _sleeve_l: Node3D
var _sleeve_r: Node3D
var _sleeve_l_low: Node3D
var _sleeve_r_low: Node3D
var _day_front: Node3D
var _day_back: Node3D
var _night_front: Node3D
var _night_back: Node3D
var _disc: Node3D
var _wheel: Node3D
var _tiles: Array[Node3D] = []
var _eclipse: MeshInstance3D
var _globe: MeshInstance3D
var _eclipse_mat: ShaderMaterial
var _globe_mat: ShaderMaterial
var _sky_mat: ShaderMaterial  ## The sky woven into her clothes (form 3).


func _build() -> void:
	super()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = CLOTH
	_sleeve_l = pivot(Vector3(0, -0.30, -0.02), arm_l)
	_sleeve_r = pivot(Vector3(0, -0.30, -0.02), arm_r)
	_sleeve_l_low = pivot(Vector3(0, -0.24, -0.07), _sleeve_l)
	_sleeve_r_low = pivot(Vector3(0, -0.24, -0.07), _sleeve_r)
	_day_front = pivot(Vector3(-0.09, 0.03, 0.11), _robe)
	_day_back = pivot(Vector3(-0.09, 0.03, -0.11), _robe)
	_night_front = pivot(Vector3(0.09, 0.03, 0.11), _robe)
	_night_back = pivot(Vector3(0.09, 0.03, -0.11), _robe)
	_disc = pivot(Vector3(0, 0.10, -0.17), head)
	_eclipse_mat = ShaderMaterial.new()
	_eclipse_mat.shader = ECLIPSE
	_eclipse = _card(_eclipse_mat, 1.5)
	_globe_mat = ShaderMaterial.new()
	_globe_mat.shader = GLOBE
	_globe = _card(_globe_mat, 1.5)
	_wheel = pivot(Vector3(0, -0.02, 0), hips)
	for i in 12:
		var a := TAU * i / 12.0
		var t := pivot(Vector3(0.40 * sin(a), 0.0, 0.40 * cos(a)), _wheel)
		_tiles.append(t)
	# A piece of cloth the mesh paints with the sky keeps its material here.
	var cloth := part(box(0.01, 0.01, 0.01), _sky_mat, Vector3(0, 0.4, 0), Vector3.ZERO, Vector3.ONE, torso)
	cloth.name = "SkyCloth"
	_on_form()
	acts_recall = true
	death_style = "power_down"
	stride = 0.44
	foot_lift = 0.083
	arm_swing = 0.14
	motion_style({
		"breath_rate": 1.42, "breath": 0.58, "sway_rate": 0.81, "sway": 0.57,
		"fidget": "tilt", "fidget_every": 6.1, "fidget_len": 2.09, "bounce": 0.0,
		"hip_roll": 0.28, "swagger": 0.66, "nod": 0.04, "atk_follow": 6.2,
		"cast_snap": 3.7, "cast_accent": "snap",
	})


func _card(mat: ShaderMaterial, size: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mi := part(quad, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _disc)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _on_form() -> void:
	_eclipse.visible = form == 2
	_globe.visible = form == 3


func _pose(delta: float) -> void:
	super(delta)
	_sky_mat.set_shader_parameter("night_on", _night)
	var run := move_blend
	var day := sin(time * 1.27)
	var night := sin(time * 1.86 + 1.14) if form == 3 else -day
	var still := idle_weight()
	var free := 1.0 - ease01(4.0 * maxf(cast_env(), maxf(attack_kick, windup_blend)))
	var mark := flourish() * still * free
	var stroke := ease01((flourish_t() - 0.32) / 0.23)
	if time > 0.0:
		hips.scale = Vector3.ONE
		_robe.scale = Vector3.ONE
		_disc.scale = Vector3.ONE
		_disc.position = Vector3(0, 0.1, -0.17)
		_disc.rotation.z = time * 0.21 if form == 3 else 0.0
		hand_l.rotation.y = 1.42 * night * still * free
		hand_r.rotation.y = -1.42 * day * still * free
		var bow := still if form == 2 else 0.0
		var spread := 0.73 * still - 0.35 * bow
		arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.74 - 0.57 * night * still + 0.17 * step, 0, 0.31 + spread + 0.34 * night * still), free)
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.74 - 0.57 * day * still - 0.17 * step, 0, -0.31 - spread - 0.34 * day * still), free)
		torso.rotation.y += free * (0.16 * day * still + 0.13 * run)
		head.rotation = head.rotation.lerp(Vector3(0.49 * bow + 0.13 * mark, -0.43 * day * still * (1.0 - bow), 0.06 * night), free)
		# A short diagonal stroke over the front of the calendar.
		reach_for(arm_r, Vector3(-0.36 + 0.47 * stroke, 0.79 - 0.41 * stroke, 0.51), ease01(mark * 1.7))
		if form == 2:
			var under := Vector3(0, 2.23 + 0.04 * day, -0.14)
			_sun.position = _sun.position.lerp(under, bow * free)
			_moon.position = _moon.position.lerp(under + Vector3(0, 0, 0.03), bow * free)
			_disc.position.y += 0.29 * bow * free
	_wheel.rotation.y = fposmod(time * 0.16, TAU) + 0.29 * mark * stroke
	for i in 12:
		var flip := 0.89 * mark if i == 0 else 0.0
		_tiles[i].rotation = Vector3(0.1 * run + 0.03 * sin(time * 1.6 + i * 1.3) + flip, TAU * i / 12.0, 0)
	_sleeves(0.12 * step, 0.05 * sin(time * 1.5), 0.05 * sin(time * 1.5 + 1.0))
	_day_front.rotation = Vector3(-0.28 * maxf(step, 0.0), 0, 0.01 * sin(time * 1.2))
	_night_front.rotation = Vector3(-0.28 * maxf(-step, 0.0), 0, 0.01 * sin(time * 1.2 + 1.0))
	_day_back.rotation = Vector3(0.19 * run + 0.14 * step, 0, 0.01 * sin(time * 1.2 + 2.0))
	_night_back.rotation = Vector3(0.19 * run - 0.14 * step, 0, 0.01 * sin(time * 1.2 + 3.0))
	if form == 3 and time > 0.0:
		_day_front.rotation.z -= 0.065 * (1.0 + day) * still
		_night_front.rotation.z += 0.065 * (1.0 + night) * still


func _sleeves(lag: float, left: float, right: float) -> void:
	# The arm's Euler decomposition flips as the hands meet overhead.
	# Follow its down axis, which stays continuous through that pose.
	var w := ease01(recall_w)
	var left_axis := arm_l.basis.y.normalized()
	var right_axis := arm_r.basis.y.normalized()
	var l := clampf(-0.55 * asin(clampf(left_axis.z, -1.0, 1.0)), -0.4, 1.0)
	var r := clampf(-0.55 * asin(clampf(right_axis.z, -1.0, 1.0)), -0.4, 1.0)
	l = lerpf(clampf(-0.55 * arm_l.rotation.x, -0.4, 1.0), l, w)
	r = lerpf(clampf(-0.55 * arm_r.rotation.x, -0.4, 1.0), r, w)
	_sleeve_l.rotation = Vector3(l + lag, 0, 0.3 * lerpf(-arm_l.rotation.z, left_axis.x, w))
	_sleeve_r.rotation = Vector3(r - lag, 0, 0.3 * lerpf(-arm_r.rotation.z, right_axis.x, w))
	_sleeve_l_low.rotation = Vector3(0.35 * l + left + 0.12 * move_blend, 0, 0)
	_sleeve_r_low.rotation = Vector3(0.35 * r + right + 0.12 * move_blend, 0, 0)


func _recall_pose(w: float) -> void:
	var arc: Node3D = props["arc"]
	var sun: Node3D = props["arc/sun"]
	var moon: Node3D = props["arc/moon"]
	arc.visible = w > 0.0
	_on_form()
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var exchange := ease01((t - 0.37) / 2.03)
	var meet := ease01((t - 2.36) / 1.85)
	var shut := ease01((1.5 - recall_left) / 0.81)
	var draw := ease01((0.91 - recall_left) / 0.91)
	var breathe := sin(t * 2.64)
	var high := 0.14 + 0.04 * breathe
	var a := lerpf(0.53 + 1.49 * exchange, high, meet)
	var b := lerpf(2.02 - 1.49 * exchange, high, meet)
	var appear := maxf(0.002, w * ease01(t / 0.47))
	sun.rotation.z = a * (1.0 - shut)
	moon.rotation.z = -b * (1.0 - shut)
	sun.position.z = 0.15
	moon.position.z = 0.24
	sun.scale = Vector3.ONE * appear
	moon.scale = sun.scale
	arc.scale = Vector3(1.0 - 0.97 * draw, 1.0 + 0.35 * draw, 1.0 - 0.97 * draw)
	arc.position.y = 0.41 * meet - 0.57 * shut + 0.47 * draw
	_sun.scale *= 1.0 - 0.999 * w
	_moon.scale *= 1.0 - 0.999 * w
	_disc.scale = Vector3.ONE * (1.0 - 0.997 * w * shut)
	hips.position.y = lerpf(hips.position.y, hip_height + 0.91 * draw, w)
	hips.scale = Vector3.ONE.lerp(Vector3(0.06, 0.74, 0.06), draw * w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.11 * meet, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.16 - 0.49 * meet + 0.79 * shut, (exchange - 0.5) * 1.63 * (1.0 - meet), 0), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.64 - 0.14 * breathe, 0, PI - b - 0.2), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.64 + 0.14 * breathe, 0, -PI + a + 0.2), w)
	reach_for(arm_l, Vector3(-0.04, 0.91, 0.31), w * shut)
	reach_for(arm_r, Vector3(0.04, 0.91, 0.34), w * shut)
	_sleeves(0, 0.07 * breathe, -0.07 * breathe)
	_sleeve_l.rotation.z += 0.46 * w * shut
	_sleeve_r.rotation.z -= 0.46 * w * shut
	if w * shut > 0.77:
		_eclipse.visible = false
		_globe.visible = false
		if fx != null:
			fx.visible = false


func _death_extra(d: float) -> void:
	super(d)
	transform = Transform3D.IDENTITY
	var day := ease01(d / 0.32)
	var night := ease01((d - 0.16) / 0.29)
	var together := ease01((d - 0.38) / 0.23)
	var knees := ease01((d - 0.36) / 0.34)
	var cross := ease01((d - 0.55) / 0.27)
	var bow := ease01((d - 0.69) / 0.27)
	hips.position = Vector3(0, hip_height - 0.61 * knees, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.22 * knees, 0, 0.11 * knees)
	leg_r.rotation = Vector3(1.22 * knees, 0, -0.11 * knees)
	torso.rotation = Vector3(0.14 * together + 0.97 * bow, 0, 0)
	head.rotation = Vector3(0.19 * together + 0.38 * bow, 0, 0)
	arm_r.rotation = Vector3(-0.83 + 0.53 * day - 0.79 * cross, 0.68 * cross, -1.33 + 0.71 * day + 0.47 * together)
	arm_l.rotation = Vector3(-0.71 + 0.41 * night - 0.87 * cross, -0.68 * cross, 1.12 - 0.5 * night - 0.47 * together)
	hand_l.rotation = Vector3.ZERO
	hand_r.rotation = Vector3.ZERO
	_sleeves(0, 0, 0)
	# fit_robe follows both knees after this pose. Let the panels ride that turn.
	_robe.rotation = Vector3(-0.08 * knees, 0, 0)
	_day_front.rotation = Vector3(-0.15 * knees, -0.37 * cross, 0.54 * cross)
	_night_front.rotation = Vector3(-0.11 * knees, 0.41 * cross, -0.49 * cross)
	_day_back.rotation = Vector3(0.05 * knees, 0, 0)
	_night_back.rotation = _day_back.rotation
	_wheel.rotation.y = 0.43 * knees
	for i in 12:
		_tiles[i].rotation.x = 0.35 * knees
	_disc.rotation.z = 0.28 * together if form == 3 else 0.0
	_disc.position = Vector3(0, 0.1, -0.17)
	_disc.scale = Vector3.ONE * (1.0 - 0.74 * bow)
	_sun.scale *= 1.0 - 0.998 * cross
	_moon.scale *= 1.0 - 0.998 * cross
	if bow > 0.44:
		_eclipse.visible = false
		_globe.visible = false
		if fx != null:
			fx.visible = false


func on_revive() -> void:
	super()
	_recall_pose(0.0)
