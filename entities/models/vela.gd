extends ChampionModel
## Vela, Marksman: a solar sailor. A light frame with a tall mast on the back
## carrying a wide translucent sail, and a long harpoon bow strung with light.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _mast: Node3D
var _sail: Node3D
var _bow: Node3D
var _bolt: MeshInstance3D


func _build() -> void:
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.52, "torso_d": 0.24, "head_r": 0.15, "arm_w": 0.1})
	part(box(0.24, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.39, 0.04, 0.25), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	_mast = pivot(Vector3(0, 0.3, -0.18), torso)
	part(cyl(0.02, 0.03, 1.5, 6), mat_trim, Vector3(0, 0.75, 0), Vector3.ZERO, Vector3.ONE, _mast)
	part(cyl(0.015, 0.015, 1.3, 6), mat_trim, Vector3(0, 1.35, 0), Vector3(0, 0, 90), Vector3.ONE, _mast)
	part(cyl(0.015, 0.015, 0.9, 6), mat_trim, Vector3(0, 0.45, 0), Vector3(0, 0, 90), Vector3.ONE, _mast)
	_sail = pivot(Vector3(0, 0.9, -0.01), _mast)
	var sm := glass_mat(tint, 0.42, 0.9)
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(prism(1.3, 0.9, 0.012), sm, Vector3.ZERO, Vector3(0, 0, 180), Vector3.ONE, _sail)
	for i in 3:
		part(box(1.1 - i * 0.3, 0.012, 0.016), mat_tint, Vector3(0, 0.25 - i * 0.25, 0), Vector3.ZERO, Vector3.ONE, _sail)
	_bow = pivot(Vector3(0, -0.04, 0.06), hand_l)
	_bow.rotation.x = PI * 0.5
	for s in [-1.0, 1.0]:
		part(box(0.03, 0.5, 0.04), mat_tint, Vector3(0, 0.24 * s, -0.05), Vector3(-16 * s, 0, 0), Vector3.ONE, _bow)
	part(box(0.006, 0.94, 0.006), mat_core, Vector3(0, 0, -0.13), Vector3.ZERO, Vector3.ONE, _bow)
	_bolt = part(cyl(0.0, 0.02, 0.6, 5), DarkRelay.glow_mat(tint, 3.0), Vector3(0, 0, 0.16), Vector3(90, 0, 0), Vector3.ONE, _bow)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-1.45, 0, 0.1)
	arm_r.rotation = Vector3(-1.3, 0, -0.5 - windup_blend * 0.3)
	_bolt.visible = windup_blend > 0.1
	_sail.scale = Vector3(1.0 + cast_pulse * 0.25, 1.0, 1.0 + move_blend * 6.0)
	_mast.rotation.x = -0.12 - move_blend * 0.12 + sin(time * 1.3) * 0.02
