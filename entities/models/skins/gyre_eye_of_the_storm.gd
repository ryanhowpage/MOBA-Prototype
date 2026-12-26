extends "res://entities/models/gyre.gd"
## Gyre in Eye Of The Storm: a shepherd of nine small clouds, until the ninth
## one opens. New joints for the animation:
##   _clouds[0..8]  the nine small clouds, three on each storm ring (they ride
##                  round with _ring_parts). Each cloud's bell hangs under it.
##                  In the third form the ninth is gone: it is the eye.
##   _cape          her cloak at the shoulders, _cape_low its lower half.
##   _skirts[0..2]  three skirts, top to bottom (one in the first form); turn
##                  them round Y for a swirl.
##   _crook         the shepherd's crook on her back; _bell hangs from its curl.
##   _crown         her hat (form 1), the turning wind cups (form 2, round Y) or
##                  the fan of lashes (form 3).
##   _lids[0..1]    the two lid plates over her shoulders, left and right (form 3).
##   _eye           the pale eye behind her (form 3; hidden before that, and a
##                  recall may show it): scale it to make it bigger, and call
##                  open_eye(0..1) to open or shut it.
## The clouds and the eye are cards drawn by shaders (visuals/skins); they turn
## to the camera by themselves, so only their place and scale matter.

const CLOUD := preload("res://visuals/skins/cloud.gdshader")
const SMALL := preload("res://visuals/skins/clouds/small.png")
const LIDS := preload("res://visuals/skins/clouds/eye_lids.png")
const EYE := preload("res://visuals/skins/gyre_eye_of_the_storm_eye.gdshader")
## Lit side, shaded side and lightning of the small clouds, by form.
const CLOUDS := [["FFFFFF", "A9C4E6", 0.0], ["A7B0C2", "39415A", 0.75], ["FFFFFF", "8FA6D6", 0.12]]

var _clouds: Array[Node3D] = []
var _cape: Node3D
var _cape_low: Node3D
var _skirts: Array[Node3D] = []
var _crook: Node3D
var _bell: Node3D
var _crown: Node3D
var _lids: Array[Node3D] = []
var _eye: Node3D
var _cloud_mats: Array[ShaderMaterial] = []
var _eye_mat: ShaderMaterial


func _build() -> void:
	super()
	_cape = pivot(Vector3(0, 0.70, -0.12), torso)
	_cape_low = pivot(Vector3(0, -0.42, -0.16), _cape)
	for y in [0.10, 0.04, -0.06]:
		_skirts.append(pivot(Vector3(0, y, 0), hips))
	_crook = pivot(Vector3(-0.13, 0.42, -0.24), torso)
	_bell = pivot(Vector3(-0.27, 0.70, 0.0), _crook)
	_crown = pivot(Vector3(0, 0.15, -0.02), head)
	for s in [1.0, -1.0]:
		_lids.append(pivot(Vector3(0.27 * s, 0.68, -0.02), torso))
	for i in 9:
		var a := TAU * float(i / 3) / 3.0 + (i % 3) * 0.7
		var r: float = [0.46, 0.53, 0.60][i % 3]
		var c := pivot(Vector3(sin(a) * r, 0.03, cos(a) * r), _ring_parts[i % 3])
		var mat := ShaderMaterial.new()
		mat.shader = CLOUD
		mat.set_shader_parameter("shape", SMALL)
		mat.set_shader_parameter("tile", Vector4((i * 3 % 4) * 0.25, 0, 0.25, 1))
		mat.set_shader_parameter("seed", i * 1.37)
		mat.set_shader_parameter("flip", 1.0 if i % 2 else -1.0)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * (0.27 + 0.03 * (i % 3))
		_plain(part(quad, mat, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, c))
		_cloud_mats.append(mat)
		_clouds.append(c)
	_eye = pivot(Vector3(0, 1.08, 0.0), torso)
	_eye_mat = ShaderMaterial.new()
	_eye_mat.shader = EYE
	_eye_mat.set_shader_parameter("lids", LIDS)
	var card := QuadMesh.new()
	card.size = Vector2(1.8, 1.35)
	_plain(part(card, _eye_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _eye))
	_eye.visible = false
	acts_recall = true
	death_style = "kneel"
	stride = 0.56
	step_scale = 1.08
	foot_lift = 0.12
	motion_style({
		"breath_rate": 1.55, "breath": 1.2, "sway_rate": 0.9, "sway": 1.0,
		"fidget": "stretch", "fidget_every": 5.0, "fidget_len": 1.4, "bounce": 0.5,
		"hip_roll": 1.12, "swagger": 0.8, "nod": 0.3, "tilt": 0.75,
		"atk_lean": 0.5, "atk_twist": 0.6, "atk_recoil": 0.1, "atk_follow": 3.8,
		"cast_snap": 2.4, "cast_accent": "sway", "cast_amp": 1.3,
	})


func _plain(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 0 shut (a line of cloud) .. 1 wide open.
func open_eye(much: float) -> void:
	_eye_mat.set_shader_parameter("open", much)


func _on_form() -> void:
	_eye.visible = form == 3
	_clouds[8].visible = form < 3
	for m in _cloud_mats:
		m.set_shader_parameter("lit", Color(CLOUDS[form - 1][0]))
		m.set_shader_parameter("shade", Color(CLOUDS[form - 1][1]))
		m.set_shader_parameter("storm", CLOUDS[form - 1][2])


# The shaft is modelled with a 17-degree slant in its own local space.
func _staff(up: Vector3, grip: float, amount: float) -> void:
	var body := hips.transform * torso.transform
	var palm := body * arm_r.transform * hand_r.position
	var axis := up.normalized()
	var rod := Basis(Quaternion(Vector3.UP, axis)) * Basis(Vector3.BACK, deg_to_rad(-17.0))
	var center := palm - axis * grip
	center.y = maxf(center.y, 0.62 * axis.y + 0.013)
	_crook.transform = _crook.transform.interpolate_with(body.affine_inverse() * Transform3D(rod, center), amount)


func _pose(delta: float) -> void:
	super(delta)
	for i in 9:
		_clouds[i].position.y = 0.03 + 0.025 * sin(time * 1.3 + i * 2.1)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.42) if dying else 1.0
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := (1.0 - attack_kick) * (1.0 - windup_blend) * (1.0 - spell) * live
	var still := idle_weight() * free
	var walk := move_blend
	var lag := sin(gait_phase - 1.05) * walk
	var count := flourish() * live
	var f := flourish_t()
	var call_back := ease01((f - 0.53) / 0.09) - ease01((f - 0.67) / 0.27)
	var scan := sin(time * 1.04) * live
	var drift := sin(time * 1.61) * live
	_crook.position = Vector3(-0.13, 0.42, -0.24)
	_crook.rotation = Vector3.ZERO
	_crook.scale = Vector3.ONE
	_bell.rotation.z = 0.17 * drift + 0.53 * lag
	torso.rotation.z += 0.19 * still - 0.11 * lag
	torso.rotation.x += 0.13 * still
	head.rotation.y += 0.51 * scan * still + (0.83 - 1.56 * f) * count
	head.rotation.x += 0.31 * still - 0.44 * call_back * count
	_arm(arm_r, Vector3(-1.11 - 0.34 * lag, -0.26, -0.19), free)
	_arm(arm_l, Vector3(-1.16 - 0.31 * sin(6.0 * PI * f), 0.86 - 1.63 * f, 0.21 + 0.77 * call_back), count)
	_staff(Vector3(0.08, 1, -0.08 + 0.32 * lag), 0.49 - 0.24 * walk, free)
	_cape.rotation = Vector3(0.12 + 0.39 * walk + 0.07 * drift, -0.19 * lag, 0)
	_cape_low.rotation = Vector3(0.26 * walk + 0.11 * scan, 0, 0.24 * lag)
	_crown.rotation.y = fposmod(time * 2.4, TAU) if form == 2 else 0.0
	_eye.position = Vector3(-0.41 * scan, 1.16 + 0.079 * drift, -0.32)
	_eye.scale = Vector3.ONE * (0.88 + 0.09 * drift)
	open_eye(0.91 - 0.83 * pow(maxf(0.0, cos(time * 1.37)), 32.0))
	for i in 2:
		_lids[i].rotation.x = 0.14 * drift - 0.34 * count
	for i in 3:
		var speed := 0.79 + i * 0.39 if form == 2 else 0.14 if form == 3 else 0.0
		_skirts[i].rotation = Vector3(0.12 * walk, fposmod(time * speed, TAU), 0.13 * lag)
		_skirts[i].scale = Vector3.ONE
		_ring_parts[i].rotation.y -= (0.97 if form == 1 else 0.46) * time * (1.0 if i != 1 else -1.0)
	for i in 9:
		var n := i % 3
		var a := TAU * floorf(i / 3.0) / 3.0 + n * 0.7
		var r := 0.46 + 0.07 * n
		var wander := Vector3(0.17 * lag, 0.085 * sin(time * 1.69 + i * 1.13), -(0.13 + 0.065 * n) * walk)
		var cloud := _clouds[i]
		cloud.position = Vector3(sin(a) * r, cloud.position.y, cos(a) * r)
		cloud.position += _ring_parts[n].basis.inverse() * wander
		cloud.position.y = lerpf(0.03, cloud.position.y, live)
		cloud.scale = Vector3.ONE
		if i == (7 if form == 3 else 8):
			var stray := count * (1.0 - ease01((f - 0.55) / 0.31))
			cloud.position = cloud.position.lerp(_ring_parts[n].basis.inverse() * Vector3(1.01, 0.37, 0.28), stray)
			cloud.scale *= 1.0 + 0.31 * stray


func _recall_pose(w: float) -> void:
	var eye: Node3D = props["eye"]
	var ring: Node3D = props["eye/ring"]
	eye.visible = w > 0.0 and recall_left < 1.5
	if w <= 0.0:
		return
	var t := recall_t
	var raise_staff := ease01(t / 0.69)
	var circle := ease01((t - 0.62) / 1.57)
	var calm := ease01((t - 2.19) / 0.91)
	var end := 1.5 - recall_left
	var open := ease01(end / 0.48)
	var rise := ease01((end - 0.27) / 1.23)
	var turn := TAU * circle
	var quiet := clampf((t - 0.68) / maxf(0.5, t - end - 0.68), 0.0, 1.0)
	var wind := t * 0.58 + 12.0 * quiet * quiet + 5.0 * maxf(0.0, end)
	hips.position = hips.position.lerp(Vector3(0, 0.88 + 2.05 * rise, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.08 * raise_staff * (1.0 - calm), -0.31 * sin(turn), 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.59 * raise_staff, -0.52 * sin(turn), 0), w)
	_arm(arm_l, Vector3(-0.21, 0, 0.54 + 0.67 * sin(PI * circle) - 0.36 * rise), w)
	_arm(arm_r, Vector3(-1.11 - 1.51 * raise_staff + 2.21 * calm, 0.45 * sin(turn), -0.19 - 0.29 * calm + 0.28 * rise), w)
	var arc := Vector3(-0.68 * cos(turn), 0.79, 0.68 * sin(turn))
	_staff(Vector3.UP.lerp(arc, raise_staff * (1.0 - calm)), 0.47 - 0.68 * raise_staff + 0.26 * calm, w)
	_bell.rotation.z *= 1.0 - w * calm
	_cape.rotation *= 1.0 - w * calm
	_cape_low.rotation *= 1.0 - w * calm
	_crown.rotation.y *= 1.0 - w * calm
	_eye.position = _eye.position.lerp(Vector3(0, 1.21, -0.39), w)
	_eye.scale = _eye.scale.lerp(Vector3.ONE * (0.83 - 0.828 * open), w)
	_rings.rotation = _rings.rotation.lerp(Vector3(0.06, 0, 0), w)
	_rings.scale = _rings.scale.lerp(Vector3.ONE * (1.19 - 0.43 * quiet - 0.755 * rise), w)
	for i in 3:
		_skirts[i].rotation *= 1.0 - w * calm
		_ring_parts[i].rotation.y = lerp_angle(_ring_parts[i].rotation.y, wind * (1.0 + 0.19 * i) * (-1.0 if i == 1 else 1.0), w)
	for i in 9:
		var n := i % 3
		var a := TAU * floorf(i / 3.0) / 3.0 + n * 0.7
		var p := Vector3(sin(a) * 0.68, -0.48 + n * 0.44 + 0.1 * sin(t * 3.0 + i), cos(a) * 0.68)
		_clouds[i].position = _clouds[i].position.lerp(p, w)
		_clouds[i].scale = _clouds[i].scale.lerp(Vector3.ONE * (1.0 + 0.52 * quiet), w)
	ring.rotation.y = 2.1 * open + 0.68 * rise
	ring.scale = Vector3.ONE * maxf(0.001, open * w)


func _death_extra(d: float) -> void:
	super(d)
	var wind := ease01(d / 0.29)
	var sit := ease01((d - 0.12) / 0.4)
	var lay := ease01((d - 0.33) / 0.39)
	var curl := ease01((d - 0.51) / 0.36)
	var arrive := ease01((d - 0.56) / 0.31)
	var bob := sin(PI * ease01((d - 0.8) / 0.19))
	rotation.x = 0.0
	position.y = 0.0
	hips.position.y += hip_height * 0.45 * ease01(d / 0.4)
	hips.position = hips.position.lerp(Vector3(-0.14 * curl, 0.22 + 0.1 * curl, -0.16), sit)
	hips.rotation = Vector3(0, 0.08 * sit, -1.41 * curl)
	leg_l.rotation = Vector3(-1.42 * sit, 0.22 * sit, 0)
	leg_r.rotation = Vector3(-1.44 * sit, -0.15 * sit, 0)
	torso.rotation = Vector3(0.19 * sit + 0.54 * curl, 0, 0)
	head.rotation = Vector3(0.51 * sit, 0, 0)
	_arm(arm_r, Vector3(-1.13 + 0.31 * curl, 0, -0.62 + 1.02 * curl), wind)
	_arm(arm_l, Vector3(-0.96 * curl, 0, 0.34 - 0.72 * curl), wind)
	_crown.rotation.y = 0.0
	_bell.rotation.z *= 1.0 - lay
	_eye.scale *= 1.0 - 0.998 * wind
	open_eye(1.0 - wind)
	_rings.scale *= 1.0 - 0.998 * sit
	for i in 3:
		var speed := 0.79 + i * 0.39 if form == 2 else 0.14 if form == 3 else 0.0
		_skirts[i].rotation = Vector3(0, (_death_start + 0.19 * wind) * speed, 0)
		_skirts[i].scale = Vector3.ONE.lerp(Vector3(0.79, 0.59, 0.79), sit)
	_staff(Vector3.UP, 0.47, 1.0)
	var body := hips.transform * torso.transform
	var rest := Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, deg_to_rad(-17.0)), Vector3(-0.59, 0.055, 0.06))
	_crook.transform = body.affine_inverse() * (body * _crook.transform).interpolate_with(rest, lay)
	var cloud: Node3D = props["cloud"]
	cloud.visible = d > 0.56
	cloud.position = Vector3(-0.88 + 1.12 * arrive, 1.24 - 0.48 * arrive + 0.078 * bob, 0.16)
	cloud.scale = Vector3.ONE * maxf(0.001, 1.18 * arrive)
	props["cloud/bell"].rotation.z = -0.44 * sin(PI * arrive) + 0.14 * bob


func on_revive() -> void:
	super()
	props["eye"].visible = false
	props["cloud"].visible = false
	for skirt in _skirts:
		skirt.scale = Vector3.ONE
