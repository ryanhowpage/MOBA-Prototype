class_name HaulerAnim
extends MonsterAnim
## The Salvage Hauler war drone's moves (NpcModels.salvage_hauler), for the
## neutral Hauler and a captured one pushing a lane. Glide: it tips forward
## into its flight. Wind-up: it climbs and rears back, clamp arms swinging
## open and its eye flaring. Strike: it drops hard, nose down, and the clamps
## crash forward into the ground. Death: it lists to one side and sinks, the
## clamps going slack. Presentation only.
##
## The neutral Hauler's wind-up is its telegraphed slam (SalvageHauler
## .is_winding_up, sent online as the snapshot's wind-up flag); the strike
## comes from the slam's "npc_impact" event (visuals/npc_move_fx.gd).


var _eye: Node3D


func _init() -> void:
	super()
	model_id = "salvage_hauler"
	_always = true


func _pose(c: float, k: float, w: float) -> void:
	# Strike resets the wind flag immediately. Carry the raised pose into
	# the first tenth of a second, until the clamps reach the ground.
	var lift := smoothstep(0.0, 1.0, k)
	if _strike > 0.7:
		lift = 1.0 - c
	var drive := w * (1.0 - lift) * (1.0 - c)
	var bank := sin(_t * 1.7) * (0.045 + 0.085 * drive) * (1.0 - c)
	_rig.spin_boost = 1.0 + 0.3 * drive + 0.85 * lift + 0.38 * c
	_rig.bob_offset = Vector3(0, 0.58 * lift - 0.26 * c, -0.22 * lift + 0.42 * c)
	_parts.body.rotation = Vector3(0.19 * drive - 0.36 * lift + 0.21 * c, 0.0, bank)
	_parts.arm_l.rotation = Vector3(0.31 * drive + 0.22 * lift - 0.72 * c, 0, -0.86 * lift - 0.12 * c)
	_parts.arm_r.rotation = Vector3(0.31 * drive + 0.22 * lift - 0.72 * c, 0, 0.86 * lift + 0.12 * c)
	_parts.claw_l.rotation.x = 0.31 * c - 0.5 * lift
	_parts.claw_r.rotation.x = _parts.claw_l.rotation.x
	_talons(0.69 * lift - 0.15 * c)
	_parts.jaw.rotation.x = 0.6 * lift + 0.12 * c
	var scan := sin(_t * 1.84) * (1.0 - lift) * (1.0 - c)
	var blink := smoothstep(0.97, 1.0, sin(_t * 1.53)) * (1.0 - lift)
	_parts.head.rotation.y = scan * (0.24 - 0.17 * drive)
	_shutters(0.42 * lift - 0.2 * c - 0.58 * blink)
	var sway := sin(_t * 2.3 - 0.4)
	_parts.pod.rotation.x = 0.11 * sway + 0.25 * drive - 0.24 * lift + 0.3 * c
	_parts.hook.rotation = Vector3(0.16 * sin(_t * 2.3 - 0.96) + 0.48 * drive - 0.35 * lift + 0.58 * c, 0, -1.4 * bank)
	_parts.antenna.rotation.x = 0.09 * sin(_t * 4.6) - 0.28 * drive + 0.45 * c
	_parts.fin_l.rotation.z = 0.18 * scan + 0.28 * drive + 0.36 * lift
	_parts.fin_r.rotation.z = 0.18 * scan - 0.28 * drive - 0.36 * lift
	_parts.arm_l.rotation.x += 0.09 * sway
	_parts.arm_r.rotation.x += 0.09 * sin(_t * 2.3 + 0.6)
	_ducts(0.11 * drive + 0.28 * lift - 0.31 * c, bank)
	_parts.vent_l.rotation.x = -0.59 * lift - 0.32 * c
	_parts.vent_r.rotation.x = _parts.vent_l.rotation.x
	if not is_instance_valid(_eye):
		_eye = _rig.find_child("Eye", true, false) as Node3D
	if _eye != null:
		_eye.scale = Vector3.ONE * (1.0 + 0.23 * lift)


func _talons(open: float) -> void:
	_parts.talon_l0.rotation.x = -open
	_parts.talon_l1.rotation.x = -open
	_parts.talon_l2.rotation.x = open
	_parts.talon_r0.rotation.x = -open
	_parts.talon_r1.rotation.x = -open
	_parts.talon_r2.rotation.x = open


func _shutters(gap: float) -> void:
	_parts.lid_top.rotation.x = -gap
	_parts.lid_bottom.rotation.x = gap


func _ducts(pitch: float, bank: float) -> void:
	_parts.duct_fl.rotation = Vector3(pitch, 0, -bank)
	_parts.duct_fr.rotation = Vector3(pitch, 0, -bank)
	_parts.duct_bl.rotation = Vector3(pitch * 0.75, 0, -bank)
	_parts.duct_br.rotation = Vector3(pitch * 0.75, 0, -bank)


func _death_pose(e: float, p: float) -> void:
	# Bleed off lift, strike one duct first, then rock back on the wreck.
	var drop := smoothstep(0.06, 0.62, p)
	var rock := sin(PI * smoothstep(0.62, 0.86, p))
	_rig.spin_boost = 1.0 - smoothstep(0.0, 0.86, p)
	_rig.bob_offset = Vector3(-0.13 * drop, -0.39 * drop - 0.21 * smoothstep(0.42, 0.68, p) + 0.065 * rock, 0.1 * e)
	_parts.body.rotation = Vector3(0.12 * drop, -0.14 * e, 0.46 * drop - 0.095 * rock)
	_parts.head.rotation.y = -0.18 * e
	_parts.arm_l.rotation = Vector3(1.68 * smoothstep(0.0, 0.49, p), 0, -0.13 * e)
	_parts.arm_r.rotation = Vector3(1.08 * e, 0, 0.36 * e)
	_parts.claw_l.rotation.x = 0.24 * e
	_parts.claw_r.rotation.x = -0.36 * e
	_talons(0.38 * e)
	_shutters(-0.68 * e)
	_parts.jaw.rotation.x = 0.36 * e
	_ducts(-0.2 * e, 0.21 * e)
	_parts.vent_l.rotation.x = -0.48 * e
	_parts.vent_r.rotation.x = -0.2 * e
	_parts.fin_l.rotation.z = 0.48 * drop
	_parts.fin_r.rotation.z = -0.19 * drop
	_parts.hook.rotation = Vector3(0.47 * drop - 0.3 * rock, 0, -0.45 * e)
	_parts.pod.rotation.x = 0.28 * drop - 0.16 * rock
	_parts.antenna.rotation.x = -0.52 * drop + 0.24 * rock
	if not is_instance_valid(_eye):
		_eye = _rig.find_child("Eye", true, false) as Node3D
	if is_instance_valid(_eye):
		_eye.scale = Vector3.ONE * (1.0 - 0.95 * e)
	# Stop the parent Rig's built-in hover, eye pulse and arm sway once
	# the rotors have coasted to rest. MonsterAnim still runs the vanish.
	if p >= 0.86:
		_rig.set_process(false)
