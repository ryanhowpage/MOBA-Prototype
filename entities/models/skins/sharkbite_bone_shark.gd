extends "res://entities/models/sharkbite.gd"
## Bone Shark, a skin for Sharkbite: a fossil shark in both shapes. Jarvis and
## the javelins are part of this skin's own mesh (tools/voyager_meshes/skins),
## on the default rig's pivots, so they move as they always did.

var _chin: Node3D  ## Lower jaw on foot, hinged at the back: + on X opens it.
var _ribs_l: Node3D  ## Left ribs, hinged on the backbone: - on Y opens them.
var _ribs_r: Node3D  ## Right ribs: + on Y opens them.
var _dorsal: Node3D  ## The fin of bare rays on his back.
var _wrap: Node3D  ## The anchor chain across his chest.
var _spine_a: Node3D  ## The tail on foot, link by link from the hips ...
var _spine_b: Node3D
var _spine_c: Node3D  ## ... to the end that carries the tail fin.


func _build() -> void:
	super()
	_chin = pivot(Vector3(0, 0.012, -0.02), head)
	_chin.rotation.x = 0.16
	_ribs_l = pivot(Vector3(0.02, 0.47, -0.145), torso)
	_ribs_r = pivot(Vector3(-0.02, 0.47, -0.145), torso)
	_dorsal = pivot(Vector3(0, 0.52, -0.18), torso)
	_wrap = pivot(Vector3(-0.15, 0.735, 0), torso)
	_spine_a = pivot(Vector3(0, 0.01, -0.1), hips)
	_spine_b = pivot(Vector3(0, -0.11, -0.33) - _spine_a.position, _spine_a)
	_spine_c = pivot(Vector3(0, -0.05, -0.57) - Vector3(0, -0.11, -0.33), _spine_b)


## The bone Jarvis and javelins are in the sculpted body, so the default ones
## stay empty. The wake keeps its own ring.
func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	if sculpted == null:
		return
	for root in [_shark, _javelin, _sling]:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if mi != _wake:
				mi.mesh = null


## The tail balances him: it swings against his hips, a link behind each time.
func _pose(delta: float) -> void:
	super(delta)
	if dying:
		return
	var run := minf(stride_scale, 1.0) * (1.0 - idle_weight())
	var wave := func(late: float) -> float: return lerpf(0.13 * sin(time * 1.7 - late), 0.24 * sin(gait_phase - late), run)
	_spine_a.rotation = Vector3(0.05 * sin(time * 1.3), wave.call(0.0), 0)
	_spine_b.rotation.y = wave.call(0.7)
	_spine_c.rotation.y = 1.3 * wave.call(1.4)
	_chin.rotation.x = 0.16 + 0.04 * sin(time * 1.7) + 0.34 * maxf(windup_blend, cast_env() if cast_pulse > 0.0 else 0.0)
