class_name SalvageDroneAnim
extends MonsterAnim
## The Salvage drones' moves (NpcModels.salvage_drone), the scrap ones and the
## gold one that carries the reward. Hover: the rotor spins, the hood blinks
## over the floodlight and the load swings underneath. Flight: it tips into
## its way, the arms trailing. Wind-up: it rears back and opens its pincers.
## Strike: it snaps forward and shut. Death: the rotor coasts down and it
## drops onto its load. Presentation only.
##
## Parts: body, rotor (the Rig spins it; spin_boost sets how fast), arm0..arm3
## (+X is out: a positive turn round Z lifts one), fore0..fore3 (forearm and
## pincer, same axes, hinged at the knuckle), hood (a negative turn round X
## opens it), cargo (the slung load).


func _init() -> void:
	super()
	model_id = "salvage_drone"


func _pose(c: float, k: float, w: float) -> void:
	_rig.spin_boost = 1.0 + 0.4 * w + 0.6 * k
	_rig.bob_offset = Vector3(0, 0.15 * k - 0.05 * c, -0.2 * k + 0.35 * c)
	_parts.body.rotation = Vector3(0.16 * w - 0.2 * k + 0.25 * c, 0, 0.03 * sin(_t * 1.3))
	for i in 4:
		_parts["fore%d" % i].rotation.z = 0.05 * sin(_t * 1.7 + i * 1.6) + 0.45 * k - 0.3 * c - 0.15 * w
	_parts.hood.rotation.x = -0.3 * k + 0.25 * smoothstep(0.97, 1.0, sin(_t * 1.1))
	_parts.cargo.rotation = Vector3(0.05 * sin(_t * 1.9) + 0.18 * w - 0.2 * k + 0.25 * c, 0, 0.05 * sin(_t * 1.5 + 0.6))


func _death_pose(e: float, p: float) -> void:
	_rig.spin_boost = 1.0 - smoothstep(0.0, 0.85, p)
	# Down before the Rig, which moves the body, stops below.
	var fall := minf(p / 0.85, 1.0)
	_rig.bob_offset = Vector3(0, -0.45 * fall * fall, 0)
	_parts.body.rotation = Vector3(0.12 * e, 0, 0.3 * e)
	for i in 4:
		_parts["fore%d" % i].rotation.z = 0.5 * e
	_parts.hood.rotation.x = 0.35 * e
	if p >= 0.86:
		_rig.set_process(false)
