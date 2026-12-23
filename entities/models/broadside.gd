extends ChampionModel
## Broadside, Marksman (Castellan): a tall gunnery officer in a long navy
## greatcoat over a sealed pressure suit, with gold epaulettes and a helmet
## shaped like a two-pointed admiral's hat. She carries a short brass ship's
## cannon at the hip on a shoulder strap and five shells in a rack across her
## back; every shell she has fired is missing from the rack.
## Idle: the cannon low at her right hip, both hands on it. Walk: a level,
## unhurried stride with the coat swinging. Attack: the cannon slams back and
## the muzzle climbs. Reload: the breech opens and her left hand feeds it from
## the rack. Q Both Sides turns side-on with the cannon across the aim;
## W Fresh Rack swings the rack round to the breech and slams it in; E Hard To
## Port is a low sideways slide; R Rolling Barrage plants her feet and drops
## one arm for every row. Death: she goes down on her back and the cannon
## rolls off beside her.

const GOLD := Color(1.0, 0.71, 0.18)
## Half an arm, shoulder to elbow and elbow to wrist (m).
const HALF_ARM := 0.32
## The cannon's place on her hip (torso space); its barrel runs along +Z.
const GUN_AT := Vector3(-0.285, 0.12, 0.02)
## Where the hands hold it (gun space): the upright bar of the rear handle
## and the bar of the carrying handle on top.
const GRIP_R := Vector3(0.0, 0.0, -0.43)
const GRIP_L := Vector3(0.0, 0.185, 0.29)
## The wrist sits this far from the middle of each fist (gun space).
const WRIST_R := Vector3(0.0, 0.03, -0.085)
const WRIST_L := Vector3(0.045, 0.075, -0.035)
## Which way each elbow points when the hands are on the cannon.
const ELBOW_R := Vector3(-0.75, 0.1, -0.7)
const ELBOW_L := Vector3(0.85, -0.45, -0.25)
## How far side-on she stands (radians): right shoulder back.
const BLADE := 0.42
const RACK_AT := Vector3(0.0, 0.43, -0.215)
const SHELLS := 5
## Seconds between two rows of Rolling Barrage, and how long she calls it.
const ROW_TIME := 0.333
const CALL_LEN := 2.0

var _gun: Node3D
var _breech: Node3D
var _rack: Node3D
var _shells: Array[Node3D] = []
## A shell in her left hand while she loads.
var _loader: Node3D
var _coat_l: Node3D
var _coat_r: Node3D
var _coat_b: Node3D
## The sculpted arms bend at the elbow (hold_gun): each sleeve hangs from
## _reach_*, each forearm from _fore_* and each glove from _palm_*, all in
## torso space.
var _reach_l: Node3D
var _fore_l: Node3D
var _palm_l: Node3D
var _reach_r: Node3D
var _fore_r: Node3D
var _palm_r: Node3D
var _muzzle_mat: StandardMaterial3D
## How far each arm is off the cannon (0 on it, 1 free), and the free pose.
var _loose_l := 0.0
var _loose_r := 0.0
var _free_l := Vector3.ZERO
var _free_r := Vector3.ZERO
## Shells in the rack and the reload (0..1, or -1 when she isn't loading). The
## kit sets both every frame through show_rack(); on a model without a kit
## (menus, art tools) the rack stays full.
var _loaded := SHELLS
var _reload := -1.0
## The breech's heat after a shot, for the glow in the muzzle.
var _heat := 0.0
## Fresh Rack's glow in the muzzle, 0 to 1.
var _hot := 0.0
## Which way she slides on Hard To Port: 1 to her left, -1 to her right.
var _slide := 1.0
var _last_at := Vector3.INF
## Wide feet and a low body while Rolling Barrage lasts (0..1).
var _calling := 0.0
## Seconds between two rows of the barrage (the kit sets it: more rows, shorter).
var row_time := ROW_TIME


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 1.0, "hip_w": 0.105, "leg_w": 0.13, "torso_w": 0.40, "torso_h": 0.48, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.11, "arm_len": HALF_ARM * 2.0})
	stride = 0.5
	lean = 0.08
	motion_style({
		"breath_rate": 1.9, "breath": 0.9, "sway_rate": 0.9, "sway": 0.5,
		"fidget": "chest", "fidget_every": 8.0, "fidget_len": 2.4, "bounce": 0.25,
		"hip_roll": 0.15, "swagger": 0.8, "nod": -0.3, "crouch": 0.1, "atk_lean": 0.0,
		"atk_recoil": 0.9, "atk_twist": 0.0, "atk_follow": 2.8, "cast_snap": 3.0, "cast_accent": "lean",
		"cast_amp": 0.4,
	})
	var brass := DarkRelay.hull_mat(Color("C9923A"))
	_muzzle_mat = DarkRelay.glow_mat(GOLD, 0.9)
	# Block version, drawn only without the sculpted mesh.
	part(cyl(0.3, 0.38, 0.62, 12), mat_hull, Vector3(0, -0.3, -0.02), Vector3.ZERO, Vector3.ONE, hips)
	part(box(0.36, 0.05, 0.27), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.62, 0.2, 0.08), mat_hull, Vector3(0, 0.22, 0.0), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.12, 12), _muzzle_mat, Vector3(0, 0, 0.07), Vector3.ZERO, Vector3.ONE, head)
	_gun = pivot(GUN_AT, torso)
	part(cyl(0.1, 0.12, 1.16, 14), brass, Vector3(0, 0, 0.27), Vector3(90, 0, 0), Vector3.ONE, _gun)
	part(cyl(0.07, 0.07, 0.02, 14), _muzzle_mat, Vector3(0, 0, 0.85), Vector3(90, 0, 0), Vector3.ONE, _gun)
	_rack = pivot(RACK_AT, torso)
	part(box(0.62, 0.05, 0.05), mat_trim, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, _rack)
	for i in SHELLS:
		var shell := pivot(Vector3(-0.25 + 0.125 * i, 0, -0.04), _rack)
		shell.rotation.z = (2 - i) * 0.07
		part(cyl(0.02, 0.042, 0.32, 10), brass, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, shell)
		_shells.append(shell)
	_breech = pivot(Vector3(0, 0.095, -0.24), _gun)
	_coat_l = pivot(Vector3(0.15, 0.0, 0.0), hips)
	_coat_r = pivot(Vector3(-0.15, 0.0, 0.0), hips)
	_coat_b = pivot(Vector3(0, 0.0, -0.13), hips)
	_reach_l = pivot(Vector3.ZERO, torso)
	_fore_l = pivot(Vector3.ZERO, torso)
	_palm_l = pivot(Vector3.ZERO, torso)
	_reach_r = pivot(Vector3.ZERO, torso)
	_fore_r = pivot(Vector3.ZERO, torso)
	_palm_r = pivot(Vector3.ZERO, torso)
	_loader = pivot(Vector3(0, -0.02, 0.0), _palm_l)
	_loader.visible = false


## The kit's state: shells in the rack, and the reload from 0 to 1 (below 0
## when she isn't loading). `hot`: Fresh Rack is on, and the barrel glows.
func show_rack(count: int, reload: float, hot := false) -> void:
	_loaded = count
	_reload = reload
	_hot = move_toward(_hot, float(hot), 0.05)


func on_attack() -> void:
	super.on_attack()
	_heat = 1.0


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	if cast_key == "R":
		cast_len = CALL_LEN
	elif cast_key == "Q":
		_heat = 1.0


## Rolling Barrage ended early.
func stop_calling() -> void:
	if cast_key == "R" and cast_pulse > 0.12:
		cast_pulse = 0.12


func on_revive() -> void:
	super.on_revive()
	_reload = -1.0
	_loaded = SHELLS
	_heat = 0.0
	_hot = 0.0
	_calling = 0.0
	_last_at = Vector3.INF


func _pose(delta: float) -> void:
	pose_humanoid()
	_heat = move_toward(_heat, 0.0, delta * 1.6)
	_watch_slide()
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var breath := sin(time * 1.9) * still
	_loose_l = 0.0
	_loose_r = 0.0
	_free_l = Vector3(-0.35, 0.0, 0.18)
	_free_r = Vector3(0.1, 0.0, -0.15)
	_rack.position = RACK_AT
	_rack.rotation = Vector3.ZERO
	_breech.rotation = Vector3.ZERO
	_loader.visible = false
	_gun.position = GUN_AT
	_gun.rotation = Vector3.ZERO
	# She stands side-on behind the cannon, eyes level and ahead.
	var aim := ease01(windup_blend)
	var age := (1.0 - attack_kick) / (motion.atk_follow if motion != null else 4.0)
	aim = maxf(aim, 1.0 - ease01((age - 0.16) / 0.25)) if attack_kick > 0.0 else aim
	var blade := lerpf(BLADE, BLADE + 0.12, aim)
	torso.rotation.y -= blade
	head.rotation.y += blade * 0.95
	head.rotation.x -= torso.rotation.x * 0.7
	# Low at the hip; level to fire. The kick comes once the shell is out.
	var kick := ease01((age - 0.06) / 0.05) * (1.0 - ease01((age - 0.12) / 0.24)) if attack_kick > 0.0 else 0.0
	var pitch := lerpf(0.10 + 0.05 * run + 0.012 * breath, 0.0, aim) - 0.30 * kick
	_gun.rotation = Vector3(pitch, blade, 0.0)
	_gun.position += Vector3(0.0, 0.006 * breath + 0.012 * gait_wave(), 0.0) + Basis(Vector3.UP, blade) * Vector3(0, 0.02 * kick, -0.13 * kick)
	torso.rotation.x -= 0.10 * kick
	hips.position.z -= 0.05 * kick
	_coat(run, kick)
	if not dying:
		_loading()
		if cast_pulse > 0.0:
			_cast_pose(blade)
		else:
			_calling = 0.0
	for i in _shells.size():
		_shells[i].visible = i < _loaded
	_muzzle_mat.emission_energy_multiplier = 0.9 + 3.2 * _heat * _heat + 0.6 * aim + 1.8 * _hot
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.1
	hold_gun()


## The coat's three panels swing behind the walk and fly up on a kick.
func _coat(run: float, kick: float) -> void:
	var swish := sin(gait_phase - 0.7) * run
	var air := sin(time * 1.3) * 0.02
	_coat_l.rotation = Vector3(0.10 * run + 0.07 * swish + 0.10 * kick, 0.0, 0.05 * run + air + 0.05 * kick)
	_coat_r.rotation = Vector3(0.10 * run - 0.07 * swish + 0.10 * kick, 0.0, -0.05 * run + air - 0.05 * kick)
	_coat_b.rotation = Vector3(0.20 * run + 0.05 * absf(swish) + 0.16 * kick, 0.0, 0.08 * swish + air)


## The reload: the breech drops open, her left hand goes back to the rack,
## brings a shell round to the breech, and the breech snaps shut.
func _loading() -> void:
	if _reload < 0.0:
		return
	var t := clampf(_reload, 0.0, 1.0)
	var open := ease01(t / 0.12) * (1.0 - ease01((t - 0.86) / 0.08))
	_breech.rotation.x = -1.5 * open
	# Two trips to the rack; the last stroke rams the breech shut.
	var trip := fposmod(t * 2.0, 1.0)
	var back := ease01(trip / 0.34) * (1.0 - ease01((trip - 0.46) / 0.34))
	var off := ease01(t / 0.10) * (1.0 - ease01((t - 0.90) / 0.10))
	_loose_l = off
	_free_l = Vector3(lerpf(-0.55, 0.55, back), lerpf(0.0, -0.3, back), lerpf(-0.62, 0.1, back))
	_loader.visible = off > 0.5 and trip > 0.4 and trip < 0.86
	_gun.rotation.x -= 0.16 * open
	var ram := sin(PI * clampf((t - 0.84) / 0.10, 0.0, 1.0))
	_gun.position.y -= 0.03 * ram
	head.rotation.y -= 0.35 * open
	head.rotation.x += 0.22 * open
	torso.rotation.y += 0.10 * open * (1.0 - back) - 0.08 * back


## The ability poses, over the walk and idle.
func _cast_pose(blade: float) -> void:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Both Sides: she turns side-on, so the cannon lies straight across
			# the aim, and takes the kick along the line of fire.
			var turn := ease01(t / 0.14) * (1.0 - ease01((t - 0.62) / 0.38))
			var jolt := ease01((t - 0.10) / 0.06) * (1.0 - ease01((t - 0.18) / 0.4))
			hips.rotation.y -= 1.15 * turn
			torso.rotation.y -= (PI * 0.5 - 1.15) * turn
			head.rotation.y += 1.25 * turn
			leg_l.rotation.x -= 0.32 * turn
			leg_r.rotation.x += 0.32 * turn
			hips.position.y -= 0.06 * turn
			_gun.rotation.x = lerpf(_gun.rotation.x, 0.0, turn) - 0.14 * jolt
			_gun.position += Basis(Vector3.UP, blade) * Vector3(0, 0, -0.12 * jolt)
			_coat_l.rotation.z += 0.5 * jolt
			_coat_r.rotation.z -= 0.5 * jolt
			_coat_b.rotation.x += 0.35 * jolt
		"W":
			# Fresh Rack: the whole rack swings off her back, round her right
			# side to the open breech, and slams home.
			var out := ease01(t / 0.30) * (1.0 - ease01((t - 0.60) / 0.36))
			var slam := sin(PI * clampf((t - 0.30) / 0.16, 0.0, 1.0))
			var around := Basis(Vector3.UP, 1.05 * out)
			_rack.position = around * (RACK_AT + Vector3(0, -0.10 * out, -0.16 * out))
			_rack.rotation = Vector3(0.0, 1.05 * out, -0.5 * out)
			_breech.rotation.x = -1.5 * out
			_loose_l = maxf(_loose_l, 0.0)
			torso.rotation.y += 0.38 * out * w - 0.55 * slam * w
			hips.position.y -= 0.05 * slam
			_gun.rotation.x -= 0.22 * out * w - 0.30 * slam * w
			head.rotation.y -= 0.6 * out * w
			head.rotation.x += 0.25 * out * w
		"E":
			# Hard To Port: a low slide on one long leg, leaning away from the
			# way she goes, the coat streaming after her.
			var low := ease01(t / 0.16) * (1.0 - ease01((t - 0.62) / 0.36))
			hips.position.y -= 0.24 * low
			hips.position.x += 0.10 * _slide * low
			hips.rotation.z += 0.30 * _slide * low
			torso.rotation.z -= 0.20 * _slide * low
			head.rotation.z -= 0.10 * _slide * low
			leg_l.rotation.z += (0.55 if _slide > 0.0 else 0.20) * low - 0.30 * _slide * low
			leg_r.rotation.z -= (0.55 if _slide < 0.0 else 0.20) * low + 0.30 * _slide * low
			_coat_l.rotation.z += 0.75 * low if _slide < 0.0 else -0.12 * low
			_coat_r.rotation.z -= 0.75 * low if _slide > 0.0 else -0.12 * low
			_coat_b.rotation.z -= 0.45 * _slide * low
			_coat_b.rotation.x += 0.2 * low
		"R":
			# Rolling Barrage: feet planted wide, left arm up; it drops for
			# every row and climbs again.
			_calling = ease01(t / 0.08) * (1.0 - ease01((t - 0.90) / 0.10))
			var beat := fposmod(t * cast_len, row_time) / row_time
			var drop := ease01(beat / 0.26) * (1.0 - ease01((beat - 0.42) / 0.5))
			_loose_l = _calling
			_free_l = Vector3(lerpf(-3.0, -1.55, drop), 0.0, lerpf(0.12, -0.12, drop))
			leg_l.rotation.x -= 0.34 * _calling
			leg_r.rotation.x += 0.30 * _calling
			leg_l.rotation.z += 0.10 * _calling
			leg_r.rotation.z -= 0.10 * _calling
			hips.position.y -= 0.07 * _calling
			torso.rotation.y += 0.16 * drop * _calling
			torso.rotation.x += (0.10 * drop - 0.10) * _calling
			head.rotation.x -= (0.12 - 0.10 * drop) * _calling
			_gun.rotation.x -= 0.20 * _calling
			_coat_b.rotation.x += (0.14 + 0.14 * drop) * _calling
			_coat_l.rotation.z += 0.10 * _calling
			_coat_r.rotation.z -= 0.10 * _calling


## Which side she is moving to, from the ground she covers.
func _watch_slide() -> void:
	if not is_inside_tree():
		return
	var at := global_position
	if _last_at != Vector3.INF:
		var moved := global_basis.orthonormalized().inverse() * (at - _last_at)
		if absf(moved.x) > 0.02 and absf(moved.x) > absf(moved.z) * 0.7 and moved.length() < 2.0:
			_slide = signf(moved.x)
	_last_at = at


## Puts both hands on the cannon where it is now; an arm that is loose hangs
## in its free pose instead. GunAim calls this again after it levels the gun.
func hold_gun() -> void:
	_hold(arm_l, hand_l, _reach_l, _fore_l, _palm_l, GRIP_L, WRIST_L, ELBOW_L, _loose_l, _free_l, _grip_basis_l())
	_hold(arm_r, hand_r, _reach_r, _fore_r, _palm_r, GRIP_R, WRIST_R, ELBOW_R, _loose_r, _free_r, _grip_basis_r())


## A fist on a bar: its Z runs along the bar and its Y back to the wrist.
static func _fist_basis(bar: Vector3, wrist: Vector3) -> Basis:
	var z := bar.normalized()
	var y := (wrist - z * wrist.dot(z)).normalized()
	return Basis(y.cross(z), y, z)


func _grip_basis_l() -> Basis:
	return _fist_basis(Vector3(0, 0, -1), WRIST_L)


func _grip_basis_r() -> Basis:
	return _fist_basis(Vector3(0, 1, 0), WRIST_R)


func _hold(arm: Node3D, hand: Node3D, reach: Node3D, fore: Node3D, palm: Node3D, grip: Vector3, wrist_off: Vector3, out: Vector3, loose: float, free: Vector3, fist: Basis) -> void:
	var from := arm.position
	var gun := _gun.transform
	# On the cannon.
	var held := Transform3D(gun.basis * fist, gun * grip)
	var wrist := gun * (grip + wrist_off)
	var pole := out
	if loose > 0.0:
		# Free: the straight arm's line, the elbow relaxed a little.
		var turn := Basis.from_euler(free)
		var hang := from + turn * Vector3(0, -HALF_ARM * 1.93, 0)
		var open := Transform3D(turn, hang + turn * Vector3(0, -0.07, 0))
		held = held.interpolate_with(open, loose)
		wrist = wrist.lerp(hang, loose)
		pole = out.lerp(turn * Vector3(0, 0, -1), loose)
	var full := HALF_ARM * 1.99
	var d := maxf(from.distance_to(wrist), 0.08)
	var dir := (wrist - from) / d
	if d > full:
		# The shoulder gives a little, then the hand comes off the bar.
		from += dir * minf(d - full, 0.06)
		if d - full > 0.06:
			var short := dir * (d - full - 0.06)
			wrist -= short
			held.origin -= short
		d = full
	var side := (pole - dir * pole.dot(dir)).normalized()
	var elbow := from + dir * d * 0.5 + side * sqrt(maxf(HALF_ARM * HALF_ARM - d * d * 0.25, 0.0))
	reach.transform = Transform3D(_limb_basis(from - elbow, side), from)
	fore.transform = Transform3D(_limb_basis(elbow - wrist, side), elbow)
	palm.transform = held
	# The plain arm follows, for whatever else asks where the hand is.
	arm.basis = Basis(Quaternion(Vector3.DOWN, (held.origin - arm.position).normalized()))
	hand.position = Vector3(0, -(held.origin - arm.position).length(), 0)


## +Y up the limb, +Z toward the side the elbow points to.
static func _limb_basis(up: Vector3, side: Vector3) -> Basis:
	var y := up.normalized()
	var x := y.cross(side).normalized()
	return Basis(x, y, x.cross(y))


## Death: her hands come off and the cannon drops and rolls to her right.
func _death_extra(d: float) -> void:
	var release := ease01((d - 0.12) / 0.3)
	var fall := ease01((d - 0.16) / 0.42)
	_loose_l = release
	_loose_r = release
	# Her arms fall open on the floor.
	_free_l = arm_l.rotation.lerp(Vector3(0.25, 0.0, 0.95), fall)
	_free_r = arm_r.rotation.lerp(Vector3(0.25, 0.0, -0.95), fall)
	# Resting place in model space, on the floor beside her.
	var chest := hips.transform * torso.transform
	var held := chest * _gun.transform
	var rest := Transform3D(Basis(Vector3.UP, -0.15) * Basis(Vector3.BACK, 0.5 * fall), Vector3(-0.66, 0.13, -0.80))
	# The body tips back about its feet: undo that so the cannon stays level.
	var lying := transform.basis.orthonormalized().inverse()
	rest = Transform3D(lying, lying * -Vector3(0, position.y, 0)) * rest
	var at := held.interpolate_with(rest, fall)
	_gun.transform = chest.affine_inverse() * at
	_coat_l.rotation = Vector3(0, 0, 0.30 * fall)
	_coat_r.rotation = Vector3(0, 0, -0.30 * fall)
	_coat_b.rotation = Vector3(-0.1 * fall, 0, 0)
	_muzzle_mat.emission_energy_multiplier = 0.9 * (1.0 - fall)
	hold_gun()
