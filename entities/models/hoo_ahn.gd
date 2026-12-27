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
	foot_lift = 0.13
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
		"cast_snap": 2.2, "cast_accent": "recoil", "cast_amp": 0.2,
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
	on_attack()


func on_attack() -> void:
	super.on_attack()
	_heat = 1.0


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	_far = _open > 0.5
	if _far and cast_key == "Q":
		cast_len = AIM + 0.45
	elif not _far and cast_key == "R":
		cast_len = JUMP + 0.35


func on_revive() -> void:
	super.on_revive()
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


## Where stage `a` to `b` of the change stands at `k`.
static func _stage(k: float, a: float, b: float) -> float:
	return ease01((k - a) / (b - a))


## Folds (0) or unfolds (1) the whole gun. Plates first, then the gun rises,
## then the barrel runs out; the legs spread all the while.
func _fold(k: float) -> void:
	var part_front := _stage(k, 0.0, 0.45)
	var drop := _stage(k, 0.08, 0.62)
	var doors := _stage(k, 0.05, 0.5)
	var rise := _stage(k, 0.3, 0.72)
	for s: float in [1.0, -1.0]:
		var side := Vector3(s, 1, 1)
		var front: Node3D = _front_l if s > 0.0 else _front_r
		front.position = PLATE_AT * side + Vector3(0.33 * s, -0.04, -0.42) * part_front
		front.rotation = Vector3(0.0, 0.42 * s, 0.0) * part_front
		(_side_l if s > 0.0 else _side_r).rotation = Vector3(0, 0, -3.35 * s * drop)
		(_rear_l if s > 0.0 else _rear_r).rotation = Vector3(0, -2.1 * s * doors, 0)
	_mount.position = Vector3(0, RISE * rise, 0)
	_cradle.position = GUN_AT
	_cradle.rotation = Vector3(TILT * _stage(k, 0.4, 0.9), 0, 0)
	_tube_a.position = Vector3(0, 0, RUN * _stage(k, 0.45, 0.8))
	_tube_b.position = Vector3(0, 0, RUN * _stage(k, 0.62, 1.0))
	_lamp.position = LAMP_FOLDED.lerp(LAMP_OUT, part_front)
	_lamp.rotation = Vector3.ZERO


func _pose(delta: float) -> void:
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
		var land := gait_wave(-0.25)
		_body.position.y += -0.03 * run - 0.02 * land * land + 0.008 * sin(time * 1.1) * still
		_body.rotation = Vector3(0.03 * run, 0.0, 0.03 * gait_wave(0.4))
		_body.position.y -= 0.07 * ease01(_dig) + 0.05 * ease01(_brace)
		_cradle.rotation.x -= 0.16 * ease01(_high)
		_look_about(still)
		_recoil()
		_loading()
		if cast_pulse > 0.0:
			lift = _cast_pose()
	for i in SHELLS:
		_shells[i].visible = i < _loaded
	_lamp_mat.emission_energy_multiplier = 2.2 + 1.4 * ease01(_brace) + 1.2 * ease01(windup_blend) + (0.5 if _walking else 0.0)
	_heat_mat.emission_energy_multiplier = 0.2 + 4.0 * _heat * _heat
	if stunned:
		_lid.rotation.x = 0.8 + 0.2 * sin(time * 9.0)
		_lamp_mat.emission_energy_multiplier *= 0.6 + 0.4 * sin(time * 23.0)
	_pose_legs(spread + 0.06 * ease01(_dig), lift)


## The lamp looks round while it stands, and blinks.
func _look_about(still: float) -> void:
	var calm := still * (1.0 - ease01(windup_blend)) * (1.0 - ease01(_brace))
	_lamp.rotation = Vector3(0.05 * sin(time * 0.71), 0.32 * sin(time * 0.53) * absf(sin(time * 0.19)), 0) * calm
	var blink := fposmod(time, 4.7)
	if blink < 0.22:
		_lid.rotation.x = 1.5 * sin(PI * blink / 0.22) * calm


## The tubes slam back and run out again; folded, the whole body rocks.
func _recoil() -> void:
	if attack_kick <= 0.0 and windup_blend <= 0.0:
		return
	var age := (1.0 - attack_kick) / motion.atk_follow if attack_kick > 0.0 else 9.0
	var kick := ease01(age / 0.05) * (1.0 - ease01((age - 0.08) / 0.26)) if attack_kick > 0.0 else 0.0
	var tank := 1.0 - _open
	_tube_a.position.z -= 0.20 * kick * _open
	_tube_b.position.z -= 0.26 * kick
	_body.position.z -= (0.13 * tank + 0.07 * _open) * kick - 0.10 * tank * ease01(windup_blend) * (1.0 - kick)
	_body.rotation.x += (0.10 * windup_blend * (1.0 - kick) - 0.13 * kick) * tank - 0.05 * kick * _open


## The breech swings open, three shells drop in, and it slams shut.
func _loading() -> void:
	if _reload < 0.0:
		return
	var open := ease01(_reload / 0.15) * (1.0 - ease01((_reload - 0.86) / 0.08))
	_breech.rotation.y = 1.9 * open
	_cradle.rotation.x -= 0.10 * open
	_loaded = clampi(int(floorf((_reload - 0.2) / 0.2)), 0, SHELLS)


## Ability poses over the stance. Returns how high the feet are pulled up.
func _cast_pose() -> float:
	var t := cast_t()
	var secs := t * cast_len
	match ("C" + cast_key) if _far else cast_key:
		"Q":
			var kick := ease01(t / 0.12) * (1.0 - ease01((t - 0.2) / 0.6))
			_tube_b.position.z -= 0.24 * kick
			_body.rotation.x -= 0.16 * kick
			_body.position.z -= 0.16 * kick
			_heat = maxf(_heat, 1.0 - t)
		"E":
			_body.position.y -= 0.10 * sin(PI * clampf(t / 0.5, 0.0, 1.0))
		"R":
			# In the air until the slam.
			var u := clampf(secs / JUMP, 0.0, 1.0)
			var up := 4.0 * u * (1.0 - u)
			var slam := sin(PI * clampf((secs - JUMP) / 0.3, 0.0, 1.0))
			_body.position.y += 1.15 * up - 0.24 * slam
			_body.rotation.x += 0.08 * up
			return 1.15 * up
		"CQ":
			# Last Call: it holds still while it aims, then the barrel slams back.
			var kick := ease01((secs - AIM) / 0.05) * (1.0 - ease01((secs - AIM - 0.08) / 0.3))
			_tube_a.position.z -= 0.28 * kick
			_tube_b.position.z -= 0.32 * kick
			_body.position.z -= 0.12 * kick
			_body.rotation.x -= 0.07 * kick
			if secs >= AIM:
				_heat = maxf(_heat, 1.0 - (secs - AIM) / 0.45)
		"CR":
			_body.position.y -= 0.08 * cast_env()
	return 0.0


## Plants the four feet and bends each leg to reach its own. `spread` is 0 for
## the tall stance and 1 for the low, wide one; `lift` pulls all four feet up.
func _pose_legs(spread: float, lift: float) -> void:
	var inv := _body.transform.affine_inverse()
	var half_step := step_length() * 0.5
	var spot_at := STAND.lerp(SPREAD, spread)
	# Low and wide leaves no reach for a step, so the feet come in as it walks.
	spot_at *= 1.0 - 0.18 * minf(stride_scale, 1.0) * minf(spread, 1.0)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var ahead := 1.0 if i < 2 else -1.0
		var spot := Vector3(spot_at.x * side, ANKLE, spot_at.y * ahead)
		if time > 0.0 and stride_scale > 0.0:
			var phase: float = gait_phase + TAU * BEAT[i]
			var support := cos(phase)
			spot.z -= sin(phase) * (0.80 - 0.16 * support) * half_step
			spot.y += pow((1.0 - support) * 0.5, 3.0) * minf(1.0, stride_scale * 1.5) * foot_lift
		spot.y += lift
		_reach(i, inv * spot)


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
	var give := ease01(d / 0.45)
	var thud := sin(PI * clampf((d - 0.42) / 0.16, 0.0, 1.0))
	var spread := _stage(_open, 0.1, 0.85)
	_fold(_open)
	_body.position = Vector3(0, lerpf(lerpf(TALL, LOW, spread), 0.30, give) + 0.03 * thud, 0)
	_body.rotation = Vector3(0.10 * give * (1.0 - _open), 0, 0.07 * give * death_side)
	_cradle.rotation.x = lerpf(_cradle.rotation.x, 0.24, ease01(d / 0.28) * _open)
	_lid.rotation.x = 1.6 * ease01((d - 0.45) / 0.3)
	_pose_legs(lerpf(spread, 1.05, give), 0.0)
