extends ChampionModel
## Wingman, Warden / Marksman (Corsa): a racing pilot in a stubby one-seat
## fighter that hovers at chest height. Cream hull with a burnt-orange nose,
## a checkered band and the number 2 on both wings and the tail; two engine
## pods at the back, one gun under each wing, two hover vents below. He sits
## half out of the cockpit in a sealed orange helmet with a black visor and a
## long cream scarf, right hand on the stick, left hand on the throttle.
## Idle: hovers, dips a wing now and then and taps his helmet. Fly: nose down,
## engines lit, banking gently, scarf streaming. Attack: the guns take turns,
## each one kicking back. Q Marker Burst fires both guns in one long burst;
## W Foil Cloud is a barrel roll; E Form Up banks in hard and settles level;
## R Scramble pulls up into a full loop and dives out of it. Cover Fire snaps
## the nose at the attacker. Death: the engines cough out, the nose drops and
## the ship slides to a stop on its belly with one wing on the floor.

const HOVER := 1.0
## Lengths of the pilot's arms, shoulder to elbow and elbow to wrist.
const UPPER := 0.235
const FORE := 0.215
## How far the wrist sits from the middle of what the hand holds.
const PALM := 0.062
const GLOW := Color(1.0, 0.6, 0.24)

var _ship: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _gun_l: Node3D
var _gun_r: Node3D
var _engine_l: Node3D
var _engine_r: Node3D
var _chest: Node3D
var _upper_l: Node3D
var _fore_l: Node3D
var _palm_l: Node3D
var _upper_r: Node3D
var _fore_r: Node3D
var _palm_r: Node3D
var _stick: Node3D
var _throttle: Node3D
var _scarf_a: Node3D
var _scarf_b: Node3D
var _antenna: Node3D
var _jet_mat: StandardMaterial3D
var _hover_mat: StandardMaterial3D
## Which gun fires the next basic attack: 0 the right one, 1 the left.
var _next_gun := 0
var _fired := 0
## Cover Fire: the way the nose snaps (radians, model space) and how much of
## the snap is left.
var _snap_yaw := 0.0
var _snap := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	_jet_mat = DarkRelay.glow_mat(GLOW, 1.6)
	_hover_mat = DarkRelay.glow_mat(Color(1.0, 0.78, 0.5), 1.2)
	_ship = pivot(Vector3(0, HOVER, 0))
	motion_body = _ship
	motion_style({
		"breath_rate": 1.9, "breath": 1.7, "sway_rate": 1.15, "sway": 2.2,
		"fidget": "dip", "fidget_every": 7.4, "fidget_len": 1.7,
		"bounce": 0.0, "hip_roll": 0.35, "swagger": 1.1, "nod": 0.0, "crouch": 0.3, "tilt": 0.25,
		"atk_lean": 0.0, "atk_recoil": 0.0, "atk_follow": 4.4,
		"cast_snap": 2.9, "cast_accent": "snap", "cast_amp": 0.0,
	})
	var orange := paint2()
	# Hull, nose, tail fin, cockpit rim, seat back and the two hover vents.
	part(sphere(0.4, 16), mat_hull, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3(1, 0.88, 2.3), _ship)
	part(sphere(0.24, 14), orange, Vector3(0, -0.05, 0.92), Vector3.ZERO, Vector3.ONE, _ship)
	part(box(0.05, 0.42, 0.42), orange, Vector3(0, 0.33, -0.84), Vector3(-20, 0, 0), Vector3.ONE, _ship)
	part(torus(0.26, 0.34, 20), mat_trim, Vector3(0, 0.33, -0.1), Vector3.ZERO, Vector3(0.96, 1, 1.25), _ship)
	part(box(0.36, 0.42, 0.08), mat_trim, Vector3(0, 0.46, -0.44), Vector3(-10, 0, 0), Vector3.ONE, _ship)
	for z in [0.24, -0.44]:
		part(cyl(0.09, 0.09, 0.03, 12), _hover_mat, Vector3(0, -0.42, z), Vector3.ZERO, Vector3.ONE, _ship)
	for s in [1.0, -1.0]:
		var wing := pivot(Vector3(0.3 * s, -0.08, -0.08), _ship)
		part(box(0.76, 0.06, 0.5), mat_hull, Vector3(0.38 * s, -0.05, 0), Vector3(0, 12 * s, -7 * s), Vector3.ONE, wing)
		part(sphere(0.05, 8), mat_team, Vector3(0.76 * s, -0.09, 0.08), Vector3.ZERO, Vector3.ONE, wing)
		var gun := pivot(Vector3(0.26 * s, -0.12, 0.1), wing)
		part(cyl(0.05, 0.05, 0.42, 10), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, gun)
		part(cyl(0.028, 0.028, 0.45, 8), mat_trim, Vector3(0, 0, 0.42), Vector3(90, 0, 0), Vector3.ONE, gun)
		var engine := pivot(Vector3(0.36 * s, 0.03, -0.66), _ship)
		part(cyl(0.17, 0.14, 0.62, 14), orange, Vector3(0, 0, -0.05), Vector3(90, 0, 0), Vector3.ONE, engine)
		part(cyl(0.1, 0.1, 0.03, 14), _jet_mat, Vector3(0, 0, -0.37), Vector3(90, 0, 0), Vector3.ONE, engine)
		if s > 0.0:
			_wing_l = wing
			_gun_l = gun
			_engine_l = engine
		else:
			_wing_r = wing
			_gun_r = gun
			_engine_r = engine
	# The pilot, from the cockpit rim up.
	_chest = pivot(Vector3(0, 0.26, -0.12), _ship)
	part(box(0.36, 0.34, 0.24), orange, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3.ONE, _chest)
	head = pivot(Vector3(0, 0.41, 0.01), _chest)
	part(sphere(0.17, 14), orange, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3.ONE, head)
	for s in [1.0, -1.0]:
		var upper := pivot(Vector3(0.205 * s, 0.235, 0), _chest)
		part(box(0.12, UPPER, 0.12), orange, Vector3(0, -UPPER * 0.5, 0), Vector3.ZERO, Vector3.ONE, upper)
		var fore := pivot(Vector3(0, -UPPER, 0), upper)
		part(box(0.1, FORE, 0.1), orange, Vector3(0, -FORE * 0.5, 0), Vector3.ZERO, Vector3.ONE, fore)
		var palm := pivot(Vector3(0, -FORE - PALM, 0), fore)
		part(sphere(0.05, 8), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, palm)
		if s > 0.0:
			_upper_l = upper
			_fore_l = fore
			_palm_l = palm
		else:
			_upper_r = upper
			_fore_r = fore
			_palm_r = palm
	_stick = pivot(Vector3(-0.03, 0.27, 0.1), _ship)
	_throttle = pivot(Vector3(0.225, 0.29, 0.1), _ship)
	_scarf_a = pivot(Vector3(0.045, 0.34, -0.12), _chest)
	_scarf_b = pivot(Vector3(-0.05, 0.31, -0.12), _chest)
	_antenna = pivot(Vector3(0.17, 0.27, -0.58), _ship)


func on_attack() -> void:
	super.on_attack()
	_fired = _next_gun
	_next_gun = 1 - _next_gun


## Cover Fire: snap the nose toward `yaw` (radians from where he faces) and
## kick one gun.
func cover_fire(yaw: float) -> void:
	if dying:
		return
	_snap_yaw = clampf(wrapf(yaw, -PI, PI), -1.5, 1.5)
	_snap = 1.0
	_fired = _next_gun
	_next_gun = 1 - _next_gun


func on_revive() -> void:
	super.on_revive()
	_snap = 0.0


var _airflow := 0.0
var _flare := 0.0

# A second cast can replace the first one in midair. Blend only on that
# edge, leaving uninterrupted rolls and loops free to turn a full circle.
var _last_pulse := 0.0
var _last_key := ""
var _from_chest := Vector3.ZERO
var _from_head := Vector3.ZERO
var _from_pose := Transform3D.IDENTITY
var _blend_until := 0.0


func _pose(delta: float) -> void:
	if dying:
		if death_t == 0.0:
			_wreck_start = _ship.transform
			_pilot_start = _chest.rotation
			_look_start = head.rotation
		return
	_snap = move_toward(_snap, 0.0, delta * 1.95)
	var run := minf(move_blend, 1.0)
	# Keep the airframe moving a little longer than the controls. A stop
	# leaves lift in the wings for a brief flare before the vents take over.
	if delta == 0.0:
		_airflow = run
		_flare = 0.0
		_last_pulse = 0.0
		_blend_until = 0.0
	if _last_pulse > 0.0 and (cast_key != _last_key or cast_pulse > _last_pulse or (cast_pulse == 0.0 and _last_pulse > 0.15)):
		_from_pose = _ship.transform
		_from_chest = _chest.rotation
		_from_head = head.rotation
		_blend_until = time + 0.13
	_last_key = cast_key
	_last_pulse = cast_pulse
	_airflow = lerpf(_airflow, run, 1.0 - exp(-delta * 7.0))
	_flare = lerpf(_flare, maxf(0.0, _airflow - run), 1.0 - exp(-delta * 18.0))
	var still := idle_weight()
	var bank := sin(time * 1.7) * run
	var fw := flourish()
	# Everything starts from rest, then the layers add up.
	_ship.position = Vector3(0, HOVER + 0.035 * sin(time * 1.9), 0)
	_ship.rotation = Vector3(0.2 * run, 0, 0.09 * bank)
	_ship.scale = Vector3.ONE
	_chest.rotation = Vector3(-0.1 * run, 0, -0.05 * bank)
	head.rotation = Vector3(-0.09 * run, 0.42 * sin(time * 0.62) * still * (1.0 - fw), -0.06 * bank)
	var stick := Vector2(0.16 * run, 0.24 * bank + 0.05 * sin(time * 1.15) * still)
	var throttle := 0.3 * run
	var flex := 0.03 * sin(time * 1.9) * still - 0.05 * run
	var trail := run
	var tap := 0.0
	var kick_l := 0.0
	var kick_r := 0.0
	var gimbal := Vector2.ZERO
	var jet := 1.5 + 1.3 * run

	if time > 0.0:
		# The pilot looks into a turn. The wing goes down before the nose
		# comes across, and the scarf and engine nozzles follow last.
		var steer := sin(time * 2.45 + 0.6) * _airflow
		bank = sin(time * 2.45) * _airflow
		var turn := sin(time * 2.45 - 0.55) * _airflow
		var ft := flourish_t()
		var glance := ease01((ft - 0.34) / 0.22) * (1.0 - ease01((ft - 0.7) / 0.25)) * ease01(fw * 2.0)
		tap = ease01((ft - 0.02) / 0.2) * (1.0 - ease01((ft - 0.31) / 0.17)) * ease01(fw * 2.0)
		var dip := 0.24 * glance - 0.1 * tap
		_ship.rotation = Vector3(0.21 * run - 0.4 * _flare + 0.012 * sin(time * 1.9), -0.15 * turn, 0.31 * bank + dip)
		_ship.position += Vector3(-0.1 * turn, 0.13 * _flare - 0.045 * run, 0.12 * _airflow)
		_chest.rotation = Vector3(0.12 * run + 0.26 * _flare + 0.04 * sin(time * 1.9 - 0.4), 0.32 * glance, -0.13 * bank - 0.09 * glance)
		head.rotation += Vector3(-0.16 * run - 0.13 * glance, 1.12 * glance - 0.32 * steer, -0.1 * bank - 0.16 * tap)
		stick = Vector2(0.18 * run - 0.52 * _flare, 0.54 * steer + dip)
		gimbal = Vector2(0.13 * turn, -0.12 * _airflow + 0.31 * _flare)
		trail = _airflow
		jet += 1.6 * run

		# Take up the slack, fire straight back, then let the loaded wing
		# rise. At 4.4/s the peak recoil is about 0.09 s after the shot.
		var release := 1.0 - attack_kick
		var kick := ease01(release / 0.38) * ease01(attack_kick / 0.62)
		var aim := maxf(windup_blend, ease01(attack_kick / 0.54))
		var pull := windup_blend * (1.0 - ease01(attack_kick * 2.0))
		var side := 1.0 if _fired == 1 else -1.0
		_ship.rotation *= 1.0 - aim
		_ship.position.z += 0.08 * pull - 0.16 * kick
		_ship.rotation += Vector3(-0.085, -0.065 * side, 0.14 * side) * kick
		_chest.rotation.x += 0.19 * pull - 0.13 * kick
		head.rotation *= 1.0 - aim
		head.rotation.x += 0.1 * pull + 0.14 * kick
		stick.y *= 1.0 - aim
		# Cover Fire: eyes first, bank, snap onto the line, drift home.
		if _snap > 0.0:
			var u := 1.0 - _snap
			var look := ease01(u / 0.11) * ease01(_snap / 0.36)
			var snap := ease01((u - 0.05) / 0.19) * ease01(_snap / 0.6)
			var tuck := ease01(u / 0.16) * ease01(_snap / 0.76)
			var pop := ease01((u - 0.22) / 0.17) * ease01(_snap / 0.61)
			_ship.rotation.y += _snap_yaw * snap
			_ship.rotation.z -= 0.53 * _snap_yaw * tuck
			_ship.rotation.x -= 0.09 * pop
			_ship.position -= _ship.basis.z * 0.15 * pop
			head.rotation.y = lerpf(head.rotation.y, _snap_yaw * (0.92 - 0.84 * snap), look)
			_chest.rotation.y += _snap_yaw * 0.21 * (look - snap)
			stick.y -= 0.46 * _snap_yaw * tuck
			kick = maxf(kick, pop)
		if _fired == 1:
			kick_l = kick
		else:
			kick_r = kick
	if cast_pulse > 0.0:
		var t := cast_t()
		var env := cast_env()
		match cast_key:
			"Q":
				# The guns cycle together against a sustained shove.
				var on := ease01(t / 0.13) * (1.0 - ease01((t - 0.65) / 0.33))
				var chatter := 0.5 - 0.5 * cos(t * TAU * 6.0)
				var brace := ease01(t / 0.07) * env
				_ship.rotation *= 1.0 - brace
				_ship.position.z -= (0.28 + 0.035 * chatter) * on
				_ship.position.y -= 0.08 * on
				_chest.rotation.x += 0.33 * brace - 0.075 * chatter * on
				head.rotation = head.rotation.lerp(Vector3(0.06, 0, 0), brace)
				kick_l = maxf(kick_l, (0.42 + 0.58 * chatter) * on)
				kick_r = maxf(kick_r, (0.42 + 0.58 * chatter) * on)
				flex += (0.12 + 0.045 * chatter) * on
				stick.y *= 1.0 - brace
				throttle += 0.4 * on
				jet += 2.0 * on
			"W":
				# Roll about a line just above the cockpit. Duck before
				# going inverted and catch the far wing on the way out.
				var spin := ease01(t / 0.89)
				var lift := sin(PI * spin)
				var tuck := ease01(t / 0.19) * ease01((1.0 - t) / 0.37)
				var check := sin(PI * ease01((t - 0.79) / 0.21))
				_ship.rotation.z -= TAU * spin + 0.11 * check
				_ship.position.x -= 0.23 * sin(TAU * spin)
				_ship.position.y += 0.43 * lift
				_ship.rotation.x *= 1.0 - tuck
				stick.y -= 0.7 * tuck
				_chest.rotation += Vector3(0.4, 0, 0.26) * tuck
				head.rotation.x += 0.35 * tuck
				flex -= 0.14 * lift
				trail += 0.7 * lift
				jet += 1.6 * tuck
			"E":
				# Roll first, then swing in and brake on the opposite wing.
				var lean_in := ease01(t / 0.17) * (1.0 - ease01((t - 0.31) / 0.39))
				var sweep := ease01((t - 0.08) / 0.23) * ease01((1.0 - t) / 0.55)
				var settle := sin(PI * ease01((t - 0.56) / 0.43))
				_ship.rotation.z += 1.09 * lean_in - 0.24 * settle
				_ship.rotation.y -= 0.44 * sweep
				_ship.rotation.x += 0.14 * lean_in - 0.12 * settle
				_ship.position += Vector3(-0.31 * sweep, 0.2 * lean_in, 0.16 * sweep)
				_chest.rotation.z -= 0.37 * lean_in
				head.rotation.z -= 0.32 * lean_in
				head.rotation.y -= 0.48 * lean_in
				stick += Vector2(-0.25, 0.6) * lean_in
				gimbal.x += 0.22 * sweep
				throttle += 0.5 * lean_in
				trail += 0.8 * sweep
				jet += 3.0 * lean_in
			"R":
				# Pull tight, hang briefly at the crown, then accelerate
				# down the far side. Keep the arc over the selection ring.
				var u := clampf(t / 0.91, 0.0, 1.0)
				var loop := u - 0.24 * sin(TAU * 2.0 * u) / (2.0 * TAU)
				var g := sin(PI * u)
				var brake := sin(PI * ease01((t - 0.8) / 0.2))
				_ship.rotation.x = _ship.rotation.x * (1.0 - g) - TAU * loop - 0.14 * brake
				_ship.position += Vector3(0, 0.43 * (1.0 - cos(TAU * loop)), 0.4 * sin(TAU * loop))
				_chest.rotation.x -= 0.2 * g
				head.rotation.x -= 0.42 * sin(TAU * u) * g
				stick.x -= 0.5 * g
				throttle += 0.6 * g
				gimbal.y -= 0.25 * g
				flex += 0.2 * g
				trail += g
				jet += 3.5 * g
	if time < _blend_until:
		var carry := ease01((_blend_until - time) / 0.13)
		_ship.transform = _ship.transform.interpolate_with(_from_pose, carry)
		_chest.rotation = _chest.rotation.lerp(_from_chest, carry)
		head.rotation = head.rotation.lerp(_from_head, carry)
	if stunned:
		# The controls go slack: a loose wobble, head lolling.
		_ship.rotation += Vector3(0.1 + 0.05 * sin(time * 5.0), 0, 0.16 * sin(time * 6.3))
		head.rotation += Vector3(0.3, 0, 0.2 * sin(time * 5.1))
		jet *= 0.4
	_wing_l.rotation = Vector3(-0.08 * stick.y, 0, flex)
	_wing_r.rotation = Vector3(0.08 * stick.y, 0, -flex)
	_gun_l.position.z = 0.1 - 0.16 * kick_l
	_gun_r.position.z = 0.1 - 0.16 * kick_r
	_gun_l.rotation = Vector3(0, 0, -flex)
	_gun_r.rotation = Vector3(0, 0, flex)
	_engine_l.rotation = Vector3(gimbal.y, gimbal.x, 0)
	_engine_r.rotation = Vector3(gimbal.y, gimbal.x, 0)
	_stick.rotation = Vector3(stick.x, 0, -stick.y * 0.6)
	_throttle.rotation = Vector3(-0.35 + throttle, 0, 0)
	_antenna.rotation = Vector3(-0.35 * trail + 0.06 * sin(time * 3.7), 0, 0.12 * bank)
	_scarf(trail)
	_tap = tap
	_hands(tap)
	_jet_mat.emission_energy_multiplier = jet
	_hover_mat.emission_energy_multiplier = 1.2 + 0.25 * sin(time * 3.8) + 0.5 * run


## The two scarf tails: they hang and stir at rest and stream out as he flies.
func _scarf(trail: float) -> void:
	var flap := 0.05
	var beat := 3.0
	var lift := 0.31 * minf(trail, 1.3)
	_scarf_a.rotation = Vector3(lift + flap * sin(time * beat), 0.14 * sin(time * beat * 0.7), 0.1 * sin(time * 1.3))
	_scarf_b.rotation = Vector3(lift * 0.8 + flap * sin(time * beat + 1.4), 0.16 * sin(time * beat * 0.7 + 2.0), -0.1 * sin(time * 1.5))
	if time > 0.0:
		var ripple := 0.085 * minf(trail, 1.4)
		_scarf_a.rotation.x += ripple * sin(time * 10.0)
		_scarf_b.rotation.x += ripple * sin(time * 10.0 - 1.1)
		_scarf_a.rotation.y -= 0.42 * sin(_ship.rotation.z) * (1.0 - cast_env())
		_scarf_b.rotation.y -= 0.31 * sin(_ship.rotation.z) * (1.0 - cast_env())


## Both hands onto the controls, wherever the ship and his shoulders are. With
## `tap` the left hand leaves the throttle and touches the helmet.
func _hands(tap: float) -> void:
	_grip(_upper_r, _fore_r, _palm_r, _stick.transform * Vector3(0, 0.135, 0), _stick.basis.y, Vector3(-1.0, -0.25, -0.75))
	var at := _throttle.transform * Vector3(0, 0.1, 0)
	var rod := _throttle.basis.y
	if tap > 0.0:
		var brow := _chest.transform * Vector3(0.235, 0.53, 0.115)
		at = at.lerp(brow, tap) + Vector3(0.1, 0.0, 0.05) * sin(PI * tap)
		rod = rod.slerp(Vector3(-0.55, 0.45, 0.7).normalized(), tap)
	_grip(_upper_l, _fore_l, _palm_l, at, rod, Vector3(1.0, -0.35, -0.7))


## Bends one arm so its fist closes round a rod at `at` running along `rod`
## (both in the ship's space), the elbow pushed out toward `pole`.
func _grip(upper: Node3D, fore: Node3D, palm: Node3D, at: Vector3, rod: Vector3, pole: Vector3) -> void:
	var s := _chest.transform * upper.position
	rod = rod.normalized()
	# The wrist comes to the rod from the elbow's side.
	var elbow := s + pole.normalized() * UPPER
	var back := elbow - at
	back = (back - rod * back.dot(rod)).normalized()
	var wrist := at + back * PALM
	var d := wrist - s
	var reach := clampf(d.length(), 0.06, UPPER + FORE - 0.002)
	var dir := d.normalized()
	var along := (UPPER * UPPER - FORE * FORE + reach * reach) / (2.0 * reach)
	var out := (pole - dir * pole.dot(dir)).normalized()
	elbow = s + dir * along + out * sqrt(maxf(UPPER * UPPER - along * along, 0.0))
	var hinge := dir.cross(out).normalized()
	var chest_inv := _chest.basis.inverse()
	var a := _limb(elbow - s, hinge)
	var f := _limb(wrist - elbow, hinge)
	upper.basis = chest_inv * a
	fore.basis = a.inverse() * f
	palm.basis = f.inverse() * Basis(back.cross(rod).normalized(), back, rod)
	palm.position = f.inverse() * (at - elbow)


## Axes of an arm bone that hangs along `down`, hinged round `hinge`.
static func _limb(down: Vector3, hinge: Vector3) -> Basis:
	var y := -down.normalized()
	return Basis(hinge, y, hinge.cross(y))


# The shared death pose runs after _pose. Keep the last flight attitude
# through the first cough, including a roll cut short by a hit.
var _wreck_start := Transform3D.IDENTITY
var _pilot_start := Vector3.ZERO
var _look_start := Vector3.ZERO
var _tap := 0.0


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var recover := ease01(d / 0.21)
	var cough := sin(PI * ease01(d / 0.14)) - 0.52 * sin(PI * ease01((d - 0.12) / 0.1))
	var drop := clampf((d - 0.16) / 0.28, 0.0, 1.0)
	var strike := ease01((d - 0.42) / 0.07)
	var skid := 1.0 - pow(1.0 - clampf((d - 0.43) / 0.45, 0.0, 1.0), 2.0)
	var bounce := sin(PI * ease01((d - 0.44) / 0.19))
	var tip := ease01((d - 0.53) / 0.18)
	var rock := sin(PI * ease01((d - 0.7) / 0.15))
	var slump := ease01((d - 0.58) / 0.28)
	var pitch := 0.36 * ease01((d - 0.12) / 0.26) * (1.0 - strike) - 0.11 * bounce
	var bank := 0.32 * drop * (1.0 - strike) + 0.24 * tip - 0.06 * rock
	# Meet the ground nose first, flatten onto the vents, then drag a tip.
	var height := lerpf(HOVER, 0.45, drop * drop) + 0.15 * pitch + 0.1 * bounce
	var at := Vector3(0.15 * death_side * skid, height, 0.1 * drop + 0.42 * skid)
	var turn := Vector3(pitch, 0.46 * death_side * skid, bank * death_side)
	# Unwind the last attitude toward level, two fixed ends, and lay the crash
	# over it. Chasing the moving pose would switch to the shorter way round.
	_ship.basis = Basis.from_euler(turn) * _wreck_start.basis.slerp(Basis.IDENTITY, recover)
	_ship.position = _wreck_start.origin.lerp(at, recover)
	_ship.position.y += 0.07 * cough
	_ship.rotate_object_local(Vector3.RIGHT, -0.095 * cough)
	_wing_l.rotation = Vector3(0, 0, 0.14 * bounce - 0.035 * tip)
	_wing_r.rotation = -_wing_l.rotation
	_gun_l.rotation = -_wing_l.rotation
	_gun_r.rotation = -_wing_r.rotation
	_gun_l.position.z = 0.1
	_gun_r.position.z = 0.1
	_engine_l.rotation = Vector3(0.22 * cough + 0.08 * strike, 0, 0)
	_engine_r.rotation = Vector3(-0.16 * cough + 0.08 * strike, 0, 0)
	_chest.rotation = _pilot_start.lerp(Vector3(0.19 * drop + 0.35 * strike - 0.32 * bounce + 0.16 * slump, 0, 0.2 * death_side * slump), recover)
	head.rotation = _look_start.lerp(Vector3(0.29 * strike - 0.36 * bounce + 0.25 * slump, 0.38 * death_side * slump, 0.14 * slump), recover)
	_antenna.rotation = Vector3(-0.24 * drop + 0.35 * strike + 0.37 * bounce - 0.19 * rock, 0, 0.24 * bounce)
	_stick.rotation = Vector3(0.32 * strike, 0, 0.16 * death_side * slump)
	_throttle.rotation.x = -0.35 - 0.2 * drop
	_scarf_a.rotation = Vector3(0.42 * drop - 0.65 * strike + 0.32 * bounce, 0.17 * tip, 0)
	_scarf_b.rotation = Vector3(0.32 * drop - 0.59 * strike + 0.25 * rock, -0.14 * tip, 0)
	_hands(_tap * (1.0 - recover))
	_jet_mat.emission_energy_multiplier = (1.5 + 3.4 * absf(cough)) * (1.0 - drop)
	_hover_mat.emission_energy_multiplier = 1.2 * (1.0 - drop)
