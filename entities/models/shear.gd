extends ChampionModel
## Shear, Fighter: a lean, forward-leaning figure in a flipped-down welding
## mask with a narrow slit, a long plasma saw blade along the extended right
## forearm with a hot magenta edge, and sparks trailing behind it. The blade
## slashes across on an attack, and each ability has its own pose:
##   Q Spin Cut: drops into a wide crouch and whirls one full turn with the
##               blade held out flat and low, the free arm tucked in.
##   W Finishing Cut: the blade raised straight up overhead, gripped at the
##                    wrist by the free hand, head back, glowing white-hot.
##   E Cutting Torch Dash: launched forward low and flat, free arm reaching
##                         ahead and the blade trailing behind like a torch.
## Items and spells get a short forward lunge. Death: the blade sputters
## out, the sparks die and the welding mask flips up as Shear falls.
##
## Molten Breach (R) has its own two-part move: while R is held the body
## sinks into a braced crouch, the saw arm cocks back low and shudders, the
## blade heats from yellow to white and the sparks spray harder as the
## charge fills; on release Shear rams forward head down with the blade
## thrust straight ahead, held for as long as the charge runs.

## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.13

var _blade_mat: StandardMaterial3D
var _sparks: Array[MeshInstance3D] = []
var _mask: Node3D
var _edge: MeshInstance3D
## Cloth and trinkets for animation: the two leaves of the split apron (each
## strapped to its own thigh), and on the hips the two jacket tails and the
## ring of hull tags. Turn one to swing it; the legs carry the cloth along.
var _apron_l: Node3D
var _apron_r: Node3D
var _tail_l: Node3D
var _tail_r: Node3D
var _tags: Node3D
## 0..1: how far into the rev crouch, and into the ram, Molten Breach is.
var _rev := 0.0
var _ram := 0.0
## How full the rev is (0..1), and seconds held (for puppets).
var _rev_fill := 0.0
var _rev_t := 0.0


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	death_side = -1.0
	humanoid({"hip": 0.95, "hip_w": 0.12, "leg_w": 0.13, "torso_w": 0.4, "torso_h": 0.55, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1, "arm_len": 0.6})
	livery(["shoulders", "shins"])
	lean = 0.25
	# Motion: quick, shallow breaths and a low, prowling crouch with the head
	# held level; now and then she hunches and flips the mask up to peer
	# ahead. Slashes whip through fast; every spell knocks her back a touch.
	motion_style({
		"breath_rate": 2.8, "breath": 0.8, "sway_rate": 1.5, "sway": 0.6,
		"fidget": "hunch", "fidget_every": 7.0, "fidget_len": 1.8, "bounce": 0.1,
		"hip_roll": 0.2, "swagger": 1.2, "nod": -0.3, "crouch": 0.5, "atk_lean": 0.4,
		"atk_twist": 0.55, "atk_follow": 3.35, "cast_snap": 2.25, "cast_accent": "recoil",
		"cast_amp": 0.42,
	})
	# Welding mask with a narrow slit.
	part(box(0.26, 0.3, 0.26), mat_hull, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, head)
	# The mask plate hangs from a hinge at the brow so it can flip up.
	_mask = pivot(Vector3(0, 0.13, 0.13), head)
	part(box(0.24, 0.26, 0.04), mat_trim, Vector3(0, -0.14, 0.01), Vector3(-8, 0, 0), Vector3.ONE, _mask)
	part(box(0.16, 0.022, 0.03), mat_core, Vector3(0, -0.1, 0.035), Vector3.ZERO, Vector3.ONE, _mask)
	part(box(0.41, 0.04, 0.25), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Saw housing on the forearm and the long plasma blade.
	part(box(0.16, 0.3, 0.16), mat_trim, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	_blade_mat = DarkRelay.glow_mat(tint, 2.0)
	part(box(0.03, 0.95, 0.2), mat_hull, Vector3(-0.07, -0.2, -0.04), Vector3.ZERO, Vector3.ONE, hand_r)
	_edge = part(box(0.035, 0.95, 0.025), _blade_mat, Vector3(-0.07, -0.2, 0.06), Vector3.ZERO, Vector3.ONE, hand_r)
	# A clipped point, saw teeth along the back edge and a cooling collar at the housing.
	part(prism(0.2, 0.24, 0.03), mat_hull, Vector3(-0.07, -0.79, -0.04), Vector3(0, 90, 180), Vector3.ONE, hand_r)
	part(prism(0.04, 0.16, 0.035), _blade_mat, Vector3(-0.07, -0.75, 0.04), Vector3(0, 90, 180), Vector3.ONE, hand_r)
	for i in 6:
		part(prism(0.04, 0.09, 0.07), mat_trim, Vector3(-0.07, -0.55 + i * 0.12, -0.17), Vector3(-90, 0, 0), Vector3.ONE, hand_r)
	part(cyl(0.15, 0.15, 0.04, 16), mat_trim, Vector3(-0.07, 0.22, -0.04), Vector3(0, 0, 90), Vector3.ONE, hand_r)
	var spark_mat := DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.5), 3.0)
	for i in 5:
		_sparks.append(part(box(0.03, 0.03, 0.03), spark_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self))
	_apron_l = pivot(Vector3(-0.03, 0.13, 0.16), leg_l)
	_apron_r = pivot(Vector3(0.03, 0.13, 0.16), leg_r)
	_tail_l = pivot(Vector3(0.1, 0.13, -0.13), hips)
	_tail_r = pivot(Vector3(-0.1, 0.13, -0.13), hips)
	_tags = pivot(Vector3(-0.225, 0.12, 0.05), hips)


func _pose(delta: float) -> void:
	pose_humanoid()
	_track_breach(delta)
	# Her hunch flourish flips the welding mask up to peer ahead.
	_mask.rotation = Vector3(-0.9 * ease01(flourish() * 2.0), 0.0, 0.0)
	_edge.visible = true
	var own := cast_pulse > 0.0 and (cast_key == "Q" or cast_key == "W" or cast_key == "E")
	var lunge := 0.0 if own else ease01(cast_pulse * 1.5) * (1.0 - _ram)
	torso.rotation.x += 0.12 + lunge * 0.25
	arm_l.rotation = Vector3(-0.3 - step * 0.4, 0, 0.3)
	arm_r.rotation = Vector3(-1.35 - lunge * 0.2, -0.5 + windup_blend * -0.6 + attack_kick * 1.4, -0.1)
	if time > 0.0 and not dying:
		_work_stance()
		if cast_pulse <= 0.0 and _rev <= 0.0 and _ram <= 0.0 and (attack_kick > 0.0 or windup_blend > 0.0):
			# The saw runs along local -Y. Line it up on release, before
			# carrying the teeth across the target in the follow-through.
			var hit := ease01(attack_kick / 0.86)
			var wind := windup_blend * (1.0 - attack_kick)
			var draw := windup_blend * (1.0 - hit)
			var sweep := sin(PI * hit)
			_arm(arm_r, Vector3(-0.82, -1.12, -0.42), draw)
			hips.rotation.y = lerpf(hips.rotation.y, 0.0, hit)
			torso.rotation.y = lerpf(torso.rotation.y, 0.28 - 0.55 * (0.4 * attack_kick - 0.3 * wind), hit)
			torso.rotation.x = lerpf(torso.rotation.x, 0.76 - 0.4 * (0.12 * wind + 0.14 * attack_kick), hit)
			head.rotation.x -= 0.58 * hit
			_arm(arm_r, Vector3(-PI * 0.5 - 0.71, -0.25, 0.0), hit)
			arm_r.rotation.y += 0.34 * sweep
			_arm(arm_l, Vector3(0.68, 0, 0.59), hit)
			var plant := hit * (1.0 - move_blend)
			hips.position.z += 0.38 * plant
			leg_l.rotation.x += asin(0.38 * plant / hip_height)
			leg_r.rotation.x -= 0.31 * plant
			var floor_y := maxf(_leg_reach(leg_l), _leg_reach(leg_r))
			hips.position.y = lerpf(hips.position.y, floor_y, plant)
	var heat := 0.0
	var trail := 0.0
	if own:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Spin Cut: drops into a wide crouch and whirls one full turn
				# with the blade held out flat and low, free arm tucked in.
				var drop := ease01(t / 0.15)
				var turn := ease01(t / 0.63)
				var sweep := sin(PI * turn)
				hips.rotation.y += TAU * turn
				torso.rotation.y += 0.38 * sin(TAU * turn)
				head.rotation.y += 0.32 * sweep
				leg_l.rotation.z = 0.46 * drop * w
				leg_r.rotation.z = -0.46 * drop * w
				hips.position.y -= 0.1 * drop * w
				torso.rotation.x += 0.25 * drop * w
				_arm(arm_r, Vector3(-0.63 - 0.25 * sweep, 0.24 - 0.55 * sweep, -1.17), drop * w)
				_arm(arm_l, Vector3(-1.25, 0.0, -0.65), drop * w)
				heat = 2.0 * w
				trail = w
			"W":
				# Finishing Cut: the blade raised straight up overhead, the
				# free hand gripping the wrist, head back, white-hot.
				var up := ease01(t / 0.19)
				var draw := sin(PI * ease01(t / 0.82))
				var lift := -2.12 - 0.19 * draw
				_arm(arm_r, Vector3(lift, 0.53, 0.05), up * w)
				_arm(arm_l, Vector3(lift, -0.53, -0.05), ease01((t - 0.025) / 0.17) * w)
				torso.rotation.y -= (1.05 + 0.24 * draw) * up * w
				head.rotation.y += 0.65 * up * w
				torso.rotation.x -= 0.18 * up * w
				head.rotation.x -= 0.4 * up * w
				leg_l.rotation.x -= 0.2 * up * w
				leg_r.rotation.x += 0.12 * up * w
				heat = 4.0 * up * w
			"E":
				# Cutting Torch Dash: launched forward low and flat, the free
				# arm reaching ahead and the blade trailing behind like a torch.
				var go := ease01(t / 0.15)
				var sail := sin(PI * t) * w
				torso.rotation.y -= 0.26 * sail
				torso.rotation.z += 0.18 * sail
				torso.rotation.x += 0.5 * go * w
				leg_l.rotation.x -= 0.5 * go * w
				leg_r.rotation.x += 0.62 * go * w
				hips.position.y -= 0.12 * go * w
				_arm(arm_l, Vector3(-1.97, 0.28, 0.15), go * w)
				_arm(arm_r, Vector3(0.97 + 0.24 * sail, 0.02, -0.28 + 0.15 * sail), go * w)
				head.rotation.x -= 0.25 * go * w
				heat = 3.0 * w
				trail = 1.5 * w
	if _rev > 0.0:
		# Rev: crouch, twist the saw arm back and low, brace with the other.
		var shake := sin(time * 43.0) * 0.04 * _rev_fill
		hips.position.y -= 0.14 * _rev
		leg_l.rotation.x -= 0.35 * _rev
		leg_r.rotation.x += 0.3 * _rev
		torso.rotation.x += 0.3 * _rev
		torso.rotation.y -= (0.45 + 0.21 * _rev_fill) * _rev
		_arm(arm_r, Vector3(-0.2 + shake, 0.9 + shake, -0.35), _rev)
		_arm(arm_l, Vector3(-1.2, 0.0, 0.5), _rev)
		heat = _rev * (1.0 + 3.0 * _rev_fill)
	if _ram > 0.0:
		# Ram: head down, blade thrust straight ahead, other arm swept back.
		var drive := sin(PI * cast_t()) * _ram
		hips.position.y -= 0.08 * _ram
		hips.position.z += 0.13 * _ram
		leg_l.rotation.z += 0.31 * _ram
		leg_r.rotation.z -= 0.31 * _ram
		head.rotation.x -= 0.26 * _ram
		leg_l.rotation.x -= 0.3 * _ram
		leg_r.rotation.x += 0.35 * _ram
		torso.rotation.x += 0.55 * _ram
		torso.rotation.y += 0.33 * _ram - 0.12 * drive
		_arm(arm_r, Vector3(-2.09 + 0.25 * drive, 0.12, -0.04), _ram)
		_arm(arm_l, Vector3(0.78, -0.31, 0.78 + 0.23 * drive), _ram)
		heat = maxf(heat, 4.0 * _ram)
	# Every cast, the Rev charge and the Ram keep the whole foot on the floor.
	if cast_pulse > 0.0 or _rev > 0.0 or _ram > 0.0:
		_plant_feet()
	_blade_mat.emission_energy_multiplier = 1.8 + windup_blend * 2.5 + attack_kick * 3.0 + cast_pulse * 2.0 + heat
	_blade_mat.emission = tint.lerp(Color.WHITE, clampf(heat / 4.0, 0.0, 1.0) * 0.6)
	if not is_inside_tree():
		return
	var tip := hand_r.global_position
	var hot := maxf(maxf(_rev * _rev_fill, _ram), trail)
	for i in _sparks.size():
		var t := fmod(time * (2.5 + 6.0 * hot) + i * 0.2, 1.0)
		var s := _sparks[i]
		var spray := 1.0 + 2.0 * hot
		s.global_position = tip + global_basis * Vector3(sin(i * 3.1 + time * 7.0 * hot) * 0.15 * spray, (-0.25 + 0.5 * hot) * t, (-0.3 * t - 0.1) * spray)
		s.scale = Vector3.ONE * (1.0 - t) * (1.0 + hot)


## Hips start the cut. The saw crosses the target on release, then
## carries the shoulder through while the free hand counterbalances it.
func _work_stance() -> void:
	var live := ease01(time / 0.32)
	var stride_now := minf(stride_scale, 1.0)
	var breath := sin(time * 2.8) * (1.0 - stride_now) * live
	var look := flourish() * live
	var scan := sin(TAU * flourish_t()) * look
	var follow := sin(PI * attack_kick)
	var pull := windup_blend * (1.0 - ease01(attack_kick * 3.0))
	var cut := ease01(attack_kick * 1.35)
	_mask.rotation.x = -1.32 * ease01(look * 1.55)
	head.rotation.y += 0.51 * scan - 0.15 * step
	head.rotation.x -= 0.21 * look + 0.06 * breath
	hips.rotation.y += 0.14 * cut - 0.12 * pull
	torso.rotation.y += 0.12 * scan + 0.18 * follow - 0.08 * pull
	torso.rotation.x += 0.045 * breath + 0.16 * cut - 0.10 * pull
	arm_l.rotation.x += 0.35 * cut - 0.49 * pull - 0.26 * step
	arm_l.rotation.z += 0.36 * follow + 0.14 * look
	arm_r.rotation.x += 0.09 * breath + 0.34 * look + 0.24 * step - 0.23 * pull + 0.23 * follow
	arm_r.rotation.y = -0.5 - 0.83 * pull + 1.07 * cut + 0.22 * follow - 0.22 * look
	arm_r.rotation.z -= 0.16 * stride_now + 0.22 * pull
	# Opposite thighs carry the apron. Cloth and tags swing on slower arcs
	# than the legs, with a stronger wake behind a dash or spinning cut.
	var lag := sin(gait_phase - 0.78) * stride_now
	var wake := sin(PI * ease01((cast_t() - 0.04) / 0.94)) if cast_pulse > 0.0 else 0.0
	if cast_key == "Q":
		wake *= 1.3
	elif cast_key != "E" and cast_key != "R":
		wake *= 0.32
	wake = maxf(wake, _ram * 0.88)
	_apron_l.rotation.x = -0.13 * (stride_now + lag) - 0.21 * wake
	_apron_r.rotation.x = -0.13 * (stride_now - lag) - 0.27 * wake
	_tail_l.rotation = Vector3(0.24 * (stride_now + lag) + 0.7 * wake + 0.17 * follow, 0, 0.25 * wake + 0.06 * breath)
	_tail_r.rotation = Vector3(0.21 * (stride_now - lag) + 0.82 * wake + 0.25 * follow, 0, -0.26 * wake - 0.04 * breath)
	_tags.rotation = Vector3(0.39 * sin(gait_phase - 1.14) * stride_now + 0.46 * wake, 0.32 * follow, -0.36 * follow + 0.18 * lag - 0.14 * scan)


## Follows Molten Breach on the champion this model belongs to: revving
## while R is held (offline and as a puppet, from charging_key), ramming
## while the dash it fired runs, and the R cast pose otherwise (a model
## without a champion, as in tests, plays the ram over the cast pulse).
func _track_breach(delta: float) -> void:
	var c = get_parent()
	var charging := false
	var dashing := false
	if c != null and c.get("charging_key") != null:
		charging = c.charging_key == "R" and not dying
		dashing = c.get("dashing") == true and cast_key == "R"
	if charging:
		_rev_t += delta
		if c.has_method("charge_fraction") and not c.get("puppet"):
			_rev_fill = c.charge_fraction()
		else:
			var a = c.abilities.get("R") if c.get("abilities") is Dictionary else null
			_rev_fill = clampf(_rev_t / maxf(float(a.charge_time) if a != null else 1.5, 0.1), 0.0, 1.0)
	else:
		_rev_t = 0.0
		_rev_fill = 0.0
	_rev = move_toward(_rev, 1.0 if charging else 0.0, delta * (6.0 if charging else 10.0))
	var ram_on := dashing or (cast_key == "R" and cast_pulse > 0.35)
	_ram = move_toward(_ram, 1.0 if ram_on else 0.0, delta * (14.0 if ram_on else 4.0))


## Death: the blade edge sputters and goes dark, the sparks die off and the
## welding mask flips up off the face.
func _death_extra(d: float) -> void:
	# The saw is part of the arm. Its weight carries the shoulder past
	# the falling torso, then the housing rocks once against the deck.
	var buckle := sin(PI * clampf(d / 0.52, 0.0, 1.0))
	var fall := ease01((d - 0.29) / 0.43)
	var settle := ease01((d - 0.51) / 0.33)
	var bounce := sin(PI * clampf((d - 0.70) / 0.14, 0.0, 1.0))
	torso.rotation.x += 0.34 * buckle
	head.rotation.x += 0.38 * buckle - 0.13 * fall
	_arm(arm_r, Vector3(-0.91, -0.81, -0.45), buckle)
	_arm(arm_r, Vector3(-0.88, 0.88 - 0.16 * bounce, -0.06), settle)
	_arm(arm_l, Vector3(-0.62, 0.06, 0.26), fall)
	_apron_l.rotation = Vector3(-0.18 * buckle, 0, 0)
	_apron_r.rotation = Vector3(-0.12 * buckle, 0, 0)
	_tail_l.rotation = Vector3(0.46 * buckle + 0.22 * bounce, 0, 0)
	_tail_r.rotation = Vector3(0.32 * buckle + 0.14 * bounce, 0, 0)
	_tags.rotation = Vector3(0, 0, 0.54 * fall + 0.28 * bounce)
	_edge.visible = d < 0.15 or (d < 0.55 and fmod(d * 13.0, 1.0) < 0.5)
	var flip := ease01((d - 0.2) / 0.3)
	_mask.rotation = Vector3(-1.4 * flip, 0.0, 0.0)
	for i in _sparks.size():
		_sparks[i].scale = Vector3.ONE * maxf(0.0, 1.0 - d * 2.5)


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


func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	# Snap the visor shut as the cutter sweeps into a reverse guard.
	var fan := ease01((t - 0.11) / 0.4)
	var nod := sin(PI * ease01((t - 0.26) / 0.24))
	var shut := ease01((t - 0.32) / 0.11)
	leg_l.rotation.x += 0.33 * w
	leg_r.rotation.x -= 0.33 * w
	leg_l.rotation.z += 0.45 * w
	leg_r.rotation.z -= 0.45 * w
	hips.position.y -= 0.12 * w
	_plant_feet()
	torso.rotation += Vector3(0.17 * nod - 0.09 * fan, -0.16 + 0.52 * fan, 0.14 * fan) * w
	head.rotation += Vector3(0.31 * nod - 0.06 * fan, -0.43 * fan, 0) * w
	_mask.rotation.x = lerpf(_mask.rotation.x, -1.02 * (1.0 - shut), w)
	_arm(arm_r, Vector3(-1.37 - 0.48 * fan, -0.43, -0.24 - 0.43 * fan), w)
	_arm(arm_l, Vector3(0.56 * fan, 0, 0.76 + 0.07 * sin(5.0 * t)), w)
