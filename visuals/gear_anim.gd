class_name GearAnim
extends StructureAnim
## Poses the shared gear (SharedGear) that moves on its own. The vision ward,
## the Null Buoy and the relay cells are moved by their own scripts.
##
## Kinds and pivots:
##   scan_probe       FanL/BladesL, FanR/BladesR (the blades inside each duct;
##                    they spin on Y). ScanProbe turns the Gimbal.
##   signal_beacon    Petal0..Petal3 (reflector petals hinged at the foot, +Z
##                    is out: a positive turn round X opens one). "open" plays
##                    when it is planted.
##   supply_pod       Leg0..Leg3 (landing legs, +Z is out). landed is false
##                    while the pod falls; "land" plays when it stands.
##   repair_node      Arm0..Arm2 (shoulders, +Z is out), Arm0/Fore0.. (elbows).
##                    lit is 1 while the cross is there, 0 while it is spent.
##   salvage_crate    Lid (the loose top)
##   recon_satellite  WingL, WingR (solar wings, turn on X), Dish (scans)

const OPEN_TIME := 0.9
const LAND_TIME := 0.4

var landed := true


static func attach(model: Node3D, called: String) -> GearAnim:
	var a := GearAnim.new()
	a.join(model, called)
	match called:
		"signal_beacon":
			a.play("open", OPEN_TIME)
		"supply_pod":
			a.play("land", LAND_TIME)
	return a


func _pose() -> void:
	match kind:
		"scan_probe":
			# Three blades per fan. Keep their angular travel below half a
			# blade spacing at 30 fps, even during a course correction.
			var trim := 0.08 * sin(t * 2.2) + 0.045 * sin(t * 3.7)
			var spin := turn("fan", 19.0 + minf(speed, 5.0))
			# Both sets of blades are pitched the same way, so both turn the same way.
			pose("FanL/BladesL", Vector3(0, spin + trim, 0))
			pose("FanR/BladesR", Vector3(0, spin + trim, 0))
		"signal_beacon":
			var p := progress("open")
			for i in 4:
				# Opposing hinges unlock together, then the second pair follows.
				var u := clampf((p - 0.1 * (i % 2)) / 0.9, 0.0, 1.0)
				var open := smoothstep(0.0, 0.62, u)
				var settle := sin(PI * smoothstep(0.42, 1.0, u))
				var track := lerpf(0.04 * sin(i * 1.6), 0.055 * sin(t * 1.15 + i * PI * 0.5), smoothstep(0.0, 0.4, t))
				pose("Petal%d" % i, Vector3(lerpf(-0.55, track, open) + 0.16 * settle, 0, 0))
		"supply_pod":
			var p := progress("land") if landed else 0.0
			var extend := smoothstep(0.0, 0.46, p)
			var spring := sin(PI * smoothstep(0.4, 1.0, p))
			var angle := 0.6 * (1.0 - extend) - 0.15 * spring
			for i in 4:
				pose("Leg%d" % i, Vector3(angle, 0, 0))
		"repair_node":
			_repair_node()
		"salvage_crate":
			# A loose corner lifts, knocks once more, then stays seated.
			var phase := fmod(t, 5.4)
			var lift := sin(PI * smoothstep(0.48, 1.12, phase))
			var knock := sin(PI * smoothstep(1.12, 1.45, phase))
			var rock := lift - 0.4 * knock
			pose("Lid", Vector3(0.062 * rock, 0.018 * lift, -0.046 * rock), Vector3(0.022 * lift, 0.02 + 0.053 * absf(rock), 0))
		"recon_satellite":
			var sun := 0.37 * sin(t * 0.53)
			pose("WingL", Vector3(sun, 0, 0))
			pose("WingR", Vector3(sun + 0.18 * sin(0.4) * cos(t * 0.53), 0, 0))
			var sweep := sin(t * 1.35)
			pose("Dish", Vector3(0.34 * sin(t * 1.9), 0.82 * sweep * (1.35 - 0.35 * sweep * sweep), 0))


func _repair_node() -> void:
	var core := part("Core")
	var on := core != null and core.visible
	var lit := ease_in_out(level("lit", 1.0 if on else 0.0, 0.7, 1.0 if on else 0.0))
	var sag := 1.0 - lit
	for i in 3:
		var phase := t * 1.95 + i * TAU / 3.0
		var blend := smoothstep(0.0, 0.42, t)
		var start := 0.05 * sin(i * 2.1)
		var reach := lerpf(start, 0.078 * sin(phase), blend) * lit
		var elbow := lerpf(-1.5 * start, -0.19 * sin(phase - 0.54), blend) * lit
		pose("Arm%d" % i, Vector3(reach + 0.48 * sag, 0, 0))
		pose("Arm%d/Fore%d" % [i, i], Vector3(elbow - 0.83 * sag * sag, 0, 0))
