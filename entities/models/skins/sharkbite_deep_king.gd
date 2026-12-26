extends "res://entities/models/sharkbite.gd"
## Deep King, a skin for Sharkbite: a reef shark with a crew of two, armored war
## sharks under a banner, then the old king with wrecks for a crown. Jarvis and
## the javelins are part of this skin's own mesh (tools/voyager_meshes/skins),
## on the default rig's pivots, so they move as they always did.

const CREW_AT := [Vector3(0.62, 0.42, 0.1), Vector3(-0.6, 0.18, -0.16)]
## Where the crown's four wrecks stand on its ring: front, left, right, back.
const WRECK_AT := [Vector3(0, 0.03, 0.09), Vector3(0.095, 0.02, -0.03), Vector3(-0.095, 0.02, -0.03), Vector3(0, 0.03, -0.13)]

var _chin: Node3D  ## Every form: lower jaw on foot, hinged at the back: + on X opens it.
var _crew_ring: Node3D  ## Every form: what the two crew sharks swim round him on. Turns about Y.
var _crew: Array[Node3D] = []  ## Every form: the two small sharks, nose along +Z.
var _crew_tails: Array[Node3D] = []  ## Every form: their tails. Sway on Y.
var _tail_a: Node3D  ## Every form: his own tail on foot, from the hips, and its outer half.
var _tail_b: Node3D
var _banner: Node3D  ## Form 2: the banner's cloth, hung from the crossbar on his back.
var _banner_end: Node3D  ## Form 2: that cloth's lower half.
var _crown: Node3D  ## Form 3: the crown of wrecks on his head: the ring they stand in.
var _crown_bits: Array[Node3D] = []  ## Form 3: its wrecks: prow in front, a mast left and right, stern behind. Tip them any way.
var _cape: Node3D  ## Form 3: an old sail for a cloak, from the shoulders, and its lower half.
var _cape_end: Node3D
var _big_banner: Node3D  ## Form 2: the banner's cloth on Jarvis.
var _big_banner_end: Node3D  ## Form 2: that cloth's lower half.
var _big_crown: Node3D  ## Form 3: the crown of wrecks on Jarvis, and its four wrecks.
var _big_bits: Array[Node3D] = []


func _build() -> void:
	super()
	_chin = pivot(Vector3(0, 0.0, 0.0), head)
	_chin.rotation.x = 0.16
	_crew_ring = pivot(Vector3(0, 0.1, 0), hips)
	for i in 2:
		_crew.append(pivot(CREW_AT[i], _crew_ring))
		_crew[i].rotation.y = PI if i == 0 else 0.0
		_crew_tails.append(pivot(Vector3(0, 0, -0.12), _crew[i]))
	_tail_a = pivot(Vector3(0, 0.02, -0.1), hips)
	_tail_b = pivot(Vector3(0, -0.12, -0.3), _tail_a)
	_banner = pivot(Vector3(0, 1.02, -0.26), torso)
	_banner_end = pivot(Vector3(0, -0.26, 0), _banner)
	_crown = pivot(Vector3(0, 0.17, -0.02), head)
	_cape = pivot(Vector3(0, 0.62, -0.17), torso)
	_cape_end = pivot(Vector3(0, -0.5, -0.1), _cape)
	_big_banner = pivot(Vector3(0, 1.3, -0.5), _body)
	_big_banner_end = pivot(Vector3(0, -0.42, 0), _big_banner)
	_big_crown = pivot(Vector3(0, 0.36, 0.75), _body)
	for at: Vector3 in WRECK_AT:
		_crown_bits.append(pivot(at, _crown))
		_big_bits.append(pivot(at * 2.6, _big_crown))


## The skin's Jarvis and javelins are in the sculpted body, so the default ones
## stay empty. The wake keeps its own ring.
func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	if sculpted == null:
		return
	for root in [_shark, _javelin, _sling]:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if mi != _wake:
				mi.mesh = null


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.6) if dying else 1.0
	var spell := cast_env() * live if cast_pulse > 0.0 else 0.0
	var run := minf(stride_scale, 1.0) * (1.0 - idle_weight())
	_crew_ring.rotation.y = -time * 0.9 - TAU * ease01(cast_t()) * float(cast_pulse > 0.0)
	for i in 2:
		_crew[i].position = CREW_AT[i] + Vector3(0, 0.05 * sin(time * 1.4 + i * 2.0) - 0.7 * (1.0 - live), 0)
		_crew[i].rotation = Vector3(0, PI if i == 0 else 0.0, 0.10 * sin(time * 1.1 + i))
		_crew_tails[i].rotation.y = (0.35 + 0.3 * spell) * sin(time * 6.0 + i * 1.7) * live
	var wave := func(late: float) -> float: return lerpf(0.14 * sin(time * 1.7 - late), 0.26 * sin(gait_phase - late), run) * live
	_tail_a.rotation = Vector3(0.05 * sin(time * 1.3), wave.call(0.0), 0)
	_tail_b.rotation.y = 1.3 * wave.call(0.8)
	_chin.rotation.x = 0.16 + 0.04 * sin(time * 1.7) + 0.34 * maxf(windup_blend, spell)
	_banner.rotation = Vector3(0.08 + 0.4 * move_blend + 0.06 * sin(time * 2.2), 0, 0.04 * sin(time * 1.6))
	_banner_end.rotation.x = 0.10 * sin(time * 2.2 - 0.9) + 0.25 * move_blend
	_big_banner_end.rotation.x = 0.12 * sin(time * 2.2 - 0.9) + 0.3 * move_blend
	_big_banner.rotation = Vector3(0.12 + 0.5 * move_blend + 0.07 * sin(time * 2.2), 0, 0.05 * sin(time * 1.6))
	_cape.rotation = Vector3(0.06 + 0.4 * move_blend + 0.04 * sin(time * 1.2), 0, 0.05 * sin(gait_phase - 0.7) * move_blend)
	_cape_end.rotation = Vector3(0.10 * sin(time * 1.2 - 0.8) + 0.22 * move_blend, 0, 0.04 * sin(time * 0.9))
