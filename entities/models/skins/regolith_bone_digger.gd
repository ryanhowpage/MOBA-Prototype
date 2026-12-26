extends "res://entities/models/regolith.gd"
## Bone Digger, a skin for Regolith: a dinosaur's bones on a mining rig.
## _lantern carries the big museum tag, _ore what is in the bin.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _skull: Node3D  ## The skull on its iron stand, turning at the neck.
var _jawbone: Node3D  ## The lower jaw, hinged at the back: + on X opens it.
var _ribs_l: Node3D  ## His left ribs, hinged on the backbone: + on Z opens them.
var _ribs_r: Node3D  ## His right ribs: - on Z opens them.
var _label: Node3D  ## The small tag hanging from his right horn.
var _tail_a: Node3D  ## The tail from the stern ...
var _tail_b: Node3D  ## ... and its thin half.


func _build() -> void:
	super()
	_skull = pivot(Vector3(0, 1.0, 0.03), _body)
	_jawbone = pivot(Vector3(0, 0.045, 0.03), _skull)
	_jawbone.rotation.x = 0.2
	_label = pivot(Vector3(-0.2, 0.5, 0.055), _skull)
	_ribs_l = pivot(Vector3(0, 0.98, -0.45), _body)
	_ribs_r = pivot(Vector3(0, 0.98, -0.45), _body)
	_tail_a = pivot(Vector3(0, 0.45, -0.55), _body)
	_tail_b = pivot(Vector3(0, 0.14, -0.94) - _tail_a.position, _tail_a)
	acts_recall = true
	motion_style({
		"breath_rate": 1.45, "breath": 1.04, "sway_rate": 0.92, "sway": 0.85,
		"fidget": "dip", "fidget_every": 7.6, "fidget_len": 2.0, "bounce": 0.44,
		"hip_roll": 0.76, "swagger": 1.48, "tilt": 0.19, "nod": 0.87,
		"atk_lean": 0.6, "atk_twist": 0.3, "atk_follow": 3.0,
		"cast_snap": 2.0, "cast_accent": "brace", "cast_amp": 1.4,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_body.scale = Vector3.ONE
	_leg_l.scale = Vector3.ONE
	_leg_r.scale = Vector3.ONE
	_leg_l.position.x = 0.36
	_leg_r.position.x = -0.36
	_drill_arm.position.x = -0.74
	_skull.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0.03))
	_ribs_l.position = Vector3(0, 0.98, -0.45)
	_ribs_r.position = _ribs_l.position
	if dying:
		return
	var busy := maxf(cast_env(), ease01(2.7 * maxf(windup_blend, attack_kick)))
	var rest := idle_weight() * (1.0 - busy)
	var sniff := pow(maxf(0.0, sin(2.55 * time)), 4.0) * rest
	var scent := sin(9.4 * time) * sniff
	var scan := sin(time * 1.38) * rest
	var sway := gait_wave(-0.67)
	var stride_push := pow(absf(sin(gait_phase + 0.36)), 4.0) * move_blend
	var chatter := sin(gait_phase * 6.0 - 1.1) * move_blend
	var shock := sin(PI * attack_kick) + sin(PI * cast_t()) * cast_env()

	# The clamp reaches down once, scrapes toward the boot, then opens
	# over the find. A long stare and a curt shake of the skull.
	var u := flourish_t()
	var f := ease01(flourish() * 2.3) * (1.0 - busy)
	var reach := (ease01(u / 0.23) - ease01((u - 0.43) / 0.17)) * f
	var scrape := ease01((u - 0.22) / 0.21)
	var inspect := (ease01((u - 0.34) / 0.21) - ease01((u - 0.69) / 0.19)) * f
	var no := sin(TAU * ease01((u - 0.67) / 0.26)) * f
	_body.rotation.z -= 0.12 * reach + 0.056 * sway
	_drill_arm.rotation.x += 0.21 * rest + 0.18 * sway
	_clamp_arm.rotation.y += 0.18 * rest - 0.16 * sway
	_clamp_arm.rotation.x += (0.84 + 0.31 * scrape) * reach - 0.26 * inspect
	_clamp_arm.position.y -= 0.11 * reach
	_clamp_arm.position.z += (0.29 - 0.47 * scrape) * reach + 0.12 * inspect
	_jaw_a.rotation.y += 0.31 * (reach + inspect) - 0.37 * scrape * reach
	_jaw_b.rotation.y -= 0.31 * (reach + inspect) - 0.37 * scrape * reach
	_skull.position += Vector3(0.064 * scan, -0.075 * sniff + 0.041 * stride_push, 0.11 * rest + 0.27 * stride_push)
	_skull.rotation = Vector3(0.27 * rest + 0.14 * sniff + 0.08 * scent - 0.13 * stride_push
			+ 0.23 * inspect - 0.16 * shock, 0.53 * scan * (1.0 - f) + 0.82 * inspect + 0.44 * no + 0.13 * sway,
			-0.14 * scan + 0.21 * inspect - 0.22 * sway)
	_jawbone.rotation.x = 0.15 + 0.16 * sniff + 0.21 * stride_push + 0.32 * shock + 0.24 * inspect
	_label.rotation = Vector3(0.24 * scent - 0.21 * stride_push + 0.31 * shock, 0, -0.29 * scan - 0.35 * no + 0.22 * sway)
	_lantern.rotation.z += 0.21 * sin(2.8 * time) * rest + 0.28 * reach
	var rib := 0.075 + 0.05 * sin(2.55 * time) * rest + 0.13 * chatter + 0.18 * shock
	_ribs_l.rotation = Vector3(0, 0.04 * sway, rib + 0.05 * sway)
	_ribs_r.rotation = Vector3(0, -0.04 * sway, -rib + 0.05 * sway)
	_tail_a.rotation = Vector3(0.12 * stride_push, 0.31 * scan + 0.45 * sway, 0)
	_tail_b.rotation = Vector3(0.11 * chatter, 0.29 * sin(time * 1.38 - 0.75) * rest + 0.41 * gait_wave(-1.41), 0)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var dirt: Node3D = props["dirt"]
	var tag: Node3D = props["tag"]
	dirt.visible = false
	tag.visible = false
	_body.visible = true
	_leg_l.visible = true
	_leg_r.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		dirt.transform = Transform3D.IDENTITY
		tag.transform = Transform3D.IDENTITY
		return

	var t := recall_t
	var sniff := sin(PI * ease01(t / 0.94))
	var bore := ease01((t - 0.58) / 0.57)
	var progress := clampf((t - 1.04) / maxf(0.1, t + recall_left - 2.54), 0.0, 1.0)
	var a := ease01(progress / 0.21)
	var b := ease01((progress - 0.38) / 0.21)
	var c := ease01((progress - 0.77) / 0.23)
	var sink := (a + b + c) / 3.0
	var wiggle := sin(10.8 * t) * bore * (1.0 - c)
	var vanish := ease01((1.49 - recall_left) / 0.59)
	var mark := ease01((1.38 - recall_left) / 0.48)
	var lift := ease01((0.89 - recall_left) / 0.89)
	var pile := w * (0.34 * bore + 0.66 * sink)
	dirt.visible = pile > 0.001
	dirt.scale = Vector3(0.75 + 0.29 * pile, maxf(0.001, 1.41 * pile), 0.75 + 0.29 * pile)
	dirt.position.y = 0.81 * lift * w
	dirt.rotation.y = (0.18 * wiggle + 2.74 * lift) * w
	tag.visible = mark > 0.001
	tag.scale = Vector3.ONE * maxf(0.001, 1.25 * mark * w)
	tag.position = Vector3(0, dirt.position.y, 0)
	tag.rotation = Vector3(0, 2.74 * lift * w, -0.14 * sin(PI * mark))
	_drill_arm.rotation.x = lerpf(_drill_arm.rotation.x, 1.4 * bore + 0.09 * wiggle, w)
	_drill.rotation.z += 18.0 * maxf(t - 0.58, 0.0) * w
	_clamp_arm.rotation.x = lerpf(_clamp_arm.rotation.x, 0.81 * bore - 0.19 * wiggle, w)
	_body.position = _body.position.lerp(Vector3(0.07 * wiggle, 0.62 - 0.47 * a - 0.18 * b, 0), w)
	_body.rotation = _body.rotation.lerp(Vector3(0.18 * sniff + 0.11 * bore, 0.17 * wiggle, -0.08 * wiggle), w)
	_leg_l.scale *= 1.0 - 0.998 * a * w
	_leg_r.scale = _leg_l.scale
	_leg_l.position.y -= 0.54 * a * w
	_leg_r.position.y -= 0.54 * a * w
	_leg_l.visible = a * w < 0.99
	_leg_r.visible = _leg_l.visible
	# The chassis disappears under the soil first. Compensate at the neck
	# so the skull alone still peers out over the lip.
	_body.scale *= 1.0 - (0.44 * b + 0.55 * c) * w
	_skull.position = _skull.position.lerp(Vector3(0, 1.0 - 0.39 * b - 0.27 * c - 0.38 * vanish, 0.08), w) / _body.scale.x
	_skull.scale = Vector3.ONE * (1.0 - (0.19 * c + 0.808 * vanish) * w) / _body.scale.x
	_skull.rotation = _skull.rotation.lerp(Vector3(0.39 * sniff + 0.47 * bore - 0.54 * c, 0.42 * sniff + 0.15 * wiggle, 0), w)
	_jawbone.rotation.x += (0.23 * sniff + 0.24 * c) * w
	_body.visible = vanish * w < 0.99
	if fx != null:
		fx.visible = sink * w < 0.57



func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var creak := ease01(d / 0.19)
	var fall := ease01((d - 0.32) / 0.22)
	var spread := ease01((d - 0.45) / 0.19)
	var hop := sin(PI * ease01((d - 0.54) / 0.17))
	var drop := ease01((d - 0.41) / 0.24)
	var bounce := sin(PI * ease01((d - 0.65) / 0.14))
	var strain := creak * (1.0 - fall)
	_body.position = Vector3(0, 0.62 + 0.14 * strain - 0.49 * fall + 0.065 * hop, 0)
	_body.rotation = Vector3(-0.13 * strain, -0.32 * fall, 0.09 * strain - 0.05 * fall)
	_body.scale.y = 1.0 - 0.54 * fall
	_leg_l.position = Vector3(0.36 + 0.23 * spread, 0.62 - 0.39 * fall, 0.22 * spread)
	_leg_r.position = Vector3(-0.36 - 0.07 * spread, 0.62 - 0.41 * fall, -0.29 * spread)
	_leg_l.rotation = Vector3(0.84 * spread, 0, 0.83 * spread)
	_leg_r.rotation = Vector3(-1.29 * spread, 0, -0.47 * spread)
	_drill_arm.rotation = Vector3(0.19 * fall, -0.88 * spread, 0)
	_clamp_arm.rotation = Vector3(0.24 * fall, 1.08 * spread, -0.48 * spread)
	_ribs_l.rotation = Vector3(0, 0.32 * spread, 0.28 * creak + 1.19 * spread)
	_ribs_r.rotation = Vector3(0, -0.5 * spread, -0.28 * creak - 1.08 * spread)
	_ribs_l.position.y -= 0.64 * spread
	_ribs_r.position.y -= 0.54 * spread
	_tail_a.rotation = Vector3(0.24 * strain, 0.84 * fall, 0)
	_tail_b.rotation = Vector3(0.22 * hop, 0.49 * spread, 0)

	# The skull hangs for a beat after the frame buckles.
	var head := Vector3(-0.08 * drop, 1.62 + 0.21 * creak - 1.22 * drop + 0.16 * bounce, 0.03 + 0.17 * drop)
	var tilt := Vector3(-0.33 * creak + 0.49 * drop - 0.17 * bounce, 0.74 * drop, -0.49 * drop + 0.24 * bounce)
	_skull.transform = _body.transform.affine_inverse() * Transform3D(Basis.from_euler(tilt), head)
	_jawbone.rotation.x = 0.2 + 0.48 * creak - 0.54 * drop + 0.19 * bounce
	_label.rotation = Vector3(0.37 * hop, 0, 0.44 * drop)

	var tag: Node3D = props["tag"]
	var stamp := clampf((d - 0.67) / 0.21, 0.0, 1.0)
	var settle := sin(PI * ease01((d - 0.88) / 0.12))
	tag.visible = stamp > 0.0
	tag.position = Vector3(-0.48, 1.93 * (1.0 - stamp * stamp) + 0.058 * settle, 1.08)
	tag.rotation = Vector3(0, 0.47, 0.41 * (1.0 - stamp) - 0.18 * settle)
	tag.scale = Vector3.ONE * maxf(0.001, 1.31 * ease01(stamp * 3.6))


func on_revive() -> void:
	super()
	_recall_pose(0.0)
