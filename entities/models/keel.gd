extends ChampionModel
## Keel, Warden: a calm captain in a peaked cap and long coat with a teal
## stripe, carrying a grav anchor nearly Keel's height over the right
## shoulder, teal ring at the top and wide curved flukes at the bottom. The
## anchor swings forward on an attack. Standing still, the anchor rocks on
## his shoulder and he cocks his head. Each spell has its own hand-made pose:
##   Q Tow Cable: thrusts the anchor out level, flukes first, to hook the
##                ally, then heaves it back over the shoulder, leaning away.
##   W Brace: brings the anchor down across his chest like a barrier bar,
##            both hands on the shaft, legs set wide.
##   E Anchor Drop: a sidearm hammer swing, the anchor wound out to his
##                  right at hip height and whipped round in front of him,
##                  both hands on the ring, legs set wide.
##   R Last Line: hoists the anchor straight up overhead, ring to the sky and
##                blazing, chest out, the left arm thrown wide behind him to
##                cover the team.
## Death: the anchor slips off his shoulder and lands on the floor beside him.

var _anchor: Node3D
var _ring_mat: StandardMaterial3D
var _ring: MeshInstance3D
## The coat skirt hangs from these (his left, his right and the back): turn
## them to swing it. The legs push the cloth aside on their own.
var _coat_l: Node3D
var _coat_r: Node3D
var _coat_b: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 0.95, "hip_w": 0.14, "torso_w": 0.48, "torso_h": 0.58, "torso_d": 0.3, "head_r": 0.15, "arm_len": 0.6})
	arm_swing = 0.2
	stride = 0.45
	# Motion: a sailor's rolling gait, hips and shoulders swaying like a
	# deck underfoot, a slow captain's breath; now and then he scans the
	# horizon. The anchor swing turns his whole body and follows through
	# long; every spell sinks him into it.
	motion_style({
		"breath_rate": 1.5, "breath": 1.2, "sway_rate": 0.7, "sway": 1.8,
		"fidget": "scan", "fidget_every": 9.0, "fidget_len": 2.6,
		"bounce": 0.3, "hip_roll": 0.8, "swagger": 1.3, "tilt": 0.4,
		"atk_lean": 0.5, "atk_twist": 0.6, "atk_follow": 2.8,
		"cast_snap": 2.0, "cast_accent": "dip",
	})
	# Long coat with a teal stripe.
	part(cyl(0.25, 0.36, 0.75, 8), mat_hull, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.05, 1.3, 0.02), mat_tint, Vector3(0.08, 0.1, 0.25), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.49, 0.04, 0.31), mat_team, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, torso)
	_coat_l = pivot(Vector3(0.17, 0.2, 0), hips)
	_coat_r = pivot(Vector3(-0.17, 0.2, 0), hips)
	_coat_b = pivot(Vector3(0, 0.2, -0.14), hips)
	# Peaked cap.
	part(cyl(0.17, 0.15, 0.1, 12), mat_trim, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.26, 0.02, 0.14), mat_trim, Vector3(0, 0.09, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.16, 0.025, 0.04), mat_core, Vector3(0, -0.01, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# The anchor, carried over the right shoulder.
	_anchor = pivot(Vector3(-0.32, 0.72, 0), torso)
	part(cyl(0.05, 0.05, 1.6, 8), mat_hull, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, _anchor)
	_ring_mat = DarkRelay.glow_mat(tint, 1.6)
	_ring = part(torus(0.1, 0.15, 14), _ring_mat, Vector3(0, 0.75, 0), Vector3(90, 0, 0), Vector3(1, 1, 1), _anchor)
	part(box(0.5, 0.06, 0.06), mat_trim, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, _anchor)
	# Curved flukes: two angled arms ending in points.
	for s in [-1.0, 1.0]:
		part(box(0.42, 0.08, 0.08), mat_hull, Vector3(0.17 * s, -0.86, 0), Vector3(0, 0, 32 * s), Vector3.ONE, _anchor)
		part(prism(0.14, 0.16, 0.08), mat_tint, Vector3(0.36 * s, -0.68, 0), Vector3(0, 0, -20 * s), Vector3.ONE, _anchor)


## Set the flukes on deck, square the cap, then look down the line.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var plant := ease01((t - 0.12) / 0.17)
	var knock := sin(PI * ease01((t - 0.26) / 0.18))
	var salute := ease01((t - 0.26) / 0.28)
	var tip := sin(PI * ease01((t - 0.48) / 0.25))
	var watch := ease01((t - 0.62) / 0.48)
	torso.rotation.z += (0.14 * plant + 0.09 * knock - 0.11 * salute) * w
	torso.rotation.x += (0.14 * knock - 0.055 * salute) * w
	head.rotation = head.rotation.lerp(Vector3(0.16 * knock + 0.13 * tip - 0.08 * watch,
			-0.28 * (1.0 - salute) + 0.19 * watch, -0.08 * tip), w)
	var carry_grip := _anchor.transform.affine_inverse() * _palm(arm_r)
	_arm(arm_r, Vector3(-1.18 + 0.65 * plant - 0.09 * salute, 0.0, -0.79), w)
	# Slide the palm down the shaft as the weight comes off his shoulder.
	var chest := hips.transform * torso.transform
	var palm := _palm(arm_r)
	var grip := Vector3.UP * ((chest * palm).y - 1.03 - 0.31 * (1.0 - plant))
	_anchor.basis = _anchor.basis.slerp(chest.basis.inverse(), w)
	_anchor.position = palm - _anchor.basis * carry_grip.lerp(grip, w)
	var reach := salute * w
	_arm(arm_l, Vector3(-2.52 - 0.10 * tip, -0.36, -0.27), reach)
	arm_l.rotation.z += 0.86 * sin(PI * reach)
	var length := arm_l.scale.y if skin_id == "keel_ghost_fleet" or skin_id == "keel_drowned_admiral" else 1.0
	arm_l.scale.y = lerpf(length, 0.64, reach)
	_coat_b.rotation.x += 0.18 * sin(PI * ease01((t - 0.19) / 0.44)) * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	var still := idle_weight()
	var sea := sin(time * 0.7) * still
	var carry := Vector3(-0.5 + sea * 0.06, 0.0, -0.25)
	arm_r.rotation = Vector3(-0.3, 0.0, -0.5)
	head.rotation.z = sin(time * 0.4) * 0.08 * still
	# The authored carry pose is also the mesh bind pose.
	if time == 0.0 and attack_kick == 0.0 and windup_blend == 0.0 and cast_pulse == 0.0:
		_anchor.position = Vector3(-0.32, 0.72, 0.0)
		_anchor.rotation = Vector3(-0.5, 0.0, -0.25)
		_ring.scale = Vector3.ONE
		_ring_mat.emission_energy_multiplier = 1.4
		_coat_l.rotation = Vector3.ZERO
		_coat_r.rotation = Vector3.ZERO
		_coat_b.rotation = Vector3.ZERO
		return
	var pace := minf(stride_scale, 1.0)
	var roll := sin(gait_phase - 0.47) * pace
	var settle := sin(2.0 * gait_phase - 0.82) * pace
	var scan := flourish()
	carry += Vector3(0.13 * roll + 0.06 * settle, -0.1 * roll, 0.075 * roll - 0.07 * scan)
	arm_r.rotation.x += 0.09 * roll + 0.034 * settle - 0.105 * scan
	arm_l.rotation.x -= 0.13 * step
	torso.rotation.z -= 0.048 * roll + 0.032 * scan
	head.rotation.x -= 0.093 * scan
	var grip := Vector3(-0.123, -0.611, -0.079)
	var weapon := Basis.from_euler(carry)
	var kick := attack_kick
	var wind := windup_blend * (1.0 - ease01(kick / 0.42))
	var hit := ease01(kick / 0.85)
	var pass_by := sin(PI * ease01((1.0 - kick) / 0.48))
	var hold := maxf(hit, wind)
	# Slide from the carry handle to the wrapped grip as the shoulder loads.
	# The hit is already extended at kick = 1. The wrists continue across.
	_arm(arm_r, Vector3(-1.1, 0.0, -0.93), wind)
	_arm(arm_r, Vector3(-1.53 + 0.28 * pass_by, 0.0, -0.13 + 0.48 * pass_by), hit)
	_arm(arm_l, Vector3(-0.8, 0.0, -0.45), wind)
	_arm(arm_l, Vector3(0.53, 0.0, 0.71), hit)
	torso.rotation.y += -0.31 * wind + 0.28 * hit + 0.19 * pass_by
	torso.rotation.x += -0.13 * wind + 0.19 * hit
	head.rotation.y += 0.28 * wind - 0.31 * hit
	var loaded := Basis.from_euler(Vector3(-0.92, -1.2, -0.42))
	var impact := Basis.from_euler(Vector3(-1.42 + 0.17 * pass_by, -0.27 + 0.58 * pass_by, 0.04))
	weapon = weapon.slerp(loaded, wind).slerp(impact, hit)
	grip = grip.lerp(Vector3(0.0, 0.235, 0.0), ease01(hold * 1.4))
	_ring_mat.emission_energy_multiplier = 1.4 + cast_pulse * 4.0
	_ring.scale = Vector3.ONE
	var t := cast_t()
	var w := ease01(t / 0.19) * cast_env()
	var surge := sin(PI * ease01((t - 0.13) / 0.48))
	var flare := 0.0
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Step into the throw. The near hand hauls the cable back in two beats.
			var haul := ease01((t - 0.29) / 0.39)
			var reach := w * (1.0 - haul)
			_arm(arm_r, Vector3(-1.48 + 0.75 * haul, 0.0, 0.11 - 0.56 * haul), w)
			_arm(arm_l, Vector3(-1.46 + 0.86 * haul, 0.0, -0.99 + 1.26 * haul), w)
			torso.rotation.x += (0.24 - 0.53 * haul) * w
			torso.rotation.y += (0.17 - 0.38 * haul) * w
			leg_l.rotation.x -= 0.31 * reach
			leg_r.rotation.x += 0.24 * reach
			var throw_basis := Basis.from_euler(Vector3(-1.65 + 1.27 * haul, -0.18 - 0.31 * haul, -0.06))
			weapon = weapon.slerp(throw_basis, w)
			grip = grip.lerp(Vector3(0.0, 0.12 - 0.38 * haul, 0.0), w)
			flare = 0.13 * surge
		"W":
			# The shaft bridges both palms as his weight settles behind it.
			_arm(arm_r, Vector3(-1.51 + 0.22 * surge, 0.0, 0.08), w)
			_arm(arm_l, Vector3(-1.33 + 0.24 * surge, 0.0, -0.13), w)
			hips.position.y -= (0.048 + 0.023 * surge) * w
			torso.rotation.x += (0.08 + 0.12 * surge) * w
			leg_l.rotation.z += 0.23 * w
			leg_r.rotation.z -= 0.23 * w
			weapon = weapon.slerp(_crossbar(), w)
			grip = grip.lerp(Vector3(0.0, 0.26, 0.0), w)
			flare = 0.08 * surge
		"E":
			# Wide, low sweep, followed by a delayed turn of the coat.
			var sweep := ease01((t - 0.04) / 0.16)
			var load_up := ease01(t / 0.098) * cast_env()
			_arm(arm_r, Vector3(-1.38 + 0.22 * sweep, 0.0, -0.12 + 0.48 * sweep), load_up)
			_arm(arm_l, Vector3(-1.43 + 0.21 * sweep, 0.0, -1.08), load_up)
			torso.rotation.y += (-0.62 + 1.31 * sweep) * load_up
			torso.rotation.x += (0.09 + 0.16 * sweep) * w
			hips.position.y -= 0.069 * w
			leg_l.rotation.z += 0.28 * w
			leg_r.rotation.z -= 0.28 * w
			var along := (_palm(arm_l) - _palm(arm_r)).normalized()
			var across := along.cross(Vector3.UP).normalized()
			var swing := Basis(across, along, across.cross(along))
			weapon = weapon.slerp(swing, load_up)
			grip = grip.lerp(Vector3(0.0, 0.049, 0.0), load_up)
			flare = 0.27 * w
		"R":
			# Lift, catch the weight, then open the free arm over the convoy.
			var raise_arm := ease01(t / 0.18) * cast_env()
			_arm(arm_r, Vector3(-2.89 + 0.17 * surge, 0.0, -0.24), raise_arm)
			_arm(arm_l, Vector3(0.39, 0.0, 1.34 + 0.23 * surge), w)
			torso.rotation.x -= (0.19 - 0.08 * surge) * w
			head.rotation.x -= 0.36 * w
			leg_l.rotation.z += 0.16 * w
			leg_r.rotation.z -= 0.16 * w
			weapon = weapon.slerp(Basis.from_euler(Vector3(-0.19 + 0.21 * surge, 0.0, 0.09)), raise_arm)
			grip = grip.lerp(Vector3(0.0, 0.215, 0.0), raise_arm)
			_ring.scale = Vector3.ONE * (1.0 + raise_arm)
			_ring_mat.emission_energy_multiplier += 3.0 * raise_arm
			flare = 0.21 * surge
	if cast_pulse > 0.0:
		_feet_on_floor()
	_coat_motion(flare + 0.13 * pass_by, hit - wind)
	_anchor.basis = weapon
	_anchor.position = Vector3(-0.32, 0.72, 0.0).lerp(_palm(arm_r) - weapon * grip, ease01(time / 0.24))


## Match the elbow that SculptedBody bends after the pose, in shoulder space.
func _palm(arm: Node3D) -> Vector3:
	var pitch := arm.rotation.x
	var swing := clampf(-pitch / 0.45, 0.0, 1.0)
	var bend := -(SculptedBody.ELBOW_REST + SculptedBody.ELBOW_SWING * swing) * (1.0 - smoothstep(0.75, 1.35, absf(pitch)))
	var elbow := Vector3(0.0, -0.29, 0.0)
	var hand := hand_r if arm == arm_r else hand_l
	return arm.transform * (elbow + Basis(Vector3.RIGHT, bend) * (hand.position - elbow))


## Keep both hands on Brace even while the elbows relax.
func _crossbar() -> Basis:
	var along := (_palm(arm_r) - _palm(arm_l)).normalized()
	var across := along.cross(Vector3.BACK).normalized()
	return Basis(across, along, across.cross(along))


func _coat_motion(flare: float, turn: float) -> void:
	var travel := minf(stride_scale, 1.0)
	var trail := sin(gait_phase - 0.71) * travel
	var roll := sin(gait_phase - 1.07) * travel
	var wake := travel * (0.22 + 0.09 * sin(2.0 * gait_phase - 0.93))
	var drift := 0.035 * sin(1.5 * time) * idle_weight()
	var spread := 0.06 * travel + 0.47 * flare
	_coat_l.rotation = Vector3(wake + 0.17 * trail + drift, -0.14 * turn, spread + 0.07 * roll)
	_coat_r.rotation = Vector3(wake - 0.17 * trail + drift, -0.14 * turn, -spread + 0.07 * roll)
	_coat_b.rotation = Vector3(wake + flare + drift, -0.21 * turn, 0.13 * roll)


## Keeps the soles on the floor when a cast pose sinks the hips: a leg that
## would push its foot through the floor swings out until it fits.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	var reach := hip_height * cos(leg.rotation.z)
	if reach <= 0.0:
		return
	var side := -1.0 if leg.rotation.x < 0.0 else 1.0
	# A few passes, since the tilted sole needs more room the further it swings.
	for i in 3:
		var room := hips.position.y + leg.position.y + 0.005 - 0.16 * absf(sin(leg.rotation.x)) - 0.1 * absf(sin(leg.rotation.z))
		if room >= reach * cos(leg.rotation.x):
			return
		leg.rotation.x = acos(clampf(room / reach, 0.0, 1.0)) * side


func _death_extra(d: float) -> void:
	# The anchor slips off his shoulder and lands flat beside him (placed in
	# the champion's frame, so the fall doesn't swing it through the floor).
	# The body as it falls (its tip and sink, without where it stands).
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var fall := ease01((d - 0.1) / 0.55)
	var torso_tf := body * hips.transform * torso.transform
	var start := torso_tf * _anchor.transform
	var rest := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.65, 0.08, 0.1))
	var mid := start.interpolate_with(rest, fall)
	# Lifted on the way, so its long shaft swings clear of the floor.
	mid.origin.y += 0.7 * sin(PI * fall)
	# One short rebound after the iron lands. Let the tails fan out and settle.
	var bounce := sin(PI * clampf((d - 0.65) / 0.12, 0.0, 1.0))
	mid.origin.y += 0.055 * bounce
	var fan := sin(PI * ease01((d - 0.2) / 0.64))
	_coat_l.rotation = Vector3(-0.12 * fan, 0.0, 0.23 * fan)
	_coat_r.rotation = Vector3(-0.12 * fan, 0.0, -0.23 * fan)
	_coat_b.rotation = Vector3(-0.18 * fan, 0.0, 0.0)
	_anchor.transform = torso_tf.affine_inverse() * mid
