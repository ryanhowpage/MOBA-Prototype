extends "res://entities/models/umbra.gd"
## The Count, a skin for Umbra: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _collar: Node3D  ## The tall collar, both layers.
## The bat wings, at the shoulder blades. rotation.y folds one back (left:
## positive, right: negative), rotation.z lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
var _cape: Node3D  ## The cape. Its lower half also follows the legs a little.


func _build() -> void:
	super()
	_collar = pivot(Vector3(0, 0.6, -0.2), torso)
	_wing_l = pivot(Vector3(0.14, 0.5, -0.24), torso)
	_wing_r = pivot(Vector3(-0.14, 0.5, -0.24), torso)
	_cape = pivot(Vector3(0, 0.6, -0.2), torso)
	acts_recall = true
	death_style = "power_down"
	stride = 0.32
	foot_lift = 0.028
	lean = 0.025
	motion_style({
		"breath_rate": 1.45, "breath": 0.75, "sway_rate": 0.69, "sway": 0.45,
		"fidget": "scan", "fidget_every": 8.4, "fidget_len": 2.65,
		"bounce": 0.06, "hip_roll": 0.06, "swagger": 0.08, "nod": 0.0, "tilt": 0.08,
		"atk_lean": 0.3, "atk_twist": 0.9, "atk_recoil": 0.3, "atk_follow": 2.2,
		"cast_snap": 1.6, "cast_accent": "dip", "cast_amp": 1.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	_cape.rotation = _mantle.rotation
	if time <= 0.0:
		return
	var live := ease01(time / 0.36)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var quiet := live * (1.0 - ease01(maxf(windup_blend, attack_kick) / 0.42)) * (1.0 - spell)
	var glide := move_blend
	var breath := sin(time * 1.45)
	var fan := ease01(flourish() * 1.26) if not dying else 0.0
	var sweep := sin(PI * flourish_t()) * fan
	# He releases the clasp, turns to survey the room and gathers the cape again.
	torso.rotation = torso.rotation.lerp(Vector3(-0.045 + 0.09 * glide, 0.19 * (1.0 - glide) - 0.18 * fan, -0.035 + 0.03 * breath), quiet)
	head.rotation = head.rotation.lerp(Vector3(-0.13 + 0.07 * glide, -0.19 * (1.0 - glide) - 0.36 * fan, 0.025), quiet)
	_arm(arm_r, Vector3(-1.44, 0.83, -0.03).lerp(Vector3(0.22, 0.0, -0.32), glide).lerp(Vector3(-0.48, 0.0, -1.14), fan), quiet)
	_arm(arm_l, Vector3(0.14 + 0.2 * glide, 0.0, 0.19 + 0.15 * glide + 1.0 * sweep), quiet)
	arm_r.scale = Vector3(1, 1.0 - 0.23 * quiet * (1.0 - glide) * (1.0 - fan), 1)
	_collar.position = Vector3(0, 0.6, -0.2)
	_collar.rotation = Vector3(0.07 * sweep, 0.0, 0.0)
	_cape.rotation = _cape.rotation.lerp(Vector3(0.045 + 0.41 * glide + 0.23 * sweep, 0.11 * sin(time * 2.4) * glide, -0.08 * fan), quiet)
	_cape.scale = Vector3(1.0 + quiet * (0.21 * glide + 0.32 * sweep), 1, 1)
	var fold := lerpf(0.88, 0.55, glide) * (1.0 - fan) - 0.26 * fan
	var lift := -0.73 + 0.53 * glide + 1.13 * sweep + 0.055 * breath
	fold = lerpf(fold, 0.5 * windup_blend + 0.23 * attack_kick, ease01(maxf(windup_blend, attack_kick) / 0.42))
	lift += 0.64 * windup_blend + 0.51 * attack_kick
	if spell > 0.0:
		var t := cast_t()
		match cast_key:
			"Q":
				fold = lerpf(fold, lerpf(0.3, -0.86, ease01((t - 0.06) / 0.14)), spell)
				lift = lerpf(lift, 0.12, spell)
			"W", "R":
				fold = lerpf(fold, -0.2, spell)
				lift = lerpf(lift, 0.42 * ease01(t / 0.2), spell)
			"E":
				fold = lerpf(fold, 0.75, spell)
				lift = lerpf(lift, -0.25, spell)
	_wings(fold * live, lift * live, 1.0)


func _wings(fold: float, lift: float, size: float) -> void:
	_wing_l.rotation = Vector3(0.0, fold, lift)
	_wing_r.rotation = Vector3(0.0, -fold, -lift)
	_wing_l.scale = Vector3.ONE * size
	_wing_r.scale = Vector3.ONE * size


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var box_root: Node3D = props["coffin"]
	var lid: Node3D = props["coffin/lid"]
	box_root.visible = w > 0.0
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		box_root.scale = Vector3.ONE
		return

	# The open casket springs upright. He bows, folds his hands in turn,
	# then tips straight back from the heels into the tilted lining.
	var rise := ease01(recall_t / 0.78)
	var bow := sin(PI * ease01(recall_t / 1.35))
	var cross := ease01((recall_t - 0.65) / 0.92)
	var tuck := ease01((recall_t - 0.94) / 0.85)
	var fall := ease01((3.65 - recall_left) / 0.89)
	var shut := ease01((2.77 - recall_left) / 0.73)
	var lift := ease01((1.55 - recall_left) / 1.55)
	var knock := sin(PI * ease01((0.95 - recall_left) / 0.29))
	var tilt := -0.29 - 0.025 * sin(recall_t * 2.5) * (1.0 - fall)
	var height := 0.76 * lift
	box_root.scale = Vector3.ONE * maxf(0.001, w * (0.22 + 0.78 * rise))
	box_root.rotation.x = w * (tilt - 0.86 * (1.0 - rise) + 0.31 * ease01((2.1 - recall_left) / 0.8) + 0.045 * knock)
	box_root.position = Vector3(0, height, 0.14 + 0.15 * lift) * w
	lid.rotation.y = (2.0 * (1.0 - shut) + 0.19 * knock) * w
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.05 * fall, 0.32 - 0.72 * fall), w)
	hips.rotation = hips.rotation.lerp(Vector3(tilt * fall, 0, 0), w)
	hips.scale = Vector3.ONE * (1.0 - 0.12 * fall * w)
	torso.rotation = torso.rotation.lerp(Vector3(0.19 * bow, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.28 * bow - 0.11 * cross + 0.05 * sin(recall_t * 3.0) * (1.0 - fall), 0, 0), w)
	_arm(arm_l, Vector3(-0.46, 0, 0.89).lerp(Vector3(-1.18, -1.09, 0), cross), w)
	_arm(arm_r, Vector3(-0.48, 0, -0.89).lerp(Vector3(-1.52, 1.08, 0), ease01((recall_t - 0.42) / 0.82)), w)
	arm_r.scale = arm_r.scale.lerp(Vector3.ONE, w)
	_wings(lerpf(_wing_l.rotation.y, 0.18 + tuck, w), lerpf(_wing_l.rotation.z, 0.3 - 1.36 * tuck, w), 1.0 - 0.999 * tuck * w)
	_cape.rotation = _cape.rotation.lerp(Vector3.ZERO, w)
	_cape.scale = _cape.scale.lerp(Vector3(0.65, 1, 0.37), tuck * w)
	hips.visible = shut * w < 0.94
	if fx != null:
		fx.visible = fall * w < 0.66


func _death_extra(d: float) -> void:
	# Let the floor swallow him feet first. The collar hangs in the air
	# for a beat after his head vanishes, then rocks onto the ash.
	position = Vector3.ZERO
	rotation.x = 0.0
	rotation.z = 0.0
	scale = Vector3.ONE
	var sink := ease01((d - 0.09) / 0.57)
	var flare := sin(PI * ease01(d / 0.44))
	var drop := ease01((d - 0.47) / 0.42)
	var settle := sin(PI * ease01((d - 0.89) / 0.11))
	hips.position = Vector3(0, hip_height - 2.18 * sink, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(-0.16 * flare, 0.29 * flare, 0)
	head.rotation = Vector3(-0.45 * flare, 0, 0)
	_arm(arm_l, Vector3(-0.56, 0, 0.24 + flare), 1.0)
	_arm(arm_r, Vector3(-1.44 + flare, 0.83 * (1.0 - flare), -flare), 1.0)
	_wings(0.88 - 0.78 * flare, -0.73 + 1.23 * flare, 1.0 - 0.999 * sink)
	_cape.rotation = Vector3(0.22 * flare, 0, 0)
	_collar.position = Vector3(0.12 * sin(PI * drop), 0.6 + 1.95 * sink - 1.16 * drop + 0.045 * settle, -0.2)
	_collar.rotation = Vector3(0.24 * drop, 0.76 * drop, 0.31 * sin(TAU * drop) + 0.13 * drop - 0.14 * settle)
	var dust: Node3D = props["dust"]
	dust.visible = d > 0.08
	dust.scale = Vector3.ONE * (0.001 + ease01((d - 0.08) / 0.59) + 0.09 * flare)
	if fx != null:
		fx.visible = d < 0.32


func on_revive() -> void:
	super()
	props["dust"].visible = false
	props["dust"].scale = Vector3.ONE
	_recall_pose(0.0)
