extends "res://entities/models/hoo_ahn.gd"
## Deep Field, a Flagship skin for Hoo-Ahn: a backyard tent with a cardboard
## telescope, an observatory, and a mirror that sees the first star. All three
## forms share these pivots; what hangs on them changes, and so does how the
## body opens (_fold):
##   form 1  the tent's front flaps swing out like doors and its two sides
##           fall away from the ridge
##   form 2  the copper dome splits down the middle and slides apart
##   form 3  six petals of gold mirrors open into a flower behind the barrel
## _front_l/_front_r, _side_l/_side_r and _rear_l/_rear_r carry those parts.

## Form 2's big and small gear on the left flank, and the same on the right.
## They turn about X and mesh (_gears[1] turns 1.6 times as fast, the other way).
var _gears: Array[Node3D] = []
## Form 3's little white star at the back of the barrel. Scale 0.05 is out.
var _star: Node3D

const DOME := Vector3(0, 0.285, 0)
const GEARS := [Vector3(0.52, 0.06, -0.20), Vector3(0.52, 0.155, 0.045)]
## Where the flower stands, and each petal in it: which way it points (radians
## from straight up) and how far forward it sits.
const FLOWER := Vector3(0, 0.70, -0.04)
const PETALS := {"front": [2.06, 0.05], "side": [1.26, -0.03], "rear": [0.44, 0.02]}
## The middle of each closed petal, left side, and which way it faces.
const BUD := {"front": [Vector3(0.33, 0.66, 0.48), Vector3(0.52, 0.42, 0.74)],
	"side": [Vector3(0.52, 0.62, 0.0), Vector3(0.90, 0.42, 0.0)],
	"rear": [Vector3(0.33, 0.66, -0.48), Vector3(0.52, 0.42, -0.74)]}
## The lamp hangs closer in: none of these fronts reach as far as the prow.
const LAMP_IN := [Vector3(0.27, 0.24, 0.50), Vector3(0.31, 0.26, 0.44), Vector3(0.27, 0.32, 0.53)]


func _build() -> void:
	super()
	for s: float in [1.0, -1.0]:
		for at: Vector3 in GEARS:
			_gears.append(pivot(at * Vector3(s, 1, 1), _hull))
	_star = pivot(Vector3(0, 0, 0.42), _cradle)
	acts_recall = true


func _fold(k: float) -> void:
	super(k)
	var wide := _stage(k, 0.03, 0.58)
	_lamp.position = (LAMP_IN[form - 1] as Vector3).lerp(LAMP_OUT, _stage(k, 0.0, 0.45))
	for s: float in [1.0, -1.0]:
		var side := Vector3(s, 1, 1)
		var parts := {"front": [_front_l if s > 0.0 else _front_r, PLATE_AT * side, _mount.position],
			"side": [_side_l if s > 0.0 else _side_r, SIDE_AT * side, Vector3.ZERO],
			"rear": [_rear_l if s > 0.0 else _rear_r, REAR_AT * side, Vector3.ZERO]}
		for id: String in parts:
			var rest: Vector3 = parts[id][1]
			var to: Transform3D
			match form:
				1:
					match id:
						"front":
							to = _swung(rest, Vector3(0.56 * s, 0.33, 0.60), Basis(Vector3.UP, 2.0 * s * wide))
						"side":
							to = _swung(rest, rest, Basis(Vector3.BACK, -1.05 * s * _stage(k, 0.10, 0.6)))
						"rear":
							to = _swung(rest, Vector3(0.56 * s, 0.33, -0.56), Basis(Vector3.UP, -2.1 * s * wide))
				2:
					# The front and rear shutters slide in behind the big halves.
					to = _swung(rest, DOME, Basis(Vector3.BACK, -s * wide * (0.78 if id == "side" else 0.90)))
				_:
					to = _petal(id, s, rest, _stage(k, 0.0, 0.7))
			to.origin -= parts[id][2]
			(parts[id][0] as Node3D).transform = to
	for i in _gears.size():
		_gears[i].rotation.x = (1.0 if i % 2 == 0 else -1.6) * 2.4 * ease01(k) + (0.0 if i % 2 == 0 else 0.2)
	_star.scale = Vector3.ONE * lerpf(0.05, 1.0, _stage(k, 0.45, 0.85))


## A part at `rest` after a turn round `hinge`.
static func _swung(rest: Vector3, hinge: Vector3, turn: Basis) -> Transform3D:
	return Transform3D(turn, hinge + turn * (rest - hinge))


## Form 3: petal `id` between the closed bud (0) and the open flower (1).
static func _petal(id: String, s: float, rest: Vector3, k: float) -> Transform3D:
	var side := Vector3(s, 1, 1)
	var from := _frame((BUD[id][0] as Vector3) * side, (BUD[id][1] as Vector3).normalized() * side, Vector3.UP)
	var way: float = PETALS[id][0]
	var out := Vector3(sin(way) * s, cos(way), 0)
	var to := _frame(FLOWER + out * 0.47 + Vector3(0, 0, PETALS[id][1]), (Vector3.BACK - out * 0.42).normalized(), out)
	var turn := Basis(Quaternion(from.basis).slerp(Quaternion(to.basis), k))
	# Out first, then round, so no petal passes through another.
	var mid := from.origin.lerp(to.origin, k) + Vector3(0.22 * s, 0.12, 0) * sin(PI * k)
	return Transform3D(turn, mid) * from.affine_inverse() * Transform3D(Basis.IDENTITY, rest)


static func _frame(at: Vector3, face: Vector3, up: Vector3) -> Transform3D:
	var right := up.cross(face).normalized()
	return Transform3D(Basis(right, face.cross(right), face), at)


# Keep the support solve and recoil timing of the siege gun. The shell rides
# above the four stakes, so its late sway never pulls a foot off its mark.
var _clock_angle := 0.0
var _last_light := 2.2
var _last_star := 0.05
## How much of the idle and walking show is on, 0 to 1: it eases out for a cast,
## a stun or a turned shot and back in after, so nothing jumps.
var _show := 1.0


func _pose(delta: float) -> void:
	if time > 0.0:
		step_scale = 0.93 if form == 1 else (1.15 if form == 2 else 1.28)
		foot_lift = 0.19 if form == 1 else (0.23 if form == 2 else 0.105)
	# The beam can leave all four feet airborne halfway through unfolding.
	if dying and _cut_age == 0.0 and _cut_length > 0.0:
		var above := _body.position.y - lerpf(TALL, LOW, _stage(_open, 0.1, 0.85))
		_cut_length = maxf(_cut_length, 0.48 * above)
	super(delta)
	if time <= 0.0 or dying:
		return
	var free := (1.0 - _cut_weight) * (1.0 - ease01(_brace)) * (1.0 - ease01(windup_blend))
	free *= 1.0 - ease01(attack_kick * 3.0)
	_show = move_toward(_show, 0.0 if stunned or cast_pulse > 0.0 or _turn_left > 0.0 else 1.0, delta * 6.0)
	free *= ease01(_show)
	var rest := idle_weight() * free
	var walk := minf(stride_scale, 1.0) * free
	var p := gait_phase
	var breath := sin(time * 1.65)
	var look := flourish() * free
	var u := flourish_t()
	var up := look * (_stage(u, 0.04, 0.35) - _stage(u, 0.67, 0.96))
	var follow := look * (_stage(u, 0.17, 0.46) - _stage(u, 0.74, 1.0))
	_cradle.rotation.x -= 0.68 * up
	_lamp.rotation.x -= 0.38 * follow
	_hull.position.y += 0.055 * up
	match form:
		1:
			var peek := fposmod(time, 4.8)
			var dart := _stage(peek, 0.28, 0.54) - 1.7 * _stage(peek, 1.06, 1.43) + 0.7 * _stage(peek, 2.17, 2.72)
			_lamp.rotation.y += 0.69 * dart * rest
			_lamp.rotation.x -= 0.19 * sin(time * 3.4) * rest
			_hull.position.x += 0.068 * dart * rest + 0.045 * sin(p - 0.75) * walk
			_hull.rotation.z += -0.085 * dart * rest + 0.119 * sin(p - 0.92) * walk
			_hull.rotation.x += 0.056 * sin(2.0 * p - 0.8) * walk
			var billow := 0.052 * breath * rest + 0.085 * sin(p - 1.4) * walk
			_side_l.rotation.z -= billow
			_side_r.rotation.z += billow
			_front_l.rotation.y += 0.055 * breath * rest
			_front_r.rotation.y -= 0.055 * breath * rest
		2:
			var tick := time * 1.6
			_clock_angle = (floorf(tick) + _stage(fmod(tick, 1.0), 0.72, 1.0)) * TAU / 14.0
			_turn_gears()
			_hull.rotation.y += 0.14 * (1.0 - cos(time * 1.1)) * rest
			var plant := pow(absf(cos(p + 1.05)), 8.0) * walk
			_hull.position.y += 0.025 * walk - 0.066 * plant
			_lamp.rotation.x += 0.12 * plant
			_hull.rotation.z += 0.045 * sin(p + 0.25) * walk
		3:
			_hull.position.y += 0.048 * sin(time * 1.02) * rest + 0.038 * pow(cos(p + 1.05), 2.0) * walk
			_hull.rotation.z -= 0.045 * sin(p + 0.4) * walk
			_hull.rotation.y += 0.10 * sin(time * 0.68) * rest
			var bloom := _stage(_open, 0.65, 1.0)
			_star.scale *= 1.0 + 0.23 * breath * bloom
			# Around the rim, starting just left of twelve o'clock.
			_wave(_rear_l, 0, bloom, rest, walk)
			_wave(_side_l, 1, bloom, rest, walk)
			_wave(_front_l, 2, bloom, rest, walk)
			_wave(_front_r, 3, bloom, rest, walk)
			_wave(_side_r, 4, bloom, rest, walk)
			_wave(_rear_r, 5, bloom, rest, walk)
	_last_light = _lamp_mat.emission_energy_multiplier
	_last_star = _star.scale.x


func _wave(petal: Node3D, index: int, bloom: float, rest: float, walk: float) -> void:
	var angle := (index + 0.5) * TAU / 6.0
	var phase := time * 1.42 - angle
	var trail := sin(gait_phase - 0.95 - 0.32 * cos(angle))
	var bend := bloom * (0.115 * sin(phase) * rest + (0.075 * trail - 0.055) * walk)
	petal.position.z += 0.38 * bend
	petal.basis = Basis(Vector3(cos(angle), -sin(angle), 0), bend) * petal.basis


func _turn_gears() -> void:
	for i in _gears.size():
		_gears[i].rotation.x += _clock_angle * (1.0 if i % 2 == 0 else -14.0 / 9.0)


func _recall_pose(w: float) -> void:
	if props.is_empty():
		return
	var sky: Node3D = props["sky"]
	var wheel: Node3D = props["sky/wheel"]
	var guide: Node3D = props["sky/guide"]
	var beam: Node3D = props["light"]
	if w <= 0.0:
		if sky.visible or beam.visible or wheel.scale.x != 1.0:
			sky.visible = false
			beam.visible = false
			wheel.rotation.y = 0.0
			wheel.position.y = 0.6
			wheel.scale = Vector3.ONE
			guide.position.y = 3.1
			guide.scale = Vector3.ONE
			beam.position.y = 3.1
			beam.scale = Vector3.ONE
		return
	var t := recall_t
	var left := recall_left
	var answer := _stage(t, 1.8, 2.85) * _stage(left, 0.85, 1.85)
	var rise := 1.0 - _stage(left, 0.04, 1.52)
	var fade := w * _stage(left, 0.02, 0.68)
	var stars := _stage(t, 0.34, 1.28) * fade
	var light := _stage(t, 2.75, 3.48) * fade
	sky.visible = stars > 0.001
	beam.visible = light > 0.001
	# On cancellation draw the sky back into the guide without unwinding it.
	wheel.rotation.y = 0.64 * t + 0.85 * rise
	wheel.scale = Vector3.ONE * maxf(0.01, stars)
	wheel.position.y = 0.6 + 2.35 * (1.0 - stars)
	guide.position.y = 3.1 - w * (0.38 * answer + 0.045 * sin(3.0 * t))
	guide.scale = Vector3.ONE * maxf(0.01, stars) * (1.0 + answer * (0.42 + 0.18 * sin(t * 5.0)))
	beam.position.y = guide.position.y
	beam.scale = Vector3(maxf(light, 0.01), maxf(0.01, light * guide.position.y / 3.1), maxf(light, 0.01))
	# Retract before looking up. Keep the axle low enough for the guide
	# to clear the muzzle, even on the long Cannon barrel.
	var sight := w * _stage(t, 0.02, 1.02)
	_tube_a.position.z = lerpf(_tube_a.position.z, -0.13, sight)
	_tube_b.position.z = lerpf(_tube_b.position.z, -0.25, sight)
	_cradle.rotation.x = lerpf(_cradle.rotation.x, -PI * 0.5, sight)
	_lamp.rotation.x = lerpf(_lamp.rotation.x, 0.32, w * _stage(t, 0.24, 1.25))
	_hull.rotation.y = lerp_angle(_hull.rotation.y, 0.32 * sin(t * 1.1), sight)
	_hull.position *= 1.0 - sight
	_body.rotation *= 1.0 - sight
	_body.position.y = lerpf(_body.position.y, 0.83 - 0.25 * _open + 0.025 * sin(t * 2.2), sight)
	_pose_legs(_stage(_open, 0.1, 0.85) + 0.14 * ease01(_dig), 0.0)
	_body.position.y += 0.79 * rise * w


func _death_extra(d: float) -> void:
	# Let the inherited cut finish first. Close halfway along the actual
	# hinge travel (the doors reach their stops well before _open = 1).
	var close := _stage(d, 0.43, 0.91)
	var lamp := _lamp.rotation
	var pitch := _cradle.rotation.x
	var extension := _tube_b.position.z
	if close > 0.0:
		_fold(lerpf(_open, 0.32, close))
		_lamp.rotation = lamp
		_tube_b.position.z -= 0.28 * (1.0 - _stage(_open, 0.1, 0.85)) * (1.0 - close)
		extension = _tube_b.position.z
	if form == 2:
		_turn_gears()
	_star.scale = Vector3.ONE * lerpf(_last_star, 0.05, _stage(d, 0.14, 0.68))
	var axis := _body.transform * _hull.transform * _mount.transform * _cradle.position
	var reach := MUZZLE.z + _tube_a.position.z + extension
	var angle := asin(clampf((axis.y - 0.13) / reach, 0.0, 1.0)) - _body.rotation.x
	_cradle.rotation.x = lerpf(pitch, angle, _stage(d, 0.12, 0.51))
	var dim := 1.0 - 0.35 * _stage(d, 0.08, 0.13) - 0.38 * _stage(d, 0.29, 0.35) - 0.27 * _stage(d, 0.61, 0.69)
	_lamp_mat.emission_energy_multiplier = _last_light * maxf(0.0, dim)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
