extends ChampionModel
## Spall, Marksman: a lanky ore miner in a striped hazard suit and a round
## helmet with a violet-fogged visor, holding a mining rifle longer than he is
## tall with a nebula crystal round glowing at the muzzle. Violet dust puffs
## from his suit joints; the rifle kicks back on each shot. Idle: now and
## then he lets go of the barrel to wipe the dust off his visor. Each spell
## has its own hand-made pose:
##   Q Crystal Shot: cheek down on the stock, rifle pushed out level; the
##                   shot slams it back into his shoulder and he rocks back
##                   a step.
##   W Kickback: muzzle turned down at the ground ahead, and the blast throws
##               him up and back, legs swinging out in front.
##   E Hot Seam: rifle swung up onto his right shoulder, muzzle back, leaning
##               into a run with the free arm pumping; the crystal runs hot.
##   R Mother Lode: a wide squat with the rifle stood straight up, firing
##                  into the sky; the recoil drives him down and the dust
##                  bursts off his suit.
## Death: the rifle slides out of his hands and rolls away, the crystal
## flickering out.

## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.12

## Where each hand holds the rifle (in its own space: the middle of the pistol
## grip and of the side handle), how far each hand is from its shoulder (the
## sculpted arms are built bent), and the shoulders.
const GRIP_R := Vector3(0, -0.115, 0.12)
const GRIP_L := Vector3(0, -0.115, 0.30)
const REACH_R := 0.39
const REACH_L := 0.575
const SHOULDER := Vector3(0.235, 0.65, 0)
## How far a shoulder gives to keep its hand on the grip.
const SHOULDER_GIVE := 0.11
## Arm length from humanoid() below.
const ARM := 0.62
## How far the stock slides into the rifle on its recoil buffer.
const BUFFER := 0.1
var _gun: Node3D
## Sculpted mesh pivots: the gloves (they turn with the wrists, so each hand
## keeps hold of its grip), the stock on its recoil buffer, and what hangs from
## the belt: paid contracts, the ore sack and a dust rag.
var _fist_r: Node3D
var _fist_l: Node3D
var _butt: Node3D
var _tags: Node3D
var _sack: Node3D
var _rag: Node3D
var _crystal_mat: StandardMaterial3D
var _dust: Array[MeshInstance3D] = []
var _crystal: MeshInstance3D

## How much the left hand holds the rifle this frame (it wipes his visor).
var _left := 1.0

const GUN_REST := Vector3(-0.12, 0.55, 0.18)
## Where each dust puff starts (suit joints), in model space.
const DUST_AT: Array[Vector3] = [Vector3(-0.12, 1.0, -0.05), Vector3(0.12, 1.0, -0.05),
	Vector3(-0.2, 1.45, -0.05), Vector3(0.2, 1.45, -0.05), Vector3(0.0, 0.55, -0.05)]


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 1.02, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.38, "torso_h": 0.56, "torso_d": 0.24, "head_r": 0.17, "arm_w": 0.09, "arm_len": 0.62})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["shoulders", "thighs", "bands"])
	stride = 0.6
	# Motion: a slow miner's breath and a long, loping walk, head bobbing;
	# now and then he glances back over his shoulder, muzzle dipping. The
	# rifle kicks him back hard; every spell sways him
	# off to the side.
	motion_style({
		"breath_rate": 1.8, "breath": 1.0, "sway_rate": 0.7, "sway": 1.1,
		"fidget": "glance", "fidget_every": 10.0, "fidget_len": 2.2, "bounce": 0.3,
		"hip_roll": 0.4, "swagger": 0.9, "nod": 0.3, "tilt": 0.4, "atk_recoil": 0.9,
		"atk_follow": 3.4, "cast_snap": 2.3, "cast_accent": "sway", "cast_amp": 1.0,
	})
	# Helmet visor fogged violet.
	part(sphere(0.12, 10), glass_mat(DarkRelay.NEBULA, 0.75, 1.3), Vector3(0, 0, 0.09), Vector3.ZERO, Vector3(1.1, 0.8, 0.6), head)
	# Hazard chevrons across the chest.
	for i in 3:
		part(box(0.08, 0.025, 0.02), mat_tint, Vector3(-0.1 + i * 0.1, 0.62, 0.13), Vector3(0, 0, 40), Vector3.ONE, torso)
	part(box(0.4, 0.04, 0.26), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The long rifle, held at the shoulder.
	_gun = pivot(GUN_REST, torso)
	part(box(0.09, 0.1, 1.9), mat_hull, Vector3(0, 0, 0.6), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.14, 0.16, 0.38), mat_trim, Vector3(0, -0.04, -0.2), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.025, 0.025, 1.6), mat_team, Vector3(0.05, 0.03, 0.6), Vector3.ZERO, Vector3.ONE, _gun)
	# Muzzle brake, shoulder stock, pistol grip, magazine and scope.
	part(box(0.19, 0.17, 0.18), mat_trim, Vector3(0, 0, 1.45), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.1, 0.24, 0.36), mat_trim, Vector3(0, -0.06, -0.54), Vector3(8, 0, 0), Vector3.ONE, _gun)
	part(box(0.06, 0.15, 0.06), mat_hull, Vector3(0, -0.15, 0.34), Vector3(-15, 0, 0), Vector3.ONE, _gun)
	part(box(0.08, 0.24, 0.12), mat_trim, Vector3(0, -0.17, 0.18), Vector3(10, 0, 0), Vector3.ONE, _gun)
	part(cyl(0.05, 0.05, 0.34, 10), mat_trim, Vector3(0, 0.13, 0.18), Vector3(90, 0, 0), Vector3.ONE, _gun)
	_crystal_mat = glass_mat(DarkRelay.NEBULA.lightened(0.3), 0.9, 2.0)
	_crystal = part(prism(0.1, 0.16, 0.1), _crystal_mat, Vector3(0, 0, 1.6), Vector3(90, 0, 0), Vector3.ONE, _gun)
	# Dust at the joints.
	var dust_mat := glass_mat(DarkRelay.NEBULA.lightened(0.2), 0.5, 1.0)
	for i in 5:
		_dust.append(part(sphere(0.035, 6), dust_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self))
	_fist_r = pivot(Vector3(0, ARM - REACH_R, 0), hand_r)
	_fist_l = pivot(Vector3(0, ARM - REACH_L, 0), hand_l)
	_butt = pivot(Vector3.ZERO, _gun)
	_tags = pivot(Vector3(0.155, 0.1, 0.085), torso)
	_sack = pivot(Vector3(0.125, 0.09, -0.115), torso)
	_rag = pivot(Vector3(-0.1, 0.075, -0.125), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_gun.position = GUN_REST + Vector3(0, 0, -attack_kick * 0.12)
	_gun.rotation = Vector3(-attack_kick * 0.15, 0, 0)
	# The muzzle dips while he glances back (his idle flourish).
	_gun.rotation.x += 0.1 * flourish()
	# Both hands hold the rifle (_hold below); `left` is how much the left one
	# does, and arm_l's own rotation is where it goes when it lets go.
	var left := 1.0
	_crystal.visible = true
	var glow := 2.0 + windup_blend * 2.0 + attack_kick * 3.0
	var puff := 1.0
	# Idle: every so often he lets go of the barrel and wipes the dust off
	# his visor with the back of the glove; the muzzle dips a little.
	var cycle := fmod(time, 6.5)
	var wipe := sin(PI * clampf((cycle - 4.8) / 1.1, 0.0, 1.0)) * idle_weight() * (1.0 - windup_blend)
	if cast_pulse > 0.0:
		wipe *= 1.0 - cast_env()
	if dying:
		wipe = 0.0
	if wipe > 0.0:
		left = 1.0 - wipe
		arm_l.position = SHOULDER
		reach_for(arm_l, Vector3(-0.1 + 0.09 * sin(time * 9.0), 0.93, 0.4))
		_gun.rotation.x += 0.14 * wipe
		head.rotation.x -= 0.12 * wipe
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Crystal Shot: cheek down on the stock, rifle pushed out
				# level; the shot slams it back and he rocks back a step.
				var aim := ease01(t / 0.05)
				var kick := ease01((t - 0.05) / 0.04) * (1.0 - ease01((t - 0.15) / 0.45))
				_gun.position.z += (0.06 * aim - 0.26 * kick) * w
				_gun.rotation.x -= 0.42 * kick * w
				head.rotation.z += 0.28 * aim * w
				head.rotation.x += 0.15 * aim * w
				torso.rotation.y += 0.15 * aim * w
				torso.rotation.x -= 0.16 * kick * w
				leg_r.rotation.x += 0.3 * kick * w
				leg_l.rotation.x -= 0.12 * kick * w
				glow += (6.0 * aim * (1.0 - ease01((t - 0.06) / 0.2))) * w
			"W":
				# Kickback: muzzle turned down at the ground ahead; the blast
				# throws him up and back with his legs swinging out in front.
				var aim := ease01(t / 0.05)
				var blast := sin(PI * clampf((t - 0.05) / 0.7, 0.0, 1.0))
				_gun.rotation.x += 0.6 * aim * w
				hips.position.y += 0.22 * blast * w
				torso.rotation.x -= 0.35 * blast * w
				leg_l.rotation.x -= 0.55 * blast * w
				leg_r.rotation.x -= 0.3 * blast * w
				head.rotation.x += 0.2 * aim * w
				glow += 5.0 * (1.0 - ease01((t - 0.06) / 0.25)) * aim * w
				puff = 1.0 + 1.5 * blast * w
			"E":
				# Hot Seam: rifle swung up onto the right shoulder, muzzle
				# back, leaning into a run with the free arm pumping; the
				# crystal runs hot.
				var sling := ease01(t / 0.1)
				var k := sling * w
				_gun.position = _gun.position.lerp(Vector3(-0.3, 0.37, 0.33), k)
				_gun.rotation.x = lerpf(_gun.rotation.x, -2.2, k)
				# Shares the arm with a visor wipe that starts as the run ends.
				var pump := Quaternion.from_euler(Vector3(-0.8 + 0.6 * sin(t * 30.0), 0.0, 0.2))
				arm_l.rotation = arm_l.quaternion.slerp(pump, k / maxf(k + wipe, 0.001)).get_euler() if wipe > 0.0 else pump.get_euler()
				left = minf(left, 1.0 - k)
				torso.rotation.x += 0.3 * k
				leg_l.rotation.x -= 0.38 * k
				leg_r.rotation.x += 0.3 * k
				glow += 4.0 * w
				puff = 1.0 + 1.0 * w
			"R":
				# Mother Lode: a wide squat with the rifle stood straight up,
				# firing into the sky; the recoil drives him down and the dust
				# bursts off his suit.
				var raise := ease01(t / 0.08)
				var kick := ease01((t - 0.09) / 0.04) * (1.0 - ease01((t - 0.2) / 0.5))
				var k := raise * w
				_gun.position = _gun.position.lerp(Vector3(-0.08, 0.5 - 0.12 * kick, 0.45), k)
				_gun.rotation.x = lerpf(_gun.rotation.x, -1.45 + 0.1 * kick, k)
				# Rolled over, so both grips face him.
				_gun.rotation.z = lerpf(_gun.rotation.z, PI, k)
				leg_l.rotation.z = 0.32 * k
				leg_r.rotation.z = -0.32 * k
				leg_l.rotation.x -= 0.15 * k
				leg_r.rotation.x += 0.15 * k
				hips.position.y -= (0.1 + 0.08 * kick) * k
				torso.rotation.x += 0.08 * kick * w
				head.rotation.x -= 0.5 * k
				glow += 8.0 * kick * w + 2.0 * w
				puff = 1.0 + 2.5 * kick * w
		_plant_feet()
	# Whatever the pose did with the rifle, the hands stay on it (the left one
	# runs free in Hot Seam), and the stock stays at his shoulder as it kicks.
	_left = left
	hold_gun()
	_hang()
	_butt.position.z = clampf(GUN_REST.z - _gun.position.z, 0.0, BUFFER)
	_crystal_mat.emission_energy_multiplier = glow
	for i in _dust.size():
		var dt := fmod(time * 0.8 + i * 0.21, 1.0)
		_dust[i].position = DUST_AT[i] + Vector3(0, dt * 0.4, -dt * 0.2) * puff
		_dust[i].scale = Vector3.ONE * (1.0 - dt) * 1.4 * puff


## The gear on his belt hangs straight down however far he leans.
func _hang() -> void:
	for gear: Node3D in [_tags, _sack, _rag]:
		gear.rotation.x = -torso.rotation.x * 0.85


## Both hands on the rifle wherever it points (GunAim turns it for a shot).
func hold_gun() -> void:
	_hold(arm_r, -1.0, _fist_r, GRIP_R, REACH_R)
	_hold(arm_l, 1.0, _fist_l, GRIP_L, REACH_L, _left)


## Turns `arm` so its hand is on `grip` of the rifle, and its glove so the
## fingers stay round the grip; when the rifle is nearer or farther than the
## arm reaches, the shoulder gives a little. `w` 0 leaves the arm as posed;
## both hands let go as he dies.
func _hold(arm: Node3D, side: float, fist: Node3D, grip: Vector3, reach: float, w := 1.0) -> void:
	if dying:
		w *= 1.0 - ease01(death_t / 0.2)
	var at := Vector3(SHOULDER.x * side, SHOULDER.y, SHOULDER.z)
	var d := _gun.transform * grip - at
	arm.position = at + d.normalized() * clampf(d.length() - reach, -SHOULDER_GIVE, SHOULDER_GIVE) * w
	reach_for(arm, _gun.transform * grip, w)
	# A free hand keeps the wrist it has with the rifle at rest.
	var loose := Quaternion(Vector3.DOWN, (GUN_REST + grip - at).normalized()).inverse()
	fist.quaternion = loose.slerp(arm.quaternion.inverse() * _gun.quaternion, w)


## Death: the rifle slides out of his hands and rolls off to his right, the
## crystal at its muzzle flickering out.
func _death_extra(d: float) -> void:
	_hang()
	var slip := ease01((d - 0.1) / 0.45)
	_gun.position = GUN_REST + Vector3(-0.35 * slip, 0.12 * slip, -0.1 * slip)
	_gun.rotation = Vector3(1.2 * slip, 0.0, 0.6 * slip)
	_crystal.visible = d < 0.4 or fmod(d * 9.0, 1.0) < 0.5 and d < 0.85


## Keeps both feet on or above the floor: the legs have no knees, so a
## crouch has to come from spreading them; this lifts the hips back up by
## however far the lowest straight leg would reach below the ground.
func _plant_feet() -> void:
	hips.position.y = maxf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)))


## The hip height that keeps this leg's whole foot block on or above the
## floor: every corner of it (toe, heel and both sides, from the humanoid()
## foot size), not just the ankle, so a leg swung forward or out never
## sinks its toe into the floor.
func _leg_reach(leg: Node3D) -> float:
	var b := leg.basis
	var lowest := 0.0
	for i in 4:
		var c := Vector3((0.525 if i & 1 else -0.525) * FOOT_LEG_W, -hip_height, (1.25 if i & 2 else -0.55) * FOOT_LEG_W)
		lowest = minf(lowest, (b * c).y)
	return -lowest - leg.position.y
