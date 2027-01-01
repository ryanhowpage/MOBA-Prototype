class_name MoveWeightPose
extends RefCounted
## Additive follow-through in the body's frame (+X left, +Z forward).
## ChampionModel restores these joints before posing the next frame.

enum { RUNNER, PLATE, DART, SERVO, GLIDE, CHASSIS, GUARD }

# Style, amplitude, turn response. Keep the tuning with the character,
# independent of which skin supplies its walk.
const PROFILES := {
	"accretor": Vector3(PLATE, 1.06, 0.78),
	"albedo": Vector3(GUARD, 0.97, 0.93),
	"ansible": Vector3(RUNNER, 0.92, 1.08),
	"astronaut": Vector3(PLATE, 0.94, 0.88),
	"ballast": Vector3(PLATE, 1.09, 0.76),
	"beepis": Vector3(DART, 0.97, 1.22),
	"bivouac": Vector3(PLATE, 1.03, 0.81),
	"bloom": Vector3(RUNNER, 0.88, 1.01),
	"breach": Vector3(PLATE, 1.1, 0.79),
	"bulkhead": Vector3(SERVO, 0.89, 0.79),
	"cadence": Vector3(RUNNER, 0.94, 1.09),
	"capcom": Vector3(RUNNER, 1.0, 1.06),
	"chorus": Vector3(GLIDE, 0.81, 0.99),
	"cinder": Vector3(DART, 1.05, 1.24),
	"coil": Vector3(PLATE, 1.02, 0.88),
	"comet": Vector3(GLIDE, 1.12, 1.21),
	"cordon": Vector3(GUARD, 0.9, 0.89),
	"corona": Vector3(GUARD, 0.98, 0.97),
	"corvid": Vector3(DART, 1.0, 1.2),
	"coupler": Vector3(SERVO, 1.05, 0.84),
	"crucible": Vector3(PLATE, 1.0, 0.83),
	"drogue": Vector3(DART, 1.04, 1.21),
	"drone_druid": Vector3(GUARD, 0.92, 0.95),
	"drydock": Vector3(SERVO, 1.02, 0.8),
	"epoch": Vector3(SERVO, 0.87, 0.98),
	"equinox": Vector3(RUNNER, 1.05, 1.14),
	"ferrite": Vector3(PLATE, 0.98, 0.78),
	"flashpoint": Vector3(PLATE, 0.96, 0.9),
	"geyser": Vector3(CHASSIS, 0.87, 0.94),
	"glass": Vector3(DART, 0.94, 1.27),
	"goobler": Vector3(RUNNER, 1.08, 0.97),
	"gyre": Vector3(GUARD, 1.02, 0.98),
	"hawser": Vector3(RUNNER, 1.07, 1.02),
	"hush": Vector3(DART, 1.02, 1.25),
	"ion": Vector3(GUARD, 0.96, 1.02),
	"keel": Vector3(GUARD, 1.08, 0.89),
	"kessler": Vector3(RUNNER, 1.01, 1.06),
	"kite": Vector3(DART, 0.93, 1.21),
	"klaxon": Vector3(SERVO, 1.07, 0.81),
	"lagrange": Vector3(PLATE, 1.08, 0.82),
	"lodestar": Vector3(GUARD, 0.94, 0.98),
	"lumen": Vector3(GLIDE, 1.01, 1.3),
	"magnetar": Vector3(GUARD, 1.01, 0.95),
	"meridian": Vector3(GUARD, 0.96, 0.93),
	"mirage": Vector3(RUNNER, 0.93, 1.03),
	"monolith": Vector3(PLATE, 0.72, 0.75),
	"null": Vector3(DART, 1.06, 1.29),
	"oort": Vector3(PLATE, 1.04, 0.83),
	"orrery": Vector3(SERVO, 0.89, 0.97),
	"parsec": Vector3(DART, 1.1, 1.18),
	"payload": Vector3(GUARD, 1.01, 1.04),
	"perihelion": Vector3(RUNNER, 1.09, 1.13),
	"photon": Vector3(GUARD, 1.04, 1.11),
	"quasar": Vector3(GUARD, 0.99, 0.94),
	"redshift": Vector3(DART, 1.08, 1.3),
	"regolith": Vector3(CHASSIS, 0.84, 0.78),
	"rime": Vector3(PLATE, 1.01, 0.84),
	"rivet": Vector3(PLATE, 1.07, 0.89),
	"roche": Vector3(RUNNER, 0.9, 1.06),
	"rover": Vector3(CHASSIS, 1.08, 0.91),
	"sable": Vector3(DART, 1.04, 1.26),
	"salvor": Vector3(PLATE, 1.04, 0.87),
	"sharkbite": Vector3(SERVO, 1.12, 1.15),
	"shear": Vector3(RUNNER, 1.07, 1.12),
	"solstice": Vector3(GUARD, 0.94, 1.0),
	"spall": Vector3(RUNNER, 1.03, 1.05),
	"stowaway": Vector3(DART, 1.01, 1.28),
	"strafe": Vector3(DART, 1.08, 1.2),
	"summit": Vector3(RUNNER, 1.03, 0.97),
	"tachyon": Vector3(DART, 0.99, 1.23),
	"torque": Vector3(SERVO, 1.04, 0.86),
	"truss": Vector3(GLIDE, 1.04, 1.13),
	"umbra": Vector3(PLATE, 1.05, 0.8),
	"vela": Vector3(RUNNER, 1.04, 1.16),
	"vesper": Vector3(GUARD, 0.95, 1.0),
	"vigil": Vector3(PLATE, 1.0, 0.9),
	"wane": Vector3(RUNNER, 0.97, 1.07),
	"zerus": Vector3(DART, 1.0, 1.17),
	# Test roster.
	"airlock": Vector3(SERVO, 1.04, 1.22),
	"broadside": Vector3(GUARD, 1.03, 0.96),
	"compactor": Vector3(SERVO, 1.07, 0.77),
	"flyby": Vector3(DART, 1.05, 1.24),
	"gemini": Vector3(PLATE, 1.02, 0.88),
	"hoo_ahn": Vector3(CHASSIS, 0.87, 0.77),
	"infall": Vector3(RUNNER, 0.98, 1.05),
	"knell": Vector3(GUARD, 0.95, 0.96),
	"launchpad": Vector3(SERVO, 0.91, 0.82),
	"maser": Vector3(GUARD, 1.0, 1.12),
	"matriarch": Vector3(PLATE, 0.74, 0.75),
	"retrograde": Vector3(DART, 1.01, 1.27),
	"sapper": Vector3(RUNNER, 1.05, 1.06),
	"stoker": Vector3(PLATE, 1.06, 0.87),
	"tardigrade": Vector3(PLATE, 0.86, 0.81),
	"torpor": Vector3(GLIDE, 0.91, 1.04),
	"wingman": Vector3(GLIDE, 1.08, 1.2),
	"wiretap": Vector3(SERVO, 0.96, 1.09),
}


static func quickness(id: String) -> float:
	return PROFILES.get(id, Vector3.ONE).z


## Keep a cast's lunge and twist above the belt. Leave true jumps alone.
static func walk(m: ChampionModel, w: MoveWeight) -> void:
	if w.legs <= 0.0 or m.hips == null or m.leg_l == null or m.leg_r == null:
		return
	var height := m.gait_hip()
	var high := m.hips.position.y - height + maxf(m.position.y, 0.0)
	var k := ChampionModel.ease01(w.legs) * (1.0 - smoothstep(0.08, 0.22, high))
	if k <= 0.0:
		return
	var swagger := 1.0 if m.motion == null else m.motion.swagger
	var stride := Vector3(0.0, m.gait_wave() * 0.06 * swagger, 0.0)
	var sway := cos(m.gait_phase) * 0.02 * minf(m.stride_scale, 1.0)
	var twist := (m.hips.rotation - stride) * k
	var travel := (m.hips.position - Vector3(sway, height, 0.0)) * k
	m.hips.rotation -= twist
	m.hips.position -= travel
	m.torso.rotation += twist.limit_length(0.65)
	m.torso.position += travel.limit_length(0.09)
	_stride(m.leg_l, m.leg_pose(), m.foot_lift, k)
	_stride(m.leg_r, m.leg_pose(PI), m.foot_lift, k)


static func _stride(leg: Node3D, pose: Vector2, lift: float, k: float) -> void:
	leg.rotation = leg.rotation.lerp(Vector3(pose.x, 0.0, 0.0), k)
	leg.position.y = lerpf(leg.position.y, pose.y * lift, k)


static func _beat(t: float, peak: float, end: float) -> float:
	return smoothstep(0.0, peak, t) * (1.0 - smoothstep(peak, end, t))


## Re-aim the thigh at the same boot in the new hip frame. A rigid leg
## cannot shorten, so take up the remaining reach inside the pelvis.
static func _plant(leg: Node3D, change: Transform3D, height: float) -> void:
	if leg == null:
		return
	var shin := -leg.basis.y * height
	var to_boot := change * (leg.position + shin) - leg.position
	var swing := Quaternion(shin.normalized(), to_boot.normalized())
	leg.basis = Basis(swing) * leg.basis
	leg.position += (to_boot - swing * shin).limit_length(0.085)


static func play(m: ChampionModel, w: MoveWeight) -> void:
	var fallback := CHASSIS if m.hips == null else RUNNER
	var profile: Vector3 = PROFILES.get(m.voyager_id, Vector3(fallback, 1.0, 1.0))
	var style := int(profile.x)
	var calm := (1.0 - m.windup_blend) * (1.0 - m.stun_blend())
	var force := profile.y * calm * (1.0 - 0.55 * m.cast_env())
	var start := w.start_t
	var stop := w.stop_t
	var bank := 0.31
	var reach := 0.115
	var drive := 0.16
	var carry := 0.34
	var sink := 0.05
	match style:
		PLATE:
			bank = 0.34
			reach = 0.14
			stop *= 0.88
			drive = 0.12
			sink = 0.065
		DART:
			start *= 1.25
			stop *= 1.28
			drive = 0.24
			bank = 0.37
			reach = 0.09
		GUARD:
			# A steady sight line over a longer step.
			bank = 0.25
			reach = 0.15
			carry = 0.28
			drive = 0.13
		SERVO:
			bank = 0.26
			start *= 1.15
			reach = 0.095
		GLIDE:
			bank = 0.48
			drive = 0.13
			carry = 0.15
			stop *= 0.93
		CHASSIS:
			bank = 0.145
			drive = 0.08
			carry = 0.16
			sink = 0.04

	# Each beat is 0 once it has ended, so a steady walk works none of them out.
	# One that ends later than these also needs a longer MoveWeight.SETTLED.
	var launch := _beat(start, 0.075, 0.3) * w.start_speed if start < 0.3 else 0.0
	var catch := 0.0
	var coast := 0.0
	if stop < 0.36:
		if style == SERVO:
			# Lock the base first, then the upper assembly.
			catch = _beat(stop, 0.055, 0.18) * w.stop_speed
			coast = (0.65 * _beat(stop, 0.06, 0.19) + 0.45 * _beat(stop, 0.18, 0.29)) * w.stop_speed
		else:
			catch = _beat(stop, 0.075, 0.32) * w.stop_speed
			coast = _beat(stop, 0.115, 0.36) * w.stop_speed
	# Let the feet turn under the body before committing to the bank.
	force /= 1.0 + 0.4 * w.lag * w.lag
	var side := w.push.x
	var forward := w.push.y
	# Load the outside leg through the reversal. As the facing catches up,
	# the same impulse points forward again and straightens the knee.
	var dig := smoothstep(0.42, 1.18, w.push.length())
	var load := (sink * catch + 0.029 * launch + 0.045 * dig) * force
	var roll := side * bank * force
	var pitch := (forward * 0.19 + launch * drive + coast * carry + dig * 0.08) * force
	if load == 0.0 and roll == 0.0 and pitch == 0.0 and w.aim == 0.0 and forward * force == 0.0:
		return

	if m.hips == null:
		var body := m.motion_body
		if body == null:
			return
		if style == GLIDE:
			body.position.y += (coast * 0.085 - launch * 0.075 - dig * 0.05) * force
			body.position.x += side * 0.105 * force
		else:
			body.position.y -= load * 0.65
			# Suspension loads opposite the acceleration, then comes to rest.
			if style == CHASSIS:
				pitch = (coast * carry - forward * 0.095 - launch * drive) * force
		body.rotation += Vector3(pitch, w.aim * 0.92, -roll)
		return

	var old := m.hips.transform
	var stance := cos(m.gait_phase) * (0.036 * catch - 0.022 * launch)
	var shift := Vector2(side * reach + stance, forward * 0.068 + launch * 0.052 - catch * 0.034)
	shift = (shift * force * minf(m.hip_height, 1.1)).limit_length(0.18)
	m.hips.position += Vector3(shift.x, -load, shift.y)
	m.hips.rotation.y += w.aim * 0.16
	var change := m.hips.transform.affine_inverse() * old
	_plant(m.leg_l, change, m.hip_height)
	_plant(m.leg_r, change, m.hip_height)

	# Lean along the path even if the shoulders are turned across it.
	var lean := Vector2(roll, pitch).rotated(m.torso.rotation.y + w.aim * 0.92)
	m.torso.rotation += Vector3(lean.y, w.aim * 0.76, -lean.x)
	if m.head != null:
		var look := side * 0.17 * force * (1.0 - minf(absf(w.aim), 1.0))
		# Level in the chest frame even when a skin turns its head to strike.
		var level := Vector3(-lean.y * 0.68, w.aim * 0.08 + look, lean.x * 0.8)
		m.head.basis = Basis.from_euler(level) * m.head.basis
