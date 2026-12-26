extends "res://entities/models/redshift.gd"
## Faster Than Light (Flagship), a skin for Redshift: pivots and moves of its
## own. The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The third color-split copy. The first two are Redshift's own _ghosts.
var _copy: Node3D
## Streamers of light from the shoulders: amber on the left, violet on the right.
## rotation.x lifts one (positive), rotation.y swings it sideways.
var _stream_l: Node3D
var _stream_r: Node3D
## Their outer halves.
var _stream_l_low: Node3D
var _stream_r_low: Node3D


func _build() -> void:
	super()
	_copy = pivot(Vector3.ZERO)
	_stream_l = pivot(Vector3(0.13, 0.60, -0.12), torso)
	_stream_r = pivot(Vector3(-0.13, 0.60, -0.12), torso)
	_stream_l_low = pivot(Vector3(0, -0.20, -0.30), _stream_l)
	_stream_r_low = pivot(Vector3(0, -0.20, -0.30), _stream_r)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.rotation.x = 0.0
	if dying:
		return
	var free := 1.0 - ease01(4.0 * maxf(attack_kick, maxf(windup_blend, cast_pulse)))
	var check := flourish() * free
	var f := flourish_t()
	var blink := (ease01((f - 0.37) / 0.058) - ease01((f - 0.51) / 0.064)) * check
	var look := check * (1.0 - blink)
	var lean_in := 0.15 + 0.065 * form
	var pace := minf(stride_scale, 1.0)
	torso.rotation.x += free * (lean_in + 0.08 * pace) - 0.23 * look
	head.rotation.x += 0.63 * look - 0.17 * free
	head.rotation.y += 0.46 * look
	_arm(arm_l, Vector3(-1.32, -0.42, -0.16), look)
	_arm(arm_r, Vector3(0.66, -0.37, -0.38), blink)
	hips.position += Vector3(0.37, 0.05, 0.38) * blink
	leg_r.rotation.x -= 0.57 * blink
	leg_l.rotation.x += 0.43 * blink
	leg_r.position.y += 0.07 * blink
	var spread := 0.5 + 0.5 * sin(time * 3.8)
	var trail := 0.24 + 0.52 * pace + 0.32 * sin(PI * attack_kick)
	for i in 3:
		var image := _copy if i == 2 else _ghosts[i]
		image.visible = i == 0 or (i == 1 and form >= 2) or (i == 2 and form == 2)
		var delayed := (ease01((f - 0.44 - 0.04 * i) / 0.08) - ease01((f - 0.62 - 0.04 * i) / 0.1)) * check
		var shift := 0.0 if form == 1 or i == 2 else (1.0 if i == 0 else -1.0)
		var gap := 0.05 + 0.13 * spread
		var back := -trail * (0.58 + 0.43 * i) - gap
		if form == 3:
			back = shift * gap - pace * (0.43 + 0.41 * i)
		image.position = Vector3(shift * gap, 0, back) + Vector3(0.37, 0.05, 0.38) * delayed
		image.rotation.x = 0.04 + 0.08 * pace
	_stream_l.rotation = Vector3(0.29 * pace + 0.09 * sin(time * 4.6), 0.18 * spread, 0)
	_stream_r.rotation = Vector3(0.29 * pace - 0.09 * sin(time * 4.6), -0.18 * spread, 0)
	_stream_l_low.rotation = Vector3(0.22 * pace + 0.12 * sin(time * 4.6 - 0.7), 0.09, 0)
	_stream_r_low.rotation = Vector3(0.22 * pace - 0.12 * sin(time * 4.6 - 0.7), -0.09, 0)


func _hide_trail() -> void:
	_ghosts[0].visible = false
	_ghosts[1].visible = false
	_copy.visible = false


func _recall_pose(w: float) -> void:
	var echo: Node3D = props["echo"]
	var second: Node3D = props["echo2"]
	echo.visible = false
	second.visible = false
	echo.scale = Vector3.ONE
	second.scale = Vector3.ONE
	var go := ease01((3.04 - recall_left) / 0.067) * w
	hips.visible = go < 0.995
	hips.scale = Vector3.ONE * maxf(0.01, 1.0 - go)
	if fx != null:
		fx.visible = hips.visible
	if w <= 0.0:
		return
	if w > 0.35:
		_hide_trail()
	var wave := ease01(recall_t / 0.36) * (1.0 - ease01((recall_t - 1.53) / 0.46))
	var ready := ease01((recall_t - 1.48) / 1.02)
	var load_up := ease01((3.68 - recall_left) / 0.6)
	var crouch := 0.75 * ready + 0.25 * load_up
	var salute := 2.53 + 0.41 * sin(10.5 * recall_t)
	_arm(arm_l, Vector3(0.52 * crouch, 0, lerpf(0.29, salute, wave)), w)
	_arm(arm_r, Vector3(-1.27 * crouch, -0.25, -0.22), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.84 * crouch, -0.15 * wave, 0.12 * wave), w)
	head.rotation = head.rotation.lerp(Vector3(-0.41 * crouch, 0.24 * wave, 0.18 * wave), w)
	hips.position.y += 1.06 * go - 0.14 * crouch * w
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.69, sqrt(crouch) * w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.77, sqrt(crouch) * w)
	_stream_l.rotation.x += 0.22 * crouch * w
	_stream_r.rotation.x += 0.22 * crouch * w
	# Let the ring stand empty before the late image runs back in.
	var age := 2.59 - recall_left
	var arrive := ease01(age / 0.34)
	var leave := ease01((0.66 - recall_left) / 0.09)
	echo.visible = age > 0.0 and leave < 1.0
	if echo.visible:
		var stand := ease01(age / 0.42) * (1.0 - ease01((age - 1.24) / 0.52))
		var repeat_wave := ease01((age - 0.21) / 0.2) * (1.0 - ease01((age - 1.11) / 0.28))
		echo.position = Vector3(-0.46 * (1.0 - arrive), leave, -0.78 * (1.0 - arrive))
		echo.rotation = Vector3.ZERO
		echo.scale = Vector3.ONE * maxf(0.01, arrive * (1.0 - leave) * w)
		_pose_echo(echo, stand, repeat_wave, age)


# The prop has rigid pieces. Turn the chest around the hip and the two
# left arm pieces around the shoulder, always starting from their bind pose.
func _pose_echo(echo: Node3D, stand: float, wave: float, age: float) -> void:
	var hip := Vector3(0, 0.82, -0.12)
	var shoulder := Vector3(0.19, 1.19, 0.22)
	var spine := Basis(Vector3.RIGHT, -0.71 * stand)
	var arm := Basis(Vector3.BACK, (2.43 + 0.45 * sin(age * 13.0)) * wave)
	for i in echo.get_child_count():
		var piece := echo.get_child(i) as Node3D
		if not piece.has_meta(&"echo_rest"):
			piece.set_meta(&"echo_rest", piece.transform)
		var bind: Transform3D = piece.get_meta(&"echo_rest")
		if i < 4 or (i >= 10 and i <= 14):
			bind = Transform3D(spine, hip - spine * hip) * bind
		if i == 10 or i == 11:
			var joint := hip + spine * (shoulder - hip)
			bind = Transform3D(arm, joint - arm * joint) * bind
		piece.transform = bind


func _death_extra(d: float) -> void:
	var fall := ease01(d / 0.39)
	super(fall)
	_hide_trail()
	rotation.x = 0.0
	position.y = 0.0
	hips.position = Vector3(0, 1.0 - 0.85 * fall, 0.32 * fall)
	hips.rotation = Vector3(1.56 * fall, 0, 0)
	torso.rotation = Vector3(0.31 * sin(PI * fall), 0, 0)
	head.rotation = Vector3(0, 0.31 * fall, 0)
	leg_l.rotation = Vector3(0.05 * fall, 0, 0.16 * fall)
	leg_r.rotation = Vector3(0, 0, -0.11 * fall)
	arm_l.rotation = Vector3(-0.08, 0, 0.92 * fall)
	arm_r.rotation = Vector3(0.22, -1.59 * fall, -0.25)
	_stream_l.rotation = Vector3(-0.39 * fall, 0.26, 0)
	_stream_r.rotation = Vector3(-0.39 * fall, -0.26, 0)
	_stream_l_low.rotation = Vector3(-0.25 * fall, 0, 0)
	_stream_r_low.rotation = Vector3(-0.25 * fall, 0, 0)
	_late_image(props["echo"], (d - 0.33) / 0.46, -1.0)
	_late_image(props["echo2"], (d - 0.52) / 0.47, 1.0)


func _late_image(echo: Node3D, t: float, side: float) -> void:
	echo.visible = t > 0.0 and t < 1.0
	if not echo.visible:
		return
	var arrive := ease01(t / 0.36)
	var settle := ease01((t - 0.51) / 0.49)
	var look := sin(PI * ease01((t - 0.19) / 0.52))
	var vanish := 1.0 - ease01((t - 0.88) / 0.12)
	echo.position = Vector3(side * (0.89 - 0.37 * arrive) * (1.0 - settle), 0.21 * settle, -0.82 + 0.68 * arrive - 0.24 * settle)
	echo.rotation = Vector3(1.53 * settle, -side * 0.52 * look, 0)
	echo.scale = Vector3.ONE * maxf(0.01, arrive * vanish)
	_pose_echo(echo, 0.72 * arrive - 0.67 * look, 0, 0)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
