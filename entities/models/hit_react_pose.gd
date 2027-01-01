class_name HitReactPose
extends RefCounted
## Additive reactions in body space. The local front is +Z.
enum Style { PLATE, GUARD, SLIP, SPRING, SERVO, FLOAT, CHASSIS }

## Response per rig. Smaller travel gives a heavier impression.
const PEOPLE := [Style.SPRING, 1.0]
const RIG := [Style.CHASSIS, 1.0]
const CAST := {
	"accretor": [Style.PLATE, 0.84],
	"airlock": [Style.SERVO, 1.10],
	"albedo": [Style.GUARD, 0.92],
	"ansible": [Style.SPRING, 1.04],
	"astronaut": [Style.PLATE, 0.91],
	"ballast": [Style.PLATE, 0.76],
	"beepis": [Style.SLIP, 1.12],
	"bivouac": [Style.PLATE, 0.89],
	"bloom": [Style.SPRING, 1.02],
	"breach": [Style.PLATE, 0.81],
	"broadside": [Style.GUARD, 0.94],
	"bulkhead": [Style.CHASSIS, 0.82],
	"cadence": [Style.GUARD, 1.02],
	"capcom": [Style.SPRING, 1.05],
	"chorus": [Style.FLOAT, 0.99],
	"cinder": [Style.SLIP, 1.13],
	"coil": [Style.PLATE, 0.92],
	"comet": [Style.FLOAT, 1.08],
	"compactor": [Style.SERVO, 0.84],
	"cordon": [Style.GUARD, 0.85],
	"corona": [Style.SPRING, 1.03],
	"corvid": [Style.SLIP, 1.09],
	"coupler": [Style.SERVO, 0.89],
	"crucible": [Style.PLATE, 0.84],
	"drogue": [Style.SLIP, 1.06],
	"drone_druid": [Style.GUARD, 0.99],
	"drydock": [Style.SERVO, 0.86],
	"epoch": [Style.SERVO, 0.97],
	"equinox": [Style.GUARD, 1.04],
	"ferrite": [Style.PLATE, 0.77],
	"flashpoint": [Style.PLATE, 0.94],
	"flyby": [Style.SLIP, 1.14],
	"gemini": [Style.PLATE, 0.87],
	"geyser": [Style.CHASSIS, 0.97],
	"glass": [Style.SLIP, 1.14],
	"goobler": [Style.SPRING, 1.02],
	"gyre": [Style.SPRING, 1.01],
	"hawser": [Style.SPRING, 1.02],
	"hoo_ahn": [Style.CHASSIS, 0.85],
	"hush": [Style.SLIP, 1.09],
	"infall": [Style.FLOAT, 1.03],
	"ion": [Style.SPRING, 1.05],
	"keel": [Style.GUARD, 0.93],
	"kessler": [Style.SPRING, 1.03],
	"kite": [Style.SLIP, 1.13],
	"klaxon": [Style.SERVO, 0.87],
	"knell": [Style.GUARD, 1.00],
	"lagrange": [Style.PLATE, 0.88],
	"launchpad": [Style.SERVO, 0.86],
	"lodestar": [Style.GUARD, 0.98],
	"lumen": [Style.FLOAT, 1.16],
	"magnetar": [Style.SPRING, 0.97],
	"maser": [Style.SPRING, 1.05],
	"matriarch": [Style.CHASSIS, 0.79],
	"meridian": [Style.GUARD, 0.95],
	"mirage": [Style.SPRING, 1.06],
	"monolith": [Style.CHASSIS, 0.75],
	"null": [Style.SLIP, 1.10],
	"oort": [Style.PLATE, 0.83],
	"orrery": [Style.SERVO, 1.03],
	"parsec": [Style.SLIP, 1.08],
	"payload": [Style.SPRING, 0.99],
	"perihelion": [Style.SPRING, 1.01],
	"photon": [Style.GUARD, 1.00],
	"quasar": [Style.SPRING, 0.96],
	"redshift": [Style.SLIP, 1.16],
	"regolith": [Style.CHASSIS, 0.83],
	"retrograde": [Style.SLIP, 1.13],
	"rime": [Style.PLATE, 0.87],
	"rivet": [Style.PLATE, 0.92],
	"roche": [Style.SPRING, 1.06],
	"rover": [Style.CHASSIS, 0.94],
	"sable": [Style.SLIP, 1.09],
	"salvor": [Style.PLATE, 0.91],
	"sapper": [Style.SPRING, 1.04],
	"sharkbite": [Style.SERVO, 1.08],
	"shear": [Style.SPRING, 1.02],
	"solstice": [Style.GUARD, 1.01],
	"spall": [Style.SPRING, 1.05],
	"stoker": [Style.PLATE, 0.92],
	"stowaway": [Style.SLIP, 1.15],
	"strafe": [Style.SLIP, 1.14],
	"summit": [Style.GUARD, 0.95],
	"tachyon": [Style.SLIP, 1.10],
	"tardigrade": [Style.CHASSIS, 0.91],
	"torpor": [Style.FLOAT, 1.07],
	"torque": [Style.SERVO, 0.86],
	"truss": [Style.FLOAT, 1.10],
	"umbra": [Style.PLATE, 0.81],
	"vela": [Style.SLIP, 1.08],
	"vesper": [Style.GUARD, 0.86],
	"vigil": [Style.GUARD, 0.94],
	"wane": [Style.SPRING, 1.06],
	"wingman": [Style.FLOAT, 1.05],
	"wiretap": [Style.SERVO, 1.02],
	"zerus": [Style.SLIP, 1.12],
}


## Smooth rise, then a separately timed release. All times are seconds.
static func _pulse(t: float, start: float, peak: float, end: float) -> float:
	if t < peak:
		return ChampionModel.ease01((t - start) / (peak - start))
	return 1.0 - ChampionModel.ease01((t - peak) / (end - peak))


static func play(m: ChampionModel, v: HitReact.Move) -> void:
	if v.t <= 0.0 or v.progress() >= 1.0 or v.weight <= 0.0:
		return
	var profile: Array = CAST.get(m.voyager_id, RIG if m.hips == null else PEOPLE)
	var style: int = profile[0]
	var gain: float = profile[1] * v.weight
	var big := v.kind == HitReact.STAGGER
	var t := v.t
	var push := v.push
	# Chest takes the impulse, neck trails, then the body checks its momentum.
	var shock := _pulse(t, 0.0, 0.075 if big else 0.052, 0.39 if big else 0.204)
	var snap := _pulse(t, 0.025, 0.098 if big else 0.084, 0.43 if big else 0.236)
	var check := _pulse(t, 0.17, 0.36, 0.6) if big else _pulse(t, 0.105, 0.2, 0.3)
	var sway := shock - 0.19 * check
	var twist := 0.18 * snap
	match style:
		Style.PLATE: # One heavy rock, very little rebound.
			sway = _pulse(t, 0.0, 0.09, 0.55 if big else 0.29)
			twist *= 0.35
		Style.GUARD: # Turn the shield shoulder in and square up early.
			sway = shock - 0.28 * check
			twist = -0.36 * shock + 0.1 * check
		Style.SLIP: # One shoulder escapes the line. The head turns back first.
			twist = 0.51 * snap - 0.22 * check
		Style.SERVO: # Two short stops as the drive takes up slack.
			sway += 0.16 * cos(82.0 * (t - 0.075)) * _pulse(t, 0.045, 0.075, 0.24)
			twist = -0.22 * sway
		Style.FLOAT:
			sway = shock - 0.38 * check
			twist = 0.42 * snap - 0.25 * check
		Style.CHASSIS:
			sway = shock - 0.12 * check
			twist = 0.3 * shock
	var strength := gain * (1.0 if big else 0.47)
	var turn := strength * Vector3(push.y * sway, (push.x - 0.55 * push.y) * twist, -push.x * sway)
	if m.hips == null:
		if m.motion_body != null:
			var drift := _pulse(t, 0.0, 0.095, 0.6 if big else 0.3)
			if m.voyager_id == "rover":
				# The wheels ride the hull. Rock about the loaded corner of
				# its wheelbase, with a short skid and a steering correction.
				var rock := turn * Vector3(0.12, 0.65, 0.105)
				var lift := 0.46 * absf(rock.x) + 0.57 * absf(rock.z)
				var skid := strength * drift * 0.125
				m.motion_body.rotation += rock
				m.motion_body.position += Vector3(push.x * skid, lift, push.y * skid)
				return
			var floats := style == Style.FLOAT
			m.motion_body.rotation += turn * (0.46 if floats else 0.23)
			var travel := strength * drift * (0.19 if floats else 0.068)
			m.motion_body.position += Vector3(push.x, 0.42 if floats else -0.18, push.y) * travel
		return

	m.torso.rotation += turn * 0.42
	if m.head != null:
		# The neck first resists the chest, then snaps past it.
		var nod := (snap - 0.48 * shock - 0.2 * check) * strength
		m.head.rotation += Vector3(push.y, -0.45 * push.x, -push.x) * nod * 0.31
	if not big:
		return

	# Load the stance quickly, hold the catch as the chest rebounds, then
	# draw the pelvis back over the feet. At full stride leave the gait alone.
	var planted := 1.0 - minf(m.stride_scale, 1.0)
	var load_body := _pulse(t, 0.0, 0.095, 0.57)
	var shift := push * load_body * (0.068 if style == Style.PLATE else 0.091)
	# A square hit loads one boot as well. Bias across the stance only
	# after impact, without reversing the shove on glancing blows.
	shift.x += 0.026 * push.y * push.y * _pulse(t, 0.055, 0.175, 0.5) * planted
	var reach := maxf(m.hip_height, 0.3)
	var angle := asin(shift.length() / reach)
	var sink := reach * (1.0 - cos(angle)) * planted
	m.hips.position += Vector3(shift.x, -sink, shift.y) * gain
	var brace := Vector3(shift.y, 0.0, -shift.x).normalized() * angle * planted * gain
	if m.leg_l != null:
		m.leg_l.rotation += brace
	if m.leg_r != null:
		m.leg_r.rotation += brace
