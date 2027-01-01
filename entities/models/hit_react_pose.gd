class_name HitReactPose
extends RefCounted
## How a Voyager's body takes a hit: a flinch (0.3 s) and a stagger (0.6 s),
## drawn over whatever pose the model holds. HitReact decides when one plays.
##
## play() runs each frame while a move plays. It adds to the joints, which
## ChampionModel puts back before the next frame, and may touch only:
##   hips, torso, head, leg_l, leg_r   on a body with humanoid() joints
##   motion_body                       on any other body
## Arms stay as they are, because they hold weapons: they follow the torso.
## At progress 0 and 1 everything must be exactly where it was.


## Adds move `v` to the pose of `m`.
static func play(m: ChampionModel, v: HitReact.Move) -> void:
	var p := v.progress()
	var hit := sin(PI * minf(p / 0.24, 1.0) * 0.5) * (1.0 - ChampionModel.ease01((p - 0.24) / 0.76)) * v.weight
	var size := 1.0 if v.kind == HitReact.STAGGER else 0.5
	var pitch := v.push.y * hit * size
	var roll := -v.push.x * hit * size
	if m.hips != null:
		m.torso.rotation.x += 0.34 * pitch
		m.torso.rotation.z += 0.3 * roll
		if m.head != null:
			m.head.rotation.x += 0.2 * pitch
	elif m.motion_body != null:
		m.motion_body.rotation.x += 0.25 * pitch
		m.motion_body.rotation.z += 0.25 * roll
