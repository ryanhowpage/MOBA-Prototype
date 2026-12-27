extends "res://entities/models/zerus.gd"
## Smoke And Mirrors, a skin for Zerus: a stage magician, then his cape turns to
## violet smoke, then a grinning smoke spirit in a floating top hat. The pivots
## hold parts of the skin's mesh
## (tools/voyager_meshes/skins/zerus_smoke_and_mirrors.py).

var _hat: Node3D  ## The top hat, in every form, standing on its brim. In the third form it floats above the head.
var _cape: Node3D  ## The opera cape on his back, in every form and in both of his shapes. Swings about X.
var _cane: Node3D  ## The cane, in every form: the knob is at the pivot, in his left hand, and the stick hangs down 0.75 m along -Y.
var _cards: Node3D  ## Playing cards that circle his waist (second and third form). Turns about Y.
var _grin: Node3D  ## The smoke spirit's grin and eyes (third form). Scale it to grin wider.
var _wisp: Node3D  ## The tail he has instead of legs (third form). Swings about X and Z.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, 0), head)
	_cape = pivot(Vector3(0, 0.67, -0.1), torso)
	_cane = pivot(Vector3(0, -0.04, 0.02), hand_l)
	_cards = pivot(Vector3(0, 0.16, 0), torso)
	_grin = pivot(Vector3(0, 0, 0.12), head)
	_wisp = pivot(Vector3(0, -0.02, 0), hips)
	acts_recall = true
	stride = 0.54
	foot_lift = 0.14
	step_scale = 1.05
	motion_style({
		"breath_rate": 1.9, "breath": 1.2, "sway_rate": 1.4, "sway": 1.2,
		"fidget": "look", "fidget_every": 9.0, "fidget_len": 2.0,
		"hip_roll": 1.15, "swagger": 1.1, "nod": -0.9, "crouch": 0.1, "tilt": 0.7,
		"atk_lean": 0.2, "atk_twist": 0.6, "atk_recoil": 0.5, "atk_follow": 4.0,
		"cast_snap": 2.6, "cast_accent": "lean", "cast_amp": 0.7,
	})


# The right glove follows the brim, even when the hat leaves his head.
func _reach_for(target: Vector3, weight: float) -> void:
	var offset := target - arm_r.position
	var aim := Quaternion(Vector3.DOWN, offset.normalized())
	# Both poses point away from the relaxed arm. Blend through that
	# shared reference instead of flipping arcs as the hand passes the hat.
	var rest := Quaternion.IDENTITY
	var from := arm_r.quaternion
	arm_r.quaternion = from.slerp(rest, weight).slerp(rest.slerp(aim, weight), weight)
	arm_r.scale = Vector3(1, lerpf(arm_r.scale.y, clampf(offset.length() / 0.6, 0.52, 1.18), weight), 1)


func _stick(tip: Vector3, w: float) -> void:
	var hand := hips.transform * torso.transform * arm_l.transform * hand_l.transform
	var to := hand.affine_inverse() * tip - _cane.position
	var aim := Quaternion(Vector3.DOWN, to.normalized())
	# Swing out to the side to pass the vertical without reversing.
	var out := Quaternion(Vector3.DOWN, Vector3.RIGHT)
	_cane.quaternion = _cane.quaternion.slerp(out, ease01(w * 2.0)).slerp(aim, ease01(w * 2.0 - 1.0))
	_cane.scale.y = lerpf(_cane.scale.y, to.length() / 0.75, w)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var live := 1.0 - ease01(death_t / 0.44) if dying else 1.0
	var free := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - spell) * live
	var drift := sin(time * 2.6)
	var float_w := 1.0 if form == 3 else 0.0
	var walk := move_blend * (1.0 - float_w)
	var lag := sin(gait_phase - 0.84) * walk
	var bat := maxf(0.0, sin(time * 2.0)) * idle_weight() * (1.0 - flourish()) if form == 2 else 0.0
	var swat := bat * sin(time * 13.0)
	var t := flourish_t()
	var trick := flourish() * live
	var draw := ease01((t - 0.22) / 0.26)
	var shock := sin(PI * ease01((t - 0.41) / 0.44)) * trick
	arm_r.scale = Vector3.ONE
	hips.scale = Vector3.ONE
	_cane.scale = Vector3.ONE
	_hat.scale = Vector3.ONE
	_grin.scale = Vector3(1.0 + float_w * (0.32 * drift * live + 0.46 * shock), 1, 1)
	_wisp.scale = Vector3.ONE
	_cards.scale = Vector3.ONE
	hips.position.y = lerpf(hips.position.y, gait_hip() + 0.02, free * (1.0 - float_w))
	hips.position.y += 0.085 * drift * float_w * free + 0.054 * shock
	torso.rotation += Vector3(-0.12 - 0.22 * shock, -0.29 - 0.18 * lag + 0.69 * bat, 0.12 - 0.26 * bat) * free
	head.rotation += Vector3(0.2 - 0.37 * shock, 0.32 - 0.83 * bat - 0.72 * trick, -0.23 * trick) * free
	_hat.position = Vector3(-0.094 * lag, 0.13 + float_w * (0.19 + 0.16 * sin(time * 2.6 - 1.9)) * live, -0.17 * float_w * move_blend)
	_hat.rotation = Vector3(-0.11 * lag, 0, 0.19 * float_w * sin(time * 2.6 - 1.5) * live - 0.17 * shock)
	_cape.rotation = Vector3(0.1 + 0.43 * move_blend + 0.19 * bat + 0.2 * spell, 0.22 * swat, 0.14 * lag + 0.12 * drift * live)
	_cards.rotation.y = (time * live + 3.0 * trick) * 1.2
	_wisp.rotation = Vector3(0.12 + 0.72 * move_blend, 0, 0.24 * sin(time * 2.6 - 0.7) * live)
	var lift := 0.5 - 0.5 * cos(gait_phase)
	_arm(arm_l, Vector3(-0.24 - 0.66 * lift * walk, 0, 0.36 + 0.19 * lag), free)
	_cane.rotation = Vector3(-arm_l.rotation.x - torso.rotation.x, 0, -arm_l.rotation.z)
	_stick(Vector3(0.5, 0.21 * lift * walk + 0.16 * float_w, 0.19 + 0.48 * lag), free)
	var brim := head.transform * (_hat.position + Vector3(-0.19, 0, 0.1))
	_reach_for(brim, free * idle_weight() * (1.0 - float_w))
	var swat_pose := Quaternion.from_euler(Vector3(1.36 + swat, 0, -0.86 + 0.36 * swat))
	arm_r.quaternion = arm_r.quaternion.slerp(Quaternion.IDENTITY, bat * free).slerp(Quaternion.IDENTITY.slerp(swat_pose, bat * free), bat * free)
	arm_r.quaternion = arm_r.quaternion.slerp(Quaternion.from_euler(Vector3(0.55 * lag, 0, -0.41 - 0.29 * lift)), free * walk)
	var ear := head.position + Vector3(-0.2, 0.04, -0.12)
	_reach_for(ear.lerp(Vector3(-0.64, 0.68 + 0.11 * shock, 0.33), draw), trick)
	# Borrow the single card in the prop's band, including in the first look.
	var hat: Node3D = props["hat"]
	var show_card := trick > 0.02 and t > 0.19 and not dying and recall_w == 0.0
	if show_card:
		_felt(false)
		hat.visible = true
		var palm := hips.transform * torso.transform * arm_r.transform * hand_r.position
		var amount := ease01((t - 0.19) / 0.15) * ease01(trick * 2.0)
		var card := hat.get_node("card") as Node3D
		var reveal := Basis(Vector3.UP, (1.0 - draw) * PI) * Basis(Vector3.BACK, -0.23)
		hat.transform = Transform3D(reveal.scaled(Vector3.ONE * maxf(0.002, amount * 0.82)), palm + Vector3(0, 0.1 * amount, 0.03)) * card.transform.affine_inverse()
	elif hat.visible and recall_w <= 0.0:
		hat.visible = false
		_felt(true)


func _felt(shown: bool) -> void:
	var hat: Node3D = props["hat"]
	if hat.get_child(0).visible == shown:
		return
	for i in hat.get_child_count():
		var part_node := hat.get_child(i) as Node3D
		if part_node.name != &"card":
			part_node.visible = shown


func _recall_pose(w: float) -> void:
	var hat: Node3D = props["hat"]
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		if hat.get_child(0).visible:
			hat.visible = false
		return
	_felt(true)
	var t := recall_t
	var take := ease01((t - 0.21) / 0.25)
	var show := ease01((t - 0.49) / 0.62)
	var tap := sin(PI * ease01((t - 1.21) / 0.45)) + sin(PI * ease01((t - 1.78) / 0.45))
	var flick := ease01((t - 2.27) / 0.42)
	var grow := ease01((t - 2.68) / 0.58)
	var down := ease01((t - 3.26) / 0.72)
	var squash := sin(PI * ease01((t - 3.98) / 0.34))
	var end := 1.5 - recall_left
	var flat := ease01(end / 0.32)
	var lift := ease01((end - 0.39) / 0.41)
	var tip := sin(PI * ease01((end - 0.73) / 0.49))
	var gone := ease01((end - 1.17) / 0.33)
	var vanish := ease01((down - 0.05) / 0.88)
	var body := hips.transform * torso.transform
	var crown := head.transform * _hat.position
	var held := crown + Vector3(0, 0.23 * take, 0)
	held = held.lerp(Vector3(-0.34, 0.57, 0.5), show)
	held += Vector3(0.08, 0.51, -0.24) * flick
	_reach_for(held + Vector3(-0.18 - 0.065 * show, 0, 0), w)
	_arm(arm_l, Vector3(-0.49 - 0.21 * tap, 0, 0.42), w * show)
	var center := body * held
	_stick(center + Vector3(0.225, 0.06, 0.04) + Vector3(0.12, 0.65, 0.27) * (1.0 - tap), show * w * (1.0 - flick))
	var open := Quaternion.from_euler(Vector3(-2.3 + 2.0 * down, 0, -0.91))
	arm_r.quaternion = arm_r.quaternion.slerp(open, grow * w)
	_arm(arm_l, Vector3(-2.3 + 2.0 * down, 0, 0.91), grow * w)
	head.rotation.x += w * (0.26 * show - 0.95 * flick + 0.72 * down)
	_hat.scale = Vector3.ONE * (1.0 - 0.999 * take * w)
	hat.visible = take > 0.0
	var hover := 0.023 * sin(t * 5.0) * down * (1.0 - flat)
	var size := (0.32 + 0.85 * grow - 0.8 * flat - 0.368 * gone) * w * take
	hat.scale = Vector3.ONE * maxf(size, 0.001)
	hat.scale.y *= 1.0 - 0.17 * squash + hover - 0.55 * sin(PI * flat)
	hat.rotation = Vector3(-2.24 * show * (1.0 - flick) + 0.17 * tap + 0.73 * tip, TAU * grow, -0.31 * sin(PI * grow) + 0.38 * tip)
	hat.position = center.lerp(Vector3(0, 2.17 * (1.0 - down) + 0.49 * lift + 1.13 * gone, 0), grow)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * vanish * w)
	if fx != null:
		fx.visible = vanish * w < 0.9


func _death_extra(d: float) -> void:
	var grab := ease01(d / 0.115)
	var spin := ease01((d - 0.09) / 0.37)
	var stagger := sin(PI * ease01((d - 0.39) / 0.22))
	var brow := ease01((d - 0.39) / 0.15)
	var clear := ease01((d - 0.53) / 0.14)
	var fall := ease01((d - 0.61) / 0.22)
	var land := sin(PI * ease01((d - 0.83) / 0.1))
	var release := ease01((d - 0.055) / 0.105)
	rotation.x = 0.0
	position.y = 0.0
	var buckle := ease01(d / 0.4)
	hips.position.y += (0.25 if _death_condensed else hip_height * 0.7) * buckle
	hips.position = hips.position.lerp(Vector3(-0.19 * stagger, 0.95 - 0.16 * stagger, -0.13 * spin), grab)
	hips.position.y = lerpf(hips.position.y, 0.097 + 0.055 * land, fall)
	hips.rotation = Vector3(0, TAU * spin, 0.28 * stagger)
	hips.scale = Vector3(1, 1.0 - 0.9 * fall + 0.04 * land, 1)
	torso.rotation = Vector3(0.28 * grab - 0.66 * brow + 1.33 * fall, -0.24 * grab, -0.24 * brow)
	head.rotation = Vector3(0.42 * grab - 0.95 * brow, 0, 0.25 * brow)
	leg_l.rotation = Vector3(-0.53 * stagger - 0.81 * fall, 0, 0.29 * spin)
	leg_r.rotation = Vector3(0.42 * stagger - 0.81 * fall, 0, -0.35 * spin)
	_reach_for(Vector3(0.09, 0.38, 0.16), grab)
	_reach_for(head.position + Vector3(-0.1, 0.12, 0.16), brow)
	_arm(arm_l, Vector3(-0.8, 0, 1.29), release)
	_grin.scale *= 1.0 - 0.999 * clear
	_wisp.scale = Vector3.ONE * (1.0 - 0.999 * clear)
	_cards.scale = _wisp.scale
	_cane.scale *= 1.0 - 0.999 * release
	var stick: Node3D = props["cane"]
	stick.visible = release > 0.0
	var topple := clampf((d - 0.55) / 0.21, 0.0, 1.0)
	var roll := ease01((d - 0.76) / 0.22)
	var angle := PI * 0.5 * (1.0 - topple * topple) + 0.15 * sin(PI * ease01((d - 0.76) / 0.055))
	stick.basis = Basis(Vector3.UP, -PI * roll) * Basis(Vector3.BACK, angle) * Basis(Vector3.RIGHT, PI * 6.0 * roll)
	stick.scale = Vector3.ONE * maxf(0.001, release)
	stick.position = Vector3(0.47 + 0.38 * cos(angle) - 0.29 * (1.0 - cos(PI * roll)), 0.38 * sin(angle) + 0.033 * (1.0 - cos(PI * 6.0 * roll)), 0.22 + 0.29 * sin(PI * roll))


func on_revive() -> void:
	super()
	props["cane"].visible = false
	props["hat"].visible = false
	_felt(true)
