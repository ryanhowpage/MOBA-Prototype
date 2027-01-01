class_name MoveWeightPose
extends RefCounted
## Draws the weight of a moving body (MoveWeight): leaning into a start, a stop
## and a corner, the upper body turned to what it aims at, and the legs given
## back to the walk during a cast. Adds to the joints only; ChampionModel puts
## them back before the next frame. The local front is +Z, x is to the left.


## How quickly this Voyager's body comes round after a turn: 1 for most, less
## for a heavy one, more for a light one.
static func quickness(_id: String) -> float:
	return 1.0


## Before the motion style: gives hips and legs back to the walk by `w.legs`.
static func walk(m: ChampionModel, w: MoveWeight) -> void:
	if w.legs <= 0.0 or m.hips == null or m.leg_l == null or m.leg_r == null:
		return
	# Off the floor (a leap, a hover) there is nothing to walk on.
	var high := m.hips.position.y - m.gait_hip() + maxf(m.position.y, 0.0)
	var k := ChampionModel.ease01(w.legs) * (1.0 - smoothstep(0.06, 0.2, high))
	if k <= 0.0:
		return
	var l := m.leg_pose(0.0)
	var r := m.leg_pose(PI)
	m.hips.position.y = lerpf(m.hips.position.y, m.gait_hip(), k)
	m.leg_l.rotation = m.leg_l.rotation.lerp(Vector3(l.x, 0.0, 0.0), k)
	m.leg_r.rotation = m.leg_r.rotation.lerp(Vector3(r.x, 0.0, 0.0), k)
	m.leg_l.position.y = lerpf(m.leg_l.position.y, l.y * m.foot_lift, k)
	m.leg_r.position.y = lerpf(m.leg_r.position.y, r.y * m.foot_lift, k)
	# The dip of a lunge moves up into the chest.
	var pitch := m.hips.rotation.x * k
	m.hips.rotation.x -= pitch
	m.torso.rotation.x += pitch


## After the motion style: the lean and the aim. Stand-in for the real moves.
static func play(m: ChampionModel, w: MoveWeight) -> void:
	var calm := (1.0 - m.windup_blend) * (1.0 - m.stun_blend())
	var lean := w.push * 0.2 * calm
	if m.hips == null:
		if m.motion_body != null:
			m.motion_body.rotation.x += lean.y
			m.motion_body.rotation.z -= lean.x
			m.motion_body.rotation.y += w.aim * 0.8
		return
	# The whole body tips over its boots: hips out, legs and chest along.
	m.hips.position.x += sin(lean.x) * m.hip_height
	m.hips.position.z += sin(lean.y) * m.hip_height * 0.5
	for leg in [m.leg_l, m.leg_r]:
		if leg != null:
			leg.rotation.x += lean.y * 0.5
			leg.rotation.z -= lean.x
	m.torso.rotation.x += lean.y
	m.torso.rotation.z -= lean.x
	m.torso.rotation.y += w.aim * 0.85
	if m.head != null:
		m.head.rotation.y += w.aim * 0.15
		m.head.rotation.z += lean.x * 0.5
