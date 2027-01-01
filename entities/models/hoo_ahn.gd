extends ChampionModel
## Hoo-Ahn, Tank (Halcyon): an old Kestrel siege gun on four legs, dark iron
## under white enamel plates, with a round lighthouse lamp beside its barrel
## for an eye. One body in two shapes. Folded (Tank form) the plates shut
## round it like a wedge, and it stands tall with a stub of barrel in front.
## Unfolded (Cannon form) the front plates slide apart into a gun shield, the
## sides drop open, the gun rises, the barrel runs out to twice its length and
## the legs spread low. Three brass shells on top of the gun are its ammo.
##
## _fold(k) is that change, from 0 (folded) to 1 (unfolded). The kit sets it
## every frame through show_gun(); in menus and art tools it stays folded.
## The feet are planted by _pose_legs(), whatever the body does above them.

const LAMP := Color(1.0, 0.80, 0.42)
const SHELLS := 3
## Front left, front right, back left, back right.
const FRONT_L := 0
const FRONT_R := 1
const BACK_L := 2
const BACK_R := 3
## When each foot steps, as a share of a full cycle: the diagonal pairs step
## almost together, the way a heavy trot falls.
const BEAT: Array[float] = [0.0, 0.5, 0.56, 0.06]

## The body's height and where each foot stands (x and z from the middle).
const TALL := 1.14
const LOW := 0.62
const STAND := Vector2(0.62, 0.64)
const SPREAD := Vector2(1.02, 1.04)
## Hips on the body, the two leg bones, and the ankle above the floor.
const HIP := Vector3(0.36, -0.07, 0.40)
const THIGH := 0.56
const SHIN := 0.70
const ANKLE := 0.13

## The gun's axle in the hull, and how far it rises and tilts in Cannon form.
const GUN_AT := Vector3(0, 0.44, 0.0)
const RISE := 0.24
const TILT := -0.24
## How far each of the two inner tubes runs out.
const RUN := 0.62
## The muzzle on the last tube.
const MUZZLE := Vector3(0, 0, 1.66)
const LAMP_FOLDED := Vector3(0.27, 0.36, 0.60)
const LAMP_OUT := Vector3(0.29, 0.27, 0.22)
const PLATE_AT := Vector3(0.30, 0.66, 0.66)
const SIDE_AT := Vector3(0.565, 0.34, 0.0)
## Seconds that Last Call aims, and that Groundbreaker is in the air (the
## kit's own times, data/hoo_ahn.tres).
const AIM := 0.5
const JUMP := 0.6
const REAR_AT := Vector3(0.50, 0.60, -0.62)

## Portrait framing (tools/champion_portraits): hull, lamp and barrel.
var portrait_span := 2.0

## Everything: the chassis that the legs hang from.
var _body: Node3D
## All of the body above the deck; the motion style sways it over the legs.
var _hull: Node3D
## The gun's mount (rises), its cradle (tilts), and the two tubes (run out).
var _mount: Node3D
var _cradle: Node3D
var _tube_a: Node3D
var _tube_b: Node3D
## The breech door, hinged on its left side.
var _breech: Node3D
var _shells: Array[Node3D] = []
var _lamp: Node3D
## The brass lid over the lamp: 0 open, 1.6 shut.
var _lid: Node3D
## The white plates: two in front, the two sides (with half the roof each) and
## the two doors behind.
var _front_l: Node3D
var _front_r: Node3D
var _side_l: Node3D
var _side_r: Node3D
var _rear_l: Node3D
var _rear_r: Node3D
## Per leg: the hip turns about Y, the thigh and the shin about X, and the
## foot stays level.
var _hips: Array[Node3D] = []
var _thighs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _feet: Array[Node3D] = []

var _lamp_mat: StandardMaterial3D
## The heat in the muzzle and the breech after a shot.
var _heat_mat: StandardMaterial3D

## The kit's state (show_gun): how far unfolded, shells loaded, the reload from
## 0 to 1 (below 0 when it isn't reloading), and what it is busy with.
var _open := 0.0
var _loaded := SHELLS
var _reload := -1.0
var _planted := false
var _walking := false
var _aiming := false
var _sights := false
## Cannon form is out: the gun aims at its target (GunAim, GunShots).
var _out := false
## Whether the last ability was cast in Cannon form: cast_key is "Q" in both.
var _far := false
var _heat := 0.0
## Keep Walking turns the whole hull over the walking legs toward each shot:
## where to (radians from ahead), and seconds until it turns back.
var _turn := 0.0
var _turn_to := 0.0
var _turn_left := 0.0
## Eased 0 to 1 while planted, aiming and with Sights Up.
var _dig := 0.0
var _brace := 0.0
var _high := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	hip_height = 0.94
	stride = 0.40
	step_scale = 1.15
	foot_lift = 0.17
	_lamp_mat = DarkRelay.glow_mat(LAMP if skin_id == "" else VoyagerSkins.recolor(skin_id, LAMP), 2.4)
	_heat_mat = DarkRelay.glow_mat(Color(1.0, 0.5, 0.14), 0.2)
	var iron := DarkRelay.hull_mat(ArtDirection.trim(voyager_id))
	var brass := accent_mat()
	_body = pivot(Vector3(0, TALL, 0))
	_hull = pivot(Vector3.ZERO, _body)
	motion_body = _hull
	motion_style({
		"breath_rate": 1.1, "breath": 0.5, "sway_rate": 0.5, "sway": 0.35,
		"fidget": "scan", "fidget_every": 8.0, "fidget_len": 2.6,
		"bounce": 0.5, "hip_roll": 0.35, "swagger": 0.8, "nod": 0.2,
		"atk_lean": 0.0, "atk_recoil": 0.0, "atk_twist": 0.0, "atk_follow": 2.6,
		"cast_snap": 2.2, "cast_accent": "brace", "cast_amp": 0.18,
	})
	# Block version, drawn only without the sculpted mesh.
	part(box(0.84, 0.22, 1.05), iron, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _hull)
	part(box(0.9, 0.04, 0.03), mat_team, Vector3(0, 0.05, 0.60), Vector3.ZERO, Vector3.ONE, _hull)
	_mount = pivot(Vector3.ZERO, _hull)
	_cradle = pivot(GUN_AT, _mount)
	part(cyl(0.15, 0.15, 1.3, 14), iron, Vector3(0, 0, 0.15), Vector3(90, 0, 0), Vector3.ONE, _cradle)
	part(box(0.32, 0.32, 0.36), iron, Vector3(0, 0, -0.68), Vector3.ZERO, Vector3.ONE, _cradle)
	_tube_a = pivot(Vector3.ZERO, _cradle)
	part(cyl(0.105, 0.105, 0.9, 14), iron, Vector3(0, 0, 0.72), Vector3(90, 0, 0), Vector3.ONE, _tube_a)
	_tube_b = pivot(Vector3.ZERO, _tube_a)
	part(cyl(0.12, 0.12, 0.34, 14), brass, Vector3(0, 0, 1.48), Vector3(90, 0, 0), Vector3.ONE, _tube_b)
	part(cyl(0.06, 0.06, 0.02, 14), _heat_mat, Vector3(0, 0, 1.655), Vector3(90, 0, 0), Vector3.ONE, _tube_b)
	_breech = pivot(Vector3(0.15, 0, -0.86), _cradle)
	part(box(0.28, 0.28, 0.08), iron, Vector3(-0.15, 0, -0.04), Vector3.ZERO, Vector3.ONE, _breech)
	for i in SHELLS:
		var shell := pivot(Vector3(0.125 * (i - 1), 0.245, -0.32), _cradle)
		part(cyl(0.028, 0.05, 0.42, 10), brass, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, shell)
		_shells.append(shell)
	_lamp = pivot(LAMP_FOLDED, _cradle)
	part(cyl(0.15, 0.15, 0.2, 16), brass, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _lamp)
	part(sphere(0.12, 14), _lamp_mat, Vector3(0, 0, 0.09), Vector3.ZERO, Vector3(1, 1, 0.4), _lamp)
	_lid = pivot(Vector3.ZERO, _lamp)
	_front_l = pivot(PLATE_AT, _mount)
	_front_r = pivot(PLATE_AT * Vector3(-1, 1, 1), _mount)
	_side_l = pivot(SIDE_AT, _hull)
	_side_r = pivot(SIDE_AT * Vector3(-1, 1, 1), _hull)
	_rear_l = pivot(REAR_AT, _hull)
	_rear_r = pivot(REAR_AT * Vector3(-1, 1, 1), _hull)
	for front: Node3D in [_front_l, _front_r]:
		part(box(0.5, 0.66, 0.07), mat_hull, Vector3.ZERO, Vector3(-28, 0, 0), Vector3.ONE, front)
	for s: float in [1.0, -1.0]:
		part(box(0.07, 0.66, 1.0), mat_hull, Vector3(-0.12 * s, 0.33, 0), Vector3(0, 0, 20 * s), Vector3.ONE, _side_l if s > 0.0 else _side_r)
		part(box(0.4, 0.5, 0.06), mat_hull, Vector3(-0.24 * s, 0.1, 0), Vector3.ZERO, Vector3.ONE, _rear_l if s > 0.0 else _rear_r)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var ahead := 1.0 if i < 2 else -1.0
		var hip := pivot(HIP * Vector3(side, 1, ahead), _body)
		part(cyl(0.13, 0.15, 0.2, 14), iron, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, hip)
		var thigh := pivot(Vector3.ZERO, hip)
		part(box(0.13, 0.16, THIGH), iron, Vector3(0, 0, THIGH * 0.5), Vector3.ZERO, Vector3.ONE, thigh)
		var shin := pivot(Vector3(0, 0, THIGH), thigh)
		part(box(0.12, 0.13, SHIN), mat_hull, Vector3(0, 0, SHIN * 0.5), Vector3.ZERO, Vector3.ONE, shin)
		var foot := pivot(Vector3(0, 0, SHIN), shin)
		part(cyl(0.12, 0.17, ANKLE, 12), iron, Vector3(0, -ANKLE * 0.5, 0), Vector3.ZERO, Vector3.ONE, foot)
		_hips.append(hip)
		_thighs.append(thigh)
		_shins.append(shin)
		_feet.append(foot)


## The kit's state, every frame.
func show_gun(kit: HooAhnKit, _delta: float) -> void:
	_open = kit.open_share()
	_out = _open > 0.9
	_loaded = kit.shells
	_reload = kit.reload_share() if kit.reload_left > 0.0 else -1.0
	_planted = kit.planted()
	_walking = kit.walk_left > 0.0
	if _aiming and not kit.aiming() and _far and cast_key == "Q" and cast_t() * cast_len < AIM - 0.05:
		_take_pose()
		cast_pulse = 0.0  # stopped before the shot
	_aiming = kit.aiming()
	_sights = kit.sights_left > 0.0


## Keep Walking fired at `point` (world space).
func fire_at(point: Vector3) -> void:
	if dying or not is_inside_tree():
		return
	var way := to_local(point)
	_turn_to = atan2(way.x, way.z)
	_turn = lerp_angle(_turn, _turn_to, 0.75)
	_turn_left = 0.4
	_aim_cut(_turn_to)
	on_attack()


func on_attack() -> void:
	super.on_attack()
	_heat = 1.0


# A cut starts from the last displayed pose, never from an earlier blend.
# Store only the rigid parts. The legs are solved again against model-space
# ankle targets so the weight can settle without pulling the feet through the floor.
var _cut_parts: Array[Node3D] = []
var _cut_from: Array[Transform3D] = []
var _cut_feet: Array[Vector3] = []
var _cut_age := 0.0
var _cut_length := 0.0
var _cut_gait := 0.0
var _cut_weight := 0.0
var _last_stride := 0.0
var _stun_lid := 0.0
var _wake_lid := 0.0


# A new shot overrides the previous pose's yaw while the rest keeps easing.
func _aim_cut(yaw: float) -> void:
	if _cut_length > 0.0:
		_cut_from[_cut_parts.find(_hull)].basis = Basis(Vector3.UP, yaw)


func _take_pose() -> void:
	if _cut_parts.is_empty():
		_cut_parts.assign([_body, _hull, _mount, _cradle, _tube_a, _tube_b, _breech,
			_lamp, _lid, _front_l, _front_r, _side_l, _side_r, _rear_l, _rear_r])
		_cut_parts.append_array(_shells)
		_cut_from.resize(_cut_parts.size())
		_cut_feet.resize(4)
	for i in _cut_parts.size():
		_cut_from[i] = _cut_parts[i].transform
	var height := 0.0
	for i in 4:
		_cut_feet[i] = (_body.transform * _hips[i].transform * _thighs[i].transform * _shins[i].transform * _feet[i].transform).origin
		height = maxf(height, _cut_feet[i].y - ANKLE)
	_cut_gait = lerpf(ease01(_last_stride), _cut_gait, _cut_weight)
	_cut_age = 0.0
	# A falling chassis and a fully recoiled siege barrel travel farther.
	var recoil := maxf(0.0, 2.0 * RUN - _tube_a.position.z - _tube_b.position.z) if _out else 0.0
	_cut_length = maxf(0.15 + 0.14 * recoil, height * 0.25)
	_cut_weight = 1.0


func _release_pose(delta: float) -> void:
	if _cut_length <= 0.0:
		return
	_cut_age += delta
	# Short acceleration ramps leave most of the travel at a steady speed.
	# A full smoothstep would spend too much of the frame budget at the ends.
	var u := minf(_cut_age / _cut_length, 1.0)
	var edge := minf(u, 1.0 - u)
	var travel := (edge * edge / 0.36 if edge < 0.18 else edge - 0.09) / 0.82
	_cut_weight = 1.0 - travel if u < 0.5 else travel
	if _cut_weight <= 0.0:
		_cut_length = 0.0
		return
	for i in _cut_parts.size():
		var part_node := _cut_parts[i]
		var old := _cut_from[i]
		part_node.position = part_node.position.lerp(old.origin, _cut_weight)
		# Keep each hinge on its own axis as the skirts cross PI.
		var a := part_node.rotation
		var b := old.basis.get_euler()
		part_node.rotation = Vector3(lerp_angle(a.x, b.x, _cut_weight),
			lerp_angle(a.y, b.y, _cut_weight), lerp_angle(a.z, b.z, _cut_weight))


func on_death() -> void:
	if not dying:
		_take_pose()
	super.on_death()


func on_cast(kind: String) -> void:
	if not dying and cast_pulse > 0.0:
		_take_pose()
	super.on_cast(kind)
	if dying:
		return
	_far = _open > 0.5
	if _far and cast_key == "Q":
		cast_len = AIM + 0.45
	elif cast_key == "Q":
		# Scattershot fires straight ahead, even just after Keep Walking.
		_turn_left = 0.0
		_turn = 0.0
		_aim_cut(0.0)
	elif not _far and cast_key == "R":
		cast_len = JUMP + 0.35


func on_revive() -> void:
	if not dying:
		return
	_cut_length = 0.0
	_cut_weight = 0.0
	_stun_lid = 0.0
	_last_stride = 0.0
	_wake_lid = _lid.rotation.x
	_open = 0.0
	_out = false
	_loaded = SHELLS
	_reload = -1.0
	_planted = false
	_walking = false
	_aiming = false
	_sights = false
	_heat = 0.0
	_turn = 0.0
	_turn_left = 0.0
	_dig = 0.0
	_brace = 0.0
	_high = 0.0
	super.on_revive()


## Where stage `a` to `b` of the change stands at `k`.
static func _stage(k: float, a: float, b: float) -> float:
	return ease01((k - a) / (b - a))


## Folds (0) or unfolds (1) the whole gun. Plates first, then the gun rises,
## then the barrel runs out; the legs spread all the while.
func _fold(k: float) -> void:
	var part_front := _stage(k, 0.0, 0.45)
	var drop := _stage(k, 0.12, 0.58)
	# The heavy skirts hit their stops before the second tube runs out.
	drop += 0.044 * (_stage(k, 0.48, 0.59) - _stage(k, 0.59, 0.76))
	var doors := _stage(k, 0.05, 0.5)
	var rise := _stage(k, 0.24, 0.65)
	rise += 0.16 * (_stage(k, 0.52, 0.67) - _stage(k, 0.67, 0.88))
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var side := Vector3(s, 1, 1)
		var front: Node3D = _front_l if s > 0.0 else _front_r
		front.position = PLATE_AT * side + Vector3(0.33 * s, -0.04, -0.42) * part_front
		front.rotation = Vector3(0.0, 0.42 * s, 0.0) * part_front
		(_side_l if s > 0.0 else _side_r).rotation = Vector3(0, 0, -3.35 * s * drop)
		(_rear_l if s > 0.0 else _rear_r).rotation = Vector3(0, -2.1 * s * doors, 0)
	_mount.position = Vector3(0, RISE * rise, 0)
	_cradle.position = GUN_AT
	_cradle.rotation = Vector3(TILT * _stage(k, 0.4, 0.9), 0, 0)
	_tube_a.position = Vector3(0, 0, RUN * _stage(k, 0.38, 0.74))
	_tube_b.position = Vector3(0, 0, RUN * _stage(k, 0.64, 0.96))
	_lamp.position = LAMP_FOLDED.lerp(LAMP_OUT, part_front)
	_lamp.rotation = Vector3.ZERO


func _pose(delta: float) -> void:
	if stunned and _last_stride > 0.0 and not dying:
		_take_pose()
	_last_stride = stride_scale
	_heat = move_toward(_heat, 0.0, delta * 1.5)
	_dig = move_toward(_dig, float(_planted), delta * 5.0)
	_brace = move_toward(_brace, float(_aiming), delta * 6.0)
	_high = move_toward(_high, float(_sights), delta * 4.0)
	_turn_left = maxf(0.0, _turn_left - delta)
	_turn = lerp_angle(_turn, _turn_to if _turn_left > 0.0 else 0.0, 1.0 - exp(-delta * (22.0 if _turn_left > 0.0 else 6.0)))
	_hull.position = Vector3.ZERO
	_hull.rotation = Vector3(0, _turn if time > 0.0 else 0.0, 0)
	var k := _open
	var spread := _stage(k, 0.1, 0.85)
	var still := idle_weight()
	var run := minf(stride_scale, 1.0)
	_fold(k)
	_breech.rotation = Vector3.ZERO
	_lid.rotation = Vector3.ZERO
	_body.position = Vector3(0, lerpf(TALL, LOW, spread), 0)
	_body.rotation = Vector3.ZERO
	var lift := 0.0
	if time > 0.0 and not dying:
		var stomp := float(_walking) * run
		var land := pow(cos(gait_phase + 1.05), 2.0) * run
		var settle := _stage(k, 0.64, 0.82) - _stage(k, 0.82, 1.0)
		_body.position.y += 0.018 * sin(time * 1.1) * still - 0.05 * settle
		_body.position.y -= 0.045 * run + (0.038 + 0.050 * stomp) * land
		_body.position.x = 0.043 * gait_wave(1.1)
		_body.rotation = Vector3(0.027 * run + 0.025 * stomp, 0, 0.052 * gait_wave(0.4))
		_hull.rotation.y += 0.045 * gait_wave(-0.5) * (1.0 - _open) * (1.0 - stomp)
		_body.position.y -= 0.10 * ease01(_dig) + 0.055 * ease01(_brace)
		_cradle.rotation.x -= 0.21 * ease01(_high)
		_cradle.rotation.x += 0.024 * run * sin(2.0 * gait_phase - 0.45)
		_look_about(still)
		_loading()
		_recoil()
		if cast_pulse > 0.0:
			lift = _cast_pose()
	for i in SHELLS:
		_shells[i].visible = i < _loaded
		if time > 0.0:
			var feed := 0.0
			if _reload >= 0.0 and i >= _loaded and not dying:
				feed = 1.0 - _stage(_reload, 0.24 + i * 0.2, 0.39 + i * 0.2)
				_shells[i].visible = _reload >= 0.24 + i * 0.2
			_shells[i].position = Vector3(0.125 * (i - 1), 0.245 + 0.23 * feed, -0.32 - 0.28 * feed)
	_lamp_mat.emission_energy_multiplier = 2.2 + 1.4 * ease01(_brace) + 1.2 * ease01(windup_blend) + (0.5 if _walking else 0.0)
	_heat_mat.emission_energy_multiplier = 0.2 + 4.0 * _heat * _heat
	_stun_lid = move_toward(_stun_lid, float(stunned), delta * 20.0)
	_wake_lid = move_toward(_wake_lid, 0.0, delta * 25.0)
	if time > 0.0:
		_lid.rotation.x = maxf(_wake_lid, lerpf(_lid.rotation.x, 0.8 + 0.2 * sin(time * 9.0), _stun_lid))
	if stunned:
		_lamp_mat.emission_energy_multiplier *= 0.6 + 0.4 * sin(time * 23.0)
	if not dying:
		_release_pose(delta)
		_pose_legs(spread + 0.14 * ease01(_dig), lift)


## The lamp looks round while it stands, and blinks.
func _look_about(still: float) -> void:
	var calm := still * (1.0 - ease01(windup_blend)) * (1.0 - ease01(_brace))
	_lamp.rotation = Vector3(0.05 * sin(time * 0.71), 0.32 * sin(time * 0.53) * absf(sin(time * 0.19)), 0) * calm
	# The lamp leads the search. The turret follows, then dips in greeting.
	var f := flourish() * calm * (1.0 - ease01(_dig))
	var u := flourish_t()
	var glance := _stage(u, 0.0, 0.19) - 1.7 * _stage(u, 0.32, 0.56) + 0.7 * _stage(u, 0.73, 0.94)
	var nod := _stage(u, 0.63, 0.77) - _stage(u, 0.77, 0.95)
	_lamp.rotation.y += 0.56 * glance * f
	_lamp.rotation.x += 0.23 * nod * f
	_hull.rotation.y += 0.24 * sin(TAU * u) * f
	_cradle.rotation.x += (0.14 * nod - 0.07 * glance) * f
	_body.position.y -= 0.044 * nod * f
	var blink := fposmod(time + 1.2, 4.7)
	_lid.rotation.x = 1.52 * (_stage(blink, 0.0, 0.07) - _stage(blink, 0.08, 0.26)) * calm
	_lid.rotation.x = maxf(_lid.rotation.x, 0.65 * nod * f)


## The tubes slam back and run out again; folded, the whole body rocks.
func _recoil() -> void:
	if attack_kick <= 0.0 and windup_blend <= 0.0:
		return
	var age := (1.0 - attack_kick) / motion.atk_follow if attack_kick > 0.0 else 9.0
	var kick := _stage(age, 0.0, 0.075) - _stage(age, 0.10, 0.37)
	var rock := _stage(age, 0.05, 0.135) - _stage(age, 0.135, 0.38)
	var wind := ease01(windup_blend)
	var lock := maxf(wind, 1.0 - _stage(age, 0.05, 0.24))
	if _turn_left > 0.0:
		_hull.rotation.y = lerp_angle(_hull.rotation.y, _turn_to, lock)
	_cradle.rotation.x = lerpf(_cradle.rotation.x, -_body.rotation.x, lock)
	_tube_a.position.z -= 0.24 * kick * _open
	_tube_b.position.z -= 0.29 * kick
	_cradle.position.z -= 0.085 * kick
	_body.position.y -= 0.06 * wind + 0.045 * rock
	_body.position.z += 0.085 * wind - lerpf(0.15, 0.075, _open) * kick
	_body.rotation.x -= lerpf(0.17, 0.075, _open) * rock
	_lid.rotation.x = maxf(_lid.rotation.x, 0.88 * kick)


## The breech swings open, three shells drop in, and it slams shut.
func _loading() -> void:
	if _reload < 0.0:
		return
	var open := ease01(_reload / 0.15) * (1.0 - ease01((_reload - 0.86) / 0.08))
	_breech.rotation.y = 1.9 * open
	_cradle.rotation.x -= 0.10 * open
	# Each round seats separately. Leave the actual shell count to the kit.
	var seat := fposmod(_reload - 0.35, 0.2)
	if _reload >= 0.35 + 0.2 * _loaded and _reload < 0.95:
		_mount.position.y -= 0.045 * (_stage(seat, 0.0, 0.04) - _stage(seat, 0.04, 0.17))
	_body.position.y -= 0.055 * (_stage(_reload, 0.87, 0.94) - _stage(_reload, 0.94, 1.0))


## Ability poses over the stance. Returns how high the feet are pulled up.
func _cast_pose() -> float:
	var t := cast_t()
	var secs := t * cast_len
	match ("C" + cast_key) if _far else cast_key:
		"Q":
			var kick := _stage(secs, 0.0, 0.065) - _stage(secs, 0.09, 0.34)
			var rock := _stage(secs, 0.05, 0.14) - _stage(secs, 0.14, 0.42)
			_tube_b.position.z -= 0.31 * kick
			_body.rotation.x -= 0.21 * rock
			_body.position.z -= 0.19 * kick
			_body.position.y -= 0.11 * rock
			_front_l.rotation.y += 0.22 * kick
			_front_r.rotation.y -= 0.22 * kick
			_lid.rotation.x = maxf(_lid.rotation.x, 1.2 * kick)
			_heat = maxf(_heat, 1.0 - t)
		"W":
			var release := _stage(t, 0.0, 0.16) - _stage(t, 0.16, 0.82)
			_body.position.y -= 0.09 * release
			_rear_l.rotation.y -= 0.23 * release
			_rear_r.rotation.y += 0.23 * release
		"E":
			var drive := _stage(t, 0.0, 0.19) - _stage(t, 0.24, 1.0)
			_body.position.y -= 0.15 * drive
			_body.position.z += 0.105 * drive
			_body.rotation.x += 0.095 * drive
			_cradle.rotation.x -= 0.095 * drive
		"R":
			var u := clampf(secs / JUMP, 0.0, 1.0)
			var up := 4.0 * u * (1.0 - u)
			var slam := _stage(secs, JUMP, JUMP + 0.075) - _stage(secs, JUMP + 0.075, JUMP + 0.32)
			_body.position.y += 1.15 * up - 0.31 * slam
			_body.rotation.x += 0.30 * (2.0 * u - 1.0) * up + 0.085 * slam
			_side_l.rotation.z -= 0.42 * slam
			_side_r.rotation.z += 0.42 * slam
			_lid.rotation.x = maxf(_lid.rotation.x, 1.46 * slam)
			return 1.15 * up + 0.22 * up * (1.0 - _stage(u, 0.54, 0.9))
		"CQ":
			var age := secs - AIM
			var aim := _stage(secs, 0.0, 0.30) - _stage(age, 0.05, 0.32)
			var kick := _stage(age, 0.0, 0.075) - _stage(age, 0.11, 0.43)
			var rock := _stage(age, 0.05, 0.14) - _stage(age, 0.14, 0.45)
			_cradle.rotation.x = lerpf(_cradle.rotation.x, -_body.rotation.x, aim)
			_body.position.y -= 0.08 * aim + 0.085 * rock
			_front_l.position.x += 0.13 * aim
			_front_r.position.x -= 0.13 * aim
			_tube_a.position.z -= 0.39 * kick
			_tube_b.position.z -= 0.41 * kick
			_cradle.position.z -= 0.18 * kick
			_body.position.z -= 0.16 * kick * (1.0 - 0.42 * ease01(_dig))
			_body.rotation.x -= 0.13 * rock
			_lid.rotation.x = maxf(_lid.rotation.x, 0.56 * aim + 0.78 * kick)
			if age >= 0.0:
				_heat = maxf(_heat, 1.0 - age / 0.45)
		"CE":
			var raise := _stage(t, 0.0, 0.24) - _stage(t, 0.55, 1.0)
			_cradle.rotation.x -= (0.26 - 0.21 * ease01(_high)) * raise
			_lamp.rotation.x -= 0.18 * raise
		"CR":
			var drive := _stage(t, 0.0, 0.2) - _stage(t, 0.22, 0.72)
			_body.position.y -= 0.13 * drive
			_side_l.rotation.z += 0.32 * drive
			_side_r.rotation.z -= 0.32 * drive
	return 0.0


## Plants the four feet and bends each leg to reach its own. `spread` is 0 for
## the tall stance and 1 for the low, wide one; `lift` pulls all four feet up.
func _pose_legs(spread: float, lift: float) -> void:
	var inv := _body.transform.affine_inverse()
	var half_step := step_length() * 0.5
	var spot_at := STAND.lerp(SPREAD, spread)
	var gait := 1.0
	if cast_pulse > 0.0 and cast_key == "R" and not _far:
		var secs := cast_t() * cast_len
		gait = 1.0 - _stage(secs, 0.0, 0.12) + _stage(secs, JUMP, JUMP + 0.22)
	# Low and wide leaves no reach for a step, so the feet come in as it walks.
	spot_at *= 1.0 - 0.18 * minf(stride_scale, 1.0) * minf(spread, 1.0)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var ahead := 1.0 if i < 2 else -1.0
		var spot := Vector3(spot_at.x * side, ANKLE, spot_at.y * ahead)
		if time > 0.0 and stride_scale > 0.0:
			var phase := gait_phase + TAU * BEAT[i]
			var support := cos(phase)
			var back := sin(phase) * (0.80 - 0.16 * support)
			spot.z -= back * half_step * gait
			var swing := pow(maxf(0.0, (0.16 - support) / 1.16), 2.5)
			spot.y += swing * gait * minf(stride_scale * 1.5, 1.0) * (foot_lift + (0.085 if _walking else 0.0))
		spot.y += lift
		if _cut_weight > 0.0:
			spot = spot.lerp(_cut_feet[i], _cut_weight)
		var target := inv * spot
		_reach(i, target)
		# Keep the knee pointing out as the boot passes under the hip.
		# Swivel about the solved leg axis so neither endpoint moves.
		if time > 0.0 and (stride_scale > 0.0 or _cut_weight * _cut_gait > 0.0):
			var axis := (target - _hips[i].position).normalized()
			# As the chassis drops, tip the guide up so a lifted ankle
			# cannot pass through it and reverse the knee in one step.
			var pole := Vector3(side, 2.4 * spread, ahead).normalized()
			var normal := pole.cross(axis)
			# Near full alignment there is no stable swivel plane. Let
			# the original reach solve take over before the normal flips.
			var weight := lerpf(ease01(stride_scale) * gait, _cut_gait, _cut_weight)
			weight *= _stage(normal.length(), 0.15, 0.6)
			var swivel := _hips[i].basis.x.signed_angle_to(normal.normalized(), axis)
			_hips[i].basis = Basis(axis, swivel * weight) * _hips[i].basis
			var chain := _body.basis * _hips[i].basis * _thighs[i].basis * _shins[i].basis
			var dir := target - _hips[i].position
			var yaw := lerp_angle(atan2(dir.x, dir.z), atan2(side, ahead), weight)
			_feet[i].basis = chain.inverse() * Basis(Vector3.UP, yaw)


## Turns the hip toward `to` (body space) and folds the leg, knee up and out,
## so the ankle lands there. The foot stays level.
func _reach(i: int, to: Vector3) -> void:
	var d := to - _hips[i].position
	var out := Vector2(d.x, d.z).length()
	var l := clampf(sqrt(out * out + d.y * d.y), absf(THIGH - SHIN) + 0.05, (THIGH + SHIN) * 0.995)
	var down := atan2(-d.y, out)
	# A turn about X tips +Z down when it is positive.
	var bend := acos(clampf((THIGH * THIGH + l * l - SHIN * SHIN) / (2.0 * THIGH * l), -1.0, 1.0))
	var knee := acos(clampf((THIGH * THIGH + SHIN * SHIN - l * l) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	_hips[i].rotation = Vector3(0, atan2(d.x, d.z), 0)
	_thighs[i].rotation = Vector3(down - bend, 0, 0)
	_shins[i].rotation = Vector3(PI - knee, 0, 0)
	var turned := _body.basis * _hips[i].basis * _thighs[i].basis * _shins[i].basis
	_feet[i].basis = turned.inverse() * Basis(Vector3.UP, atan2(d.x, d.z))


## Folded, the plates shut tight, the legs give and the lamp's lid closes.
## Unfolded, the barrel drops to the floor first and the body follows.
func _death_pose(d: float) -> void:
	var spread := _stage(_open, 0.1, 0.85)
	var slump := _stage(d, 0.04, 0.19) - _stage(d, 0.20, 0.32)
	var give := _stage(d, lerpf(0.15, 0.29, spread), 0.56)
	var bounce := _stage(d, 0.56, 0.61) - _stage(d, 0.61, 0.72)
	_fold(_open)
	_hull.rotation = Vector3.ZERO
	_body.position = Vector3(0, lerpf(lerpf(TALL, LOW, spread), 0.30, give) + 0.055 * bounce - 0.09 * slump * (1.0 - spread), 0)
	_body.rotation = Vector3(0.16 * give * (1.0 - spread), 0, 0.09 * give * death_side)
	# Keep the muzzle on the floor as the axle follows it down.
	var fall := _stage(d, 0.02, 0.25) - 0.10 * (_stage(d, 0.25, 0.29) - _stage(d, 0.29, 0.36))
	var floor_angle := asin(clampf((_body.position.y + GUN_AT.y + _mount.position.y - 0.13) / (MUZZLE.z + _tube_a.position.z + _tube_b.position.z), 0.0, 1.0))
	_cradle.rotation.x = lerpf(_cradle.rotation.x, floor_angle, fall * spread)
	_tube_b.position.z -= 0.28 * _stage(d, 0.02, 0.21) * (1.0 - spread)
	_lamp.rotation.x = 0.33 * _stage(d, 0.37, 0.73)
	_lid.rotation.x = 1.60 * _stage(d, 0.65, 0.92)
	_cut_age = d * DEATH_TIME
	_release_pose(0.0)
	_pose_legs(lerpf(spread, 1.05, give), 0.0)
