extends ChampionModel
## Tardigrade, Tank (The Star Command): a 400 kg water bear. A fat, folded,
## mossy green body on four stubby back legs, the front half raised with four
## more arms held out, three hooked claws on every foot, and a round sucker
## mouth ringed with teeth. He wears a cargo harness: two pannier boxes, a
## water tank on his back with a hose to the corner of his mouth, an orange
## beacon and a mission patch.
## Idle: slow deep breaths, his arms kneading the air one after another and his
## whiskers feeling about. Walk: a rolling lumber, back legs in diagonal pairs
## while the arms paddle. Attack: rears and rakes down with one side's claws,
## then the other's. Q Hang On throws all four arms wide and clamps them shut
## (`clinging` keeps them shut and scratching); W Soak tips his head back and
## gulps from the hose (`drinking`); E Belly Flop hops with the limbs spread and
## lands flat; R Cannonball curls him into a rolling ball. Dry Spell dries him
## into a wrinkled brown husk. Death: he keels over on his side and curls up.
##
## The two balls are separate shapes (`_ball`, `_husk`) that grow out of the body
## as it folds away. set_form() picks one.

enum Form { BODY, HUSK, BALL }

const HIDE := Color("6F8C34")
const HUSK := Color("8A8050")
const STRAP := Color("C4561A")
const CLAW := Color("E9DCB4")
const HIP := 0.42
## When each leg steps, as a share of the stride: diagonal pairs.
const BEAT: Array[float] = [0.0, 0.5, 0.5, 0.0]
## How much of the ground he covers each planted foot takes up. The rest is
## slip: a full stride would fold legs this short flat.
const TREAD := 0.73
## Middle and radius of the rolled-up ball.
const BALL_Y := 0.53
const BALL_R := 0.53
## Seconds to curl up or uncurl.
const CURL_TIME := 0.18
## Design space to the model: the design faces -Y with Z up.
const S := 0.85
const FORWARD := 0.25
## Portrait framing (tools/champion_portraits): the raised front half.
var portrait_span := 1.35

## Everything that folds away when he curls up: legs, body, chest, head, arms.
var _frame: Node3D
var _body: Node3D
var _chest: Node3D
## Upper left, upper right, lower left, lower right; each with its forearm.
var _arms: Array[Node3D] = []
var _fores: Array[Node3D] = []
## Middle left, middle right, back left, back right.
var _legs: Array[Node3D] = []
## The sole of each leg: walk_cycle_smoke measures them against the ground.
var _feet: Array[Node3D] = []
var _ball: Node3D
var _husk: Node3D
var _beacon_mat: StandardMaterial3D
var _water_mat: StandardMaterial3D
## Loose parts of the sculpted model: the mouth ring, whiskers and panniers.
var _snout: Node3D
var _whisker_l: Node3D
var _whisker_r: Node3D
var _pack_l: Node3D
var _pack_r: Node3D

## Set by his kit each frame while the ability lasts.
var clinging := false
var drinking := false
var _form := Form.BODY
## True once a kit has called set_form(): the R cast pose then leaves the ball to it.
var _driven := false
## 0..1 how far each ball has replaced the body.
var _ball_w := 0.0
var _husk_w := 0.0
## 1 when he uncurls, then falls to 0: the stretch out of the ball.
var _stretch := 0.0
var _cling_w := 0.0
var _drink_w := 0.0
var _spin := 0.0
## Which side rakes with the next attack (1 left, -1 right).
var _rake := -1.0


static func _at(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * S, z * S, (FORWARD - y) * S)


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	hip_height = HIP
	stride = 0.5
	step_scale = 1.7
	_beacon_mat = DarkRelay.glow_mat(Color("FFA030"), 2.2)
	_water_mat = DarkRelay.glow_mat(Color("7FD8CB"), 0.7)
	var claw := accent_mat(CLAW)
	var pale := paint2(Color("C9C58A"))
	var strap := paint2(STRAP)
	_frame = pivot()
	var body_at := _at(0, 0.55, 0.6)
	var chest_at := _at(0, 0.1, 0.95)
	var head_at := _at(0, -0.42, 1.5)
	_body = pivot(body_at, _frame)
	part(sphere(0.44, 18), mat_hull, _at(0, 0.66, 0.66) - body_at, Vector3.ZERO, Vector3(1, 0.92, 1.15), _body)
	part(sphere(0.33, 16), mat_hull, _at(0, 1.05, 0.52) - body_at, Vector3.ZERO, Vector3.ONE, _body)
	part(torus(0.44, 0.48, 24), strap, _at(0, 0.6, 0.68) - body_at, Vector3(65, 0, 0), Vector3.ONE, _body)
	_chest = pivot(chest_at - body_at, _body)
	part(sphere(0.43, 18), mat_hull, _at(0, 0.0, 1.12) - chest_at, Vector3.ZERO, Vector3(1, 1, 0.8), _chest)
	part(sphere(0.3, 16), pale, _at(0, -0.2, 1.05) - chest_at, Vector3.ZERO, Vector3.ONE, _chest)
	part(cyl(0.14, 0.14, 0.5, 14), accent_mat(Color("D9D4C4")), _at(0, 0.42, 1.36) - chest_at, Vector3(-38, 0, 0), Vector3.ONE, _chest)
	part(cyl(0.15, 0.15, 0.06, 14), _water_mat, _at(0, 0.42, 1.36) - chest_at, Vector3(-38, 0, 0), Vector3.ONE, _chest)
	part(sphere(0.05, 8), _beacon_mat, _at(-0.215, 0.02, 1.67) - chest_at, Vector3.ZERO, Vector3.ONE, _chest)
	part(box(0.3, 0.03, 0.03), mat_team, _at(0, -0.42, 1.3) - chest_at, Vector3.ZERO, Vector3.ONE, _chest)
	head = pivot(head_at - chest_at, _chest)
	part(sphere(0.27, 16), mat_hull, _at(0, -0.5, 1.57) - head_at, Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.11, 0.15, 0.25, 14), pale, _at(0, -0.82, 1.47) - head_at, Vector3(80, 0, 0), Vector3.ONE, head)
	for side: float in [1.0, -1.0]:
		part(sphere(0.045, 8), mat_trim, _at(0.235 * side, -0.74, 1.68) - head_at, Vector3.ZERO, Vector3.ONE, head)
	for row in 2:
		for side: float in [1.0, -1.0]:
			var a: Vector3 = [_at(0.38 * side, -0.2, 1.32), _at(0.45 * side, 0.02, 0.98)][row]
			var e: Vector3 = [_at(0.62 * side, -0.42, 1.15), _at(0.74 * side, -0.2, 0.8)][row]
			var w: Vector3 = [_at(0.62 * side, -0.75, 1.25), _at(0.76 * side, -0.52, 0.82)][row]
			var arm := pivot(a - chest_at, _chest)
			var fore := pivot(e - a, arm)
			part(sphere(0.14, 10), mat_hull, (e - a) * 0.5, Vector3.ZERO, Vector3.ONE, arm)
			part(sphere(0.13, 10), mat_hull, (w - e) * 0.6, Vector3.ZERO, Vector3.ONE, fore)
			part(box(0.2, 0.05, 0.14), claw, w - e + Vector3(0, 0, 0.12), Vector3.ZERO, Vector3.ONE, fore)
			_arms.append(arm)
			_fores.append(fore)
	for row in 2:
		for side: float in [1.0, -1.0]:
			var a: Vector3 = [_at(0.34 * side, 0.45, 0.5), _at(0.22 * side, 1.05, 0.44)][row]
			var f: Vector3 = [_at(0.56 * side, 0.4, 0.13), _at(0.36 * side, 1.12, 0.12)][row]
			var leg := pivot(a, _frame)
			part(cyl(0.16, 0.12, 0.34, 10), mat_hull, (f - a) * 0.5, Vector3.ZERO, Vector3.ONE, leg)
			part(box(0.2, 0.05, 0.14), claw, f - a + Vector3(0, -0.06, 0.13), Vector3.ZERO, Vector3.ONE, leg)
			_legs.append(leg)
	_ball = pivot(Vector3(0, BALL_Y, 0))
	part(sphere(BALL_R, 18), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _ball)
	part(torus(0.5, 0.56, 28), strap, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _ball)
	_husk = pivot(Vector3(0, BALL_Y - 0.12, 0))
	part(sphere(0.43, 16), paint2(HUSK), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.92, 1), _husk)
	# Loose parts last: a node in the middle would renumber the ones after it.
	_snout = pivot(_at(0, -0.9, 1.45) - head_at, head)
	_whisker_l = pivot(_at(0.13, -0.81, 1.55) - head_at, head)
	_whisker_r = pivot(_at(-0.13, -0.81, 1.55) - head_at, head)
	_pack_l = pivot(_at(0.54, 0.56, 0.96) - body_at, _body)
	_pack_r = pivot(_at(-0.54, 0.56, 0.96) - body_at, _body)
	for i in 4:
		_feet.append(pivot(_sole(i), _legs[i]))
	motion_body = _chest
	motion_style({
		"breath_rate": 1.0, "breath": 0.8, "sway_rate": 0.42, "sway": 0.7,
		"fidget": "dip", "fidget_every": 8.6, "fidget_len": 2.1,
		"bounce": 0.35, "hip_roll": 0.8, "swagger": 1.5, "nod": 0.35,
		"atk_lean": 1.1, "atk_follow": 2.9,
		"cast_snap": 2.4, "cast_accent": "hop", "cast_amp": 0.6,
	})


## His kit's call: which shape he is in (Form.BODY, HUSK or BALL).
func set_form(form: int) -> void:
	_driven = true
	if form == Form.BODY and _form != Form.BODY:
		_stretch = 1.0
	_form = form as Form


func on_attack() -> void:
	super.on_attack()
	_rake = -_rake


func on_revive() -> void:
	super.on_revive()
	_form = Form.BODY
	_ball_w = 0.0
	_husk_w = 0.0
	_stretch = 0.0
	clinging = false
	drinking = false
	_shapes()


## Shows the body, the ball or the husk. The body draws in while the ball swells
## around it; once hidden, a shape shrinks to a point inside the one that is out.
func _shapes() -> void:
	var gone := maxf(_ball_w, _husk_w)
	if sculpted != null:
		# The distance levels drop the ball and the husk: they lie inside the
		# body when the mesh is made. Draw every triangle while one is out.
		sculpted.body.lod_bias = 128.0 if gone > 0.0 else 1.0
	var fold := lerpf(1.0, 0.5, ease01(gone / 0.75)) if gone < 0.75 else 0.001
	_frame.scale = Vector3.ONE * fold
	_frame.position = Vector3(0, BALL_Y * (1.0 - fold) * 0.6, 0)
	for pair in [[_ball, _ball_w], [_husk, _husk_w]]:
		var w: float = pair[1]
		(pair[0] as Node3D).scale = Vector3.ONE * (lerpf(0.55, 1.0, ease01((w - 0.3) / 0.7)) if w > 0.3 else 0.001)


func _pose(delta: float) -> void:
	var still := idle_weight()
	var run := minf(stride_scale, 1.0)
	var t := cast_t()
	var env := cast_env() if cast_pulse > 0.0 and not dying else 0.0
	var breathe := sin(time * 1.0)
	_cling_w = move_toward(_cling_w, 1.0 if clinging and not dying else 0.0, delta * 9.0)
	_drink_w = move_toward(_drink_w, 1.0 if drinking and not dying else 0.0, delta * 5.0)
	_stretch = move_toward(_stretch, 0.0, delta * 2.2)
	# Which shape he is in. Without a kit the R cast shows the ball by itself.
	var ball := _form == Form.BALL
	if not _driven and env > 0.0 and cast_key == "R":
		ball = t < 0.8
	_ball_w = move_toward(_ball_w, 1.0 if ball and not dying else 0.0, delta / CURL_TIME)
	_husk_w = move_toward(_husk_w, 1.0 if _form == Form.HUSK and not dying else 0.0, delta / CURL_TIME)
	_shapes()
	if _ball_w > 0.0:
		# At least a slow turn, so a ball held against a wall still reads as rolling.
		_spin = fmod(_spin + maxf(gait_speed, 3.0) * delta / BALL_R, TAU)
		_ball.rotation = Vector3(_spin, 0, 0)
	else:
		_spin = 0.0
	if _husk_w > 0.0:
		# One slow heartbeat a second, and a shiver as he is about to uncurl.
		var beat := pow(maxf(0.0, sin(time * TAU)), 8.0)
		_husk.scale *= 1.0 + 0.035 * beat
		_husk.rotation = Vector3(0, 0, 0.03 * sin(time * 2.1))
	# The low half: he lumbers, rolling over each planted pair of feet.
	var roll := sin(gait_phase) * run
	var dip := pow(absf(sin(gait_phase - 0.3)), 3.0) * run
	var body_rot := Vector3(0.02 * breathe * still, 0.07 * roll, 0.06 * roll)
	var body_off := Vector3(0.02 * roll, 0.008 * breathe * still - 0.03 * dip, 0.0)
	var chest_rot := Vector3(deg_to_rad(-4.0) + 0.05 * breathe * still + 0.08 * run, 0.05 * sin(time * 0.42) * still - 0.12 * roll, -0.05 * roll)
	var head_rot := Vector3(deg_to_rad(4.0) - 0.04 * breathe * still, 0.22 * sin(time * 0.55) * still + 0.06 * roll, 0.05 * sin(time * 0.8) * still)
	var mouth := 1.0 + 0.04 * sin(time * 2.0) * still
	# Arms: [forward pitch, spread, forearm pitch] per arm, spread outward.
	var arms := [Vector3(-0.24, 0.12, 0), Vector3(0.17, 0.1, 0), Vector3(0.2, 0, 0), Vector3(-0.17, 0, 0)]
	for i in 4:
		# Kneading the air in turn at rest, paddling as he walks.
		var ph := time * 1.3 + i * 1.7
		arms[i] += Vector3(0.13 * sin(ph), 0.05 * cos(ph), 0.2 * sin(ph - 0.7)) * still
		var stroke := sin(gait_phase + (0.0 if i in [0, 3] else PI))
		arms[i] += Vector3(0.34 * stroke, 0.0, 0.2 * cos(gait_phase + (0.0 if i in [0, 3] else PI))) * run
	# Legs: diagonal pairs.
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var lp := leg_pose(TAU * BEAT[i])
		# Swing the sole back under him, and let the hip give so it stays on the
		# floor.
		var sole := _sole(i)
		var swing := lp.x * hip_height * TREAD / Vector2(sole.z, sole.y).length()
		_legs[i].rotation = Vector3(swing, 0.0, 0.0)
		_legs[i].position = _leg_rest(i) + Vector3(0, sole.y * (1.0 - cos(swing)) + sole.z * sin(swing) + lp.y * 0.09, 0)
		_legs[i].rotation.z = 0.1 * lp.y * side
	# Attack: rears up and rakes one side's claws down and across.
	var wind := ease01(windup_blend) * (1.0 - ease01(attack_kick * 3.0))
	var hit := sin(PI * minf(attack_kick * 1.05, 1.0)) if attack_kick > 0.0 else 0.0
	var side_next := -_rake if winding_up else _rake
	chest_rot += Vector3(-0.3 * wind + 0.3 * hit, (0.3 * wind - 0.42 * hit) * side_next, 0)
	body_off.z += 0.1 * hit - 0.05 * wind
	mouth += 0.22 * wind
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var lead := 1.0 if side == side_next else 0.3
		arms[i] += Vector3((-1.05 * wind + 0.75 * hit) * lead, (0.35 * wind - 0.45 * hit) * lead, (-0.5 * wind + 0.35 * hit) * lead)
	# Abilities.
	var hop := 0.0
	_water_mat.emission_energy_multiplier = 0.7
	if env > 0.0:
		match cast_key:
			"Q":
				# Hang On: arms thrown wide, then all four clamp shut.
				var open := ease01(t / 0.14)
				var shut := ease01((t - 0.14) / 0.12)
				chest_rot.x += lerpf(-0.28 * open, 0.3, shut) * env
				body_off.z += lerpf(0.0, 0.2, open) * env
				mouth += 0.35 * open * (1.0 - shut) * env
				for i in 4:
					arms[i] += Vector3(lerpf(-0.45 * open, 0.1, shut), lerpf(0.85 * open, -0.6, shut), lerpf(-0.3 * open, 0.35, shut)) * env
			"W":
				_slosh(env * ease01(t / 0.2), t * 0.45)
				head_rot.x -= 0.6 * env
				chest_rot.x -= 0.3 * env
				mouth += 0.12 * sin(t * 26.0) * env
				arms[0] += Vector3(-0.85, -0.2, -0.75) * env
			"E":
				# Belly Flop: a squat, a spread-eagled hop, flat on his stomach.
				var squat := ease01(t / 0.12) * (1.0 - ease01((t - 0.12) / 0.1))
				var air := sin(PI * clampf((t - 0.14) / 0.46, 0.0, 1.0))
				var flat := ease01((t - 0.5) / 0.1) * (1.0 - ease01((t - 0.78) / 0.22))
				hop = 0.5 * air
				body_off.y -= 0.1 * squat + 0.12 * flat
				body_rot.x += 0.3 * air + 0.12 * flat
				chest_rot.x += -0.3 * squat + 0.15 * air + 0.62 * flat
				head_rot.x -= 0.35 * flat
				for i in 4:
					arms[i] += Vector3(-0.55 * air - 0.62 * flat, 0.75 * maxf(air, flat), -0.35 * air)
					var side := 1.0 if i % 2 == 0 else -1.0
					_legs[i].rotation.z += 0.55 * maxf(air, flat) * side
					_legs[i].rotation.x += 0.4 * air
			"R":
				# Cannonball: everything tucks in on the way to the ball.
				var tuck := 1.0 - ease01((t - 0.8) / 0.2)
				chest_rot.x += 0.7 * tuck * env
				head_rot.x += 0.6 * tuck * env
	# Holding on: the arms stay shut and scratch in turn.
	if _cling_w > 0.0:
		chest_rot.x += 0.26 * _cling_w
		head_rot.x += (0.12 + 0.1 * sin(time * 17.0)) * _cling_w
		mouth += 0.12 * sin(time * 17.0) * _cling_w
		for i in 4:
			var claw := sin(time * 21.0 + i * PI * 0.5)
			arms[i] += Vector3(0.12 + 0.22 * claw, -0.55, 0.3 + 0.3 * claw) * _cling_w
	# Drinking: head back, one claw on the hose, gulping.
	if _drink_w > 0.0:
		_slosh(_drink_w, time)
		chest_rot.x -= 0.2 * _drink_w
		head_rot.x += (-0.45 + 0.09 * sin(time * 9.0)) * _drink_w
		mouth += 0.14 * sin(time * 9.0) * _drink_w
		arms[0] += Vector3(-0.8, -0.2, -0.75) * _drink_w
	# Out of a ball: a long stretch with every limb out.
	if _stretch > 0.0:
		var reach := sin(PI * _stretch)
		chest_rot.x -= 0.34 * reach
		head_rot.x -= 0.25 * reach
		hop += 0.06 * reach
		for i in 4:
			arms[i] += Vector3(-0.5 * reach, 0.6 * reach, -0.3 * reach)
	# Curled part of the way: fold toward the middle.
	var curl := maxf(_ball_w, _husk_w)
	chest_rot.x += 0.8 * curl
	head_rot.x += 0.8 * curl
	if stunned:
		head_rot.z += 0.16 * sin(time * 6.0)
		for i in 4:
			arms[i] += Vector3(0.35, 0, 0.3)
	_body.position = _at(0, 0.55, 0.6) + body_off
	_body.rotation = body_rot
	_chest.rotation = chest_rot
	head.rotation = head_rot
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		_arms[i].rotation = Vector3(clampf(arms[i].x, -1.6, 1.1), arms[i].y * side, 0.0)
		_fores[i].rotation = Vector3(clampf(arms[i].z, -1.2, 1.1), 0.0, 0.0)
	_frame.position.y += hop
	# Loose parts trail behind the body.
	if time > 0.0:
		_snout.scale = Vector3(mouth, mouth, 1.0 + (mouth - 1.0) * 0.6)
		var feel := sin(time * 3.1)
		var lag := gait_wave(-0.8)
		_whisker_l.rotation = Vector3(0.16 * feel + 0.2 * lag, 0.14 * sin(time * 2.3), 0.0)
		_whisker_r.rotation = Vector3(0.16 * sin(time * 3.1 + 1.1) + 0.2 * lag, -0.14 * sin(time * 2.3 + 0.6), 0.0)
		var jolt := 0.06 * lag + 0.12 * hop
		_pack_l.rotation = Vector3(0.0, 0.0, 0.03 * run + jolt)
		_pack_r.rotation = Vector3(0.0, 0.0, -0.03 * run + jolt)
	_beacon_mat.emission_energy_multiplier = 2.6 if fposmod(time, 1.4) < 0.3 else 0.8


## The water in the tank glows and dims with every gulp (`beat` in seconds).
func _slosh(w: float, beat: float) -> void:
	_water_mat.emission_energy_multiplier = 0.7 + 0.8 * w * (0.5 + 0.5 * sin(beat * 9.0))


func _leg_rest(i: int) -> Vector3:
	var side := 1.0 if i % 2 == 0 else -1.0
	return _at(0.34 * side, 0.45, 0.5) if i < 2 else _at(0.22 * side, 1.05, 0.44)


## Where leg `i` meets the floor, from its hip.
func _sole(i: int) -> Vector3:
	var side := 1.0 if i % 2 == 0 else -1.0
	return (_at(0.56 * side, 0.4, 0.13) if i < 2 else _at(0.36 * side, 1.12, 0.12)) - _leg_rest(i)


## Death: he rears with his arms up, keels over on his side with a bounce, and
## all eight limbs draw in the way a drying water bear's do.
func _death_extra(d: float) -> void:
	_ball_w = 0.0
	_husk_w = 0.0
	_shapes()
	var rear := sin(PI * clampf(d / 0.34, 0.0, 1.0))
	var fall := ease01((d - 0.16) / 0.34)
	var bounce := sin(PI * clampf((d - 0.5) / 0.16, 0.0, 1.0)) * 0.12
	var curl := ease01((d - 0.6) / 0.4)
	var tip := (1.38 * fall - bounce) * death_side
	rotation = Vector3(-0.22 * rear, 0.25 * fall * death_side, -tip)
	scale = Vector3.ONE
	# He turns about the feet, so lift him by what his flank needs.
	position = Vector3(-0.3 * fall * death_side, 0.42 * fall, 0.0)
	_chest.rotation = Vector3(-0.4 * rear + 0.35 * curl, 0, 0)
	head.rotation = Vector3(-0.3 * rear + 0.5 * curl, 0, 0)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var twitch := 0.2 * sin(d * 60.0 + i * 2.0) * sin(PI * clampf((d - 0.45) / 0.35, 0.0, 1.0))
		_arms[i].rotation = Vector3(-0.9 * rear + 0.75 * curl + twitch, (0.5 * rear - 0.5 * curl) * side, 0)
		_fores[i].rotation = Vector3(-0.4 * rear + 0.9 * curl, 0, 0)
		_legs[i].rotation = Vector3(-0.7 * curl + twitch, 0, 0.25 * fall * side)
	_snout.scale = Vector3.ONE * (1.0 - 0.25 * curl)
