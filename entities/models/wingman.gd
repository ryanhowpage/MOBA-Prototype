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
## Portrait framing (tools/champion_portraits): the whole fighter.
var portrait_span := 2.3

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
		"fidget": "tilt", "fidget_every": 7.4, "fidget_len": 1.7,
		"bounce": 0.0, "hip_roll": 0.35, "swagger": 1.1, "nod": 0.0, "crouch": 0.3, "tilt": 0.25,
		"atk_lean": 0.25, "atk_recoil": 0.5, "atk_follow": 4.4,
		"cast_snap": 2.9, "cast_accent": "lean", "cast_amp": 0.35,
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


func _pose(delta: float) -> void:
	_snap = move_toward(_snap, 0.0, delta * 3.2)
	var run := minf(move_blend, 1.0)
	var still := idle_weight()
	var bank := sin(time * 1.7) * run
	var fw := 0.0 if dying else flourish()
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

	if time > 0.0 and not dying:
		# Attack: level the nose on the target, then one gun kicks.
		var pull := windup_blend * (1.0 - ease01(attack_kick * 3.0))
		var kick := attack_kick * attack_kick
		_ship.rotation.x *= 1.0 - maxf(pull, attack_kick)
		_ship.position.z += 0.07 * pull - 0.1 * kick
		_ship.rotation.x -= 0.07 * kick
		head.rotation *= 1.0 - maxf(pull, attack_kick)
		head.rotation.x += 0.1 * pull
		var side := 1.0 if _fired == 1 else -1.0
		_ship.rotation.y += 0.05 * side * kick
		if _fired == 1:
			kick_l = kick
		else:
			kick_r = kick
		# Cover Fire: the nose whips round and back.
		if _snap > 0.0:
			var w := ease01((1.0 - _snap) / 0.12) * ease01(_snap / 0.55)
			_ship.rotation.y += _snap_yaw * w
			_ship.rotation.z -= 0.28 * signf(_snap_yaw) * w
			head.rotation.y = lerpf(head.rotation.y, _snap_yaw * 0.25, w)
			var pop := pow(clampf((_snap - 0.45) / 0.4, 0.0, 1.0), 2.0) * float(_snap < 0.88)
			if _fired == 1:
				kick_l = maxf(kick_l, pop)
			else:
				kick_r = maxf(kick_r, pop)
		# Idle: dips a wing (motion style) and taps two fingers to the helmet.
		tap = ease01(fw * 1.6)
		head.rotation.z -= 0.1 * tap
	if cast_pulse > 0.0 and not dying:
		var t := cast_t()
		var env := cast_env()
		match cast_key:
			"Q":
				# Both guns pour out one long burst; it shoves the ship back.
				var on := ease01(t / 0.08) * (1.0 - ease01((t - 0.62) / 0.2))
				var chatter := 0.5 + 0.5 * sin(t * 95.0)
				_ship.rotation = _ship.rotation.lerp(Vector3(0.02, 0, 0), env)
				_ship.position.z -= 0.2 * on * env
				_ship.position.x += 0.012 * sin(t * 120.0) * on
				_chest.rotation.x += 0.26 * on * env
				head.rotation = head.rotation.lerp(Vector3(0.12, 0, 0), env)
				kick_l = maxf(kick_l, (0.45 + 0.55 * chatter) * on)
				kick_r = maxf(kick_r, (0.45 + 0.55 * (1.0 - chatter)) * on)
				flex += 0.16 * on * env
				throttle += 0.4 * on * env
				jet += 2.0 * on
			"W":
				# A barrel roll: the canisters fly off at the top of it.
				var spin := ease01(t / 0.8)
				var lift := sin(PI * spin)
				_ship.rotation.z -= TAU * spin
				_ship.position.y += 0.42 * lift
				_ship.rotation.x *= 1.0 - env
				stick.y -= 0.7 * lift
				_chest.rotation.z += 0.22 * lift
				flex -= 0.14 * lift
				trail += 0.7 * lift
				jet += 1.6 * lift
			"E":
				# Banks in on one wing, then levels off with a small overshoot.
				var lean_in := ease01(t / 0.16) * (1.0 - ease01((t - 0.34) / 0.3))
				var settle := sin(PI * clampf((t - 0.5) / 0.42, 0.0, 1.0))
				_ship.rotation.z += 1.02 * lean_in - 0.17 * settle
				_ship.rotation.y += 0.42 * lean_in
				_ship.rotation.x += 0.16 * lean_in - 0.08 * settle
				_ship.position.y += 0.2 * lean_in
				_chest.rotation.z -= 0.36 * lean_in
				head.rotation.z -= 0.34 * lean_in
				head.rotation.y -= 0.3 * lean_in
				stick += Vector2(-0.25, 0.6) * lean_in
				gimbal.x = 0.22 * lean_in
				throttle += 0.5 * lean_in
				trail += 0.8 * lean_in
				jet += 3.0 * lean_in
			"R":
				# Pulls up into a full loop and dives out of the top of it.
				var u := clampf(t / 0.86, 0.0, 1.0)
				var loop := u - 0.13 * sin(TAU * u) / TAU * 2.0
				_ship.rotation.x = _ship.rotation.x * (1.0 - env) - TAU * loop
				_ship.position += Vector3(0, 0.62 * (1.0 - cos(TAU * loop)), 0.5 * sin(TAU * loop))
				var g := sin(PI * u)
				_chest.rotation.x -= 0.2 * g
				head.rotation.x -= 0.3 * g
				stick.x -= 0.5 * g
				throttle += 0.6 * g
				gimbal.y = -0.25 * g
				flex += 0.2 * g
				trail += 1.0 * g
				jet += 3.5 * g
	if stunned:
		# The controls go slack: a loose wobble, head lolling.
		_ship.rotation += Vector3(0.1 + 0.05 * sin(time * 5.0), 0, 0.16 * sin(time * 6.3))
		head.rotation += Vector3(0.3, 0, 0.2 * sin(time * 5.1))
		jet *= 0.4
	_wing_l.rotation = Vector3(-0.08 * stick.y, 0, flex)
	_wing_r.rotation = Vector3(0.08 * stick.y, 0, -flex)
	_gun_l.position.z = 0.1 - 0.1 * kick_l
	_gun_r.position.z = 0.1 - 0.1 * kick_r
	_gun_l.rotation = Vector3(0, 0, -flex)
	_gun_r.rotation = Vector3(0, 0, flex)
	_engine_l.rotation = Vector3(gimbal.y, gimbal.x, 0)
	_engine_r.rotation = Vector3(gimbal.y, gimbal.x, 0)
	_stick.rotation = Vector3(stick.x, 0, -stick.y * 0.6)
	_throttle.rotation = Vector3(-0.35 + throttle, 0, 0)
	_antenna.rotation = Vector3(-0.35 * trail + 0.06 * sin(time * 3.7), 0, 0.12 * bank)
	_scarf(trail)
	_hands(tap)
	_jet_mat.emission_energy_multiplier = jet
	_hover_mat.emission_energy_multiplier = 1.2 + 0.25 * sin(time * 3.8) + 0.5 * run


## The two scarf tails: they hang and stir at rest and stream out as he flies.
func _scarf(trail: float) -> void:
	var flap := 0.05 + 0.09 * minf(trail, 1.5)
	var beat := 3.0 + 6.0 * minf(trail, 1.0)
	var lift := 0.34 * minf(trail, 1.3)
	_scarf_a.rotation = Vector3(lift + flap * sin(time * beat), 0.14 * sin(time * beat * 0.7), 0.1 * sin(time * 1.3))
	_scarf_b.rotation = Vector3(lift * 0.8 + flap * sin(time * beat + 1.4), 0.16 * sin(time * beat * 0.7 + 2.0), -0.1 * sin(time * 1.5))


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


func _death_extra(d: float) -> void:
	# The shared power-down tips the whole model; this wreck lands by itself.
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var cough := ease01(d / 0.12) * (1.0 - ease01((d - 0.12) / 0.12))
	var fall := ease01((d - 0.12) / 0.36)
	var hit := ease01((d - 0.42) / 0.08)
	var skid := ease01((d - 0.42) / 0.45)
	var bounce := sin(PI * clampf((d - 0.46) / 0.2, 0.0, 1.0))
	var rest := ease01((d - 0.6) / 0.28)
	_ship.position = Vector3(0.1 * death_side * skid, lerpf(HOVER + 0.1 * cough, 0.45, fall * fall) + 0.1 * bounce, 0.34 * skid)
	_ship.rotation = Vector3(0.44 * fall * (1.0 - rest) - 0.12 * cough + 0.05 * rest, 0.5 * skid * death_side,
			(0.5 * fall * (1.0 - hit) + 0.2 * hit) * death_side)
	_wing_l.rotation = Vector3(0, 0, 0.1 * hit)
	_wing_r.rotation = Vector3(0, 0, -0.1 * hit)
	_chest.rotation = Vector3(0.62 * hit, 0, 0.16 * death_side * hit)
	head.rotation = Vector3(0.45 * rest, 0.3 * death_side * rest, 0)
	_antenna.rotation = Vector3(0.5 * bounce, 0, 0.2 * bounce)
	_throttle.rotation.x = -0.35 - 0.2 * fall
	_scarf(0.9 * fall * (1.0 - rest))
	_hands(0.0)
	var spark := 1.0 - fall
	_jet_mat.emission_energy_multiplier = (1.5 + 2.4 * cough) * spark
	_hover_mat.emission_energy_multiplier = 1.2 * spark
