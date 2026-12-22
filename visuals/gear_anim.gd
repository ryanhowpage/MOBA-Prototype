class_name GearAnim
extends StructureAnim
## Poses the shared gear (SharedGear) that moves on its own. The vision ward,
## the Null Buoy and the relay cells are moved by their own scripts.
##
## Kinds and pivots:
##   scan_probe       FanL, FanR (ducted fans on their axles; they spin on
##                    Y). ScanProbe turns the Gimbal.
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
			var spin := turn("fan", 28.0)
			pose("FanL", Vector3(0, spin, 0))
			pose("FanR", Vector3(0, -spin, 0))
		"signal_beacon":
			var o := ease_in_out(progress("open"))
			for i in 4:
				pose("Petal%d" % i, Vector3(-0.55 * (1.0 - o) + 0.04 * sin(t * 1.2 + i * 1.6) * o, 0, 0))
		"supply_pod":
			var down := ease_in_out(progress("land")) if landed else 0.0
			for i in 4:
				pose("Leg%d" % i, Vector3(0.6 * (1.0 - down), 0, 0))
		"repair_node":
			_repair_node()
		"salvage_crate":
			pose("Lid", Vector3(0.05 * sin(t * 2.1), 0, 0.04 * sin(t * 2.7)), Vector3(0, 0.02 + 0.02 * sin(t * 2.1), 0))
		"recon_satellite":
			pose("WingL", Vector3(0.18 * sin(t * 0.6), 0, 0))
			pose("WingR", Vector3(0.18 * sin(t * 0.6 + 0.4), 0, 0))
			pose("Dish", Vector3(0.3 * sin(t * 1.7), 0.5 * sin(t * 1.1), 0))


func _repair_node() -> void:
	var core := part("Core")
	var on := core != null and core.visible
	var lit := ease_in_out(level("lit", 1.0 if on else 0.0, 0.7, 1.0 if on else 0.0))
	for i in 3:
		var work := 0.05 * sin(t * 1.8 + i * 2.1) * lit
		pose("Arm%d" % i, Vector3(work + 0.35 * (1.0 - lit), 0, 0))
		pose("Arm%d/Fore%d" % [i, i], Vector3(-work * 1.5 - 0.7 * (1.0 - lit), 0, 0))
