extends FxKit
## Flashpoint's effects: licking flames, furnace vents and molten seams.

## Edge, body and heart of the flames: vent fire, the bolt's plasma, the core.
const FIRE := ["D9500C", "FF9A1F", "FFE97A"]
const PLASMA := ["F08A1C", "FFC83C", "FFFBE0"]
const CORE := ["C93A06", "FF8412", "FFE566"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/flashpoint.gdshader")
	grounds = ["pilot_light", "flare", "plasma", "jacket", "meltdown"]
	shapes = ["plasmoid"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"flare":
			FlameFx.light(root, FIRE, FlameFx.ring(6, 0.7 * sc, 0.8, 1.2 * sc), 0.5)
		"plasma":
			FlameFx.light(root, FIRE, FlameFx.ring(4, 0.55 * sc, 0.85, 1.4 * sc), 0.4)
		"jacket":
			# A wall of fire closes around the body and climbs past the head.
			FlameFx.light(root, FIRE, FlameFx.ring(11, 0.95 * sc, 1.0, 2.2 * sc), 0.8)
		"meltdown":
			FlameFx.light(root, FIRE, FlameFx.ring(8, 0.85 * sc, 1.0, 1.8 * sc), 0.7)
		_:
			FlameFx.light(root, FIRE, FlameFx.ring(5, 0.6 * sc, 0.65, 0.9 * sc), 0.5)


## Pilot lights catch in the vents and grow until the flare.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var r: float = area.radius
	var fire := FlameFx.light(tel, FIRE, FlameFx.ring(6 if rec.ground == "flare" else 10, r * 0.6, 0.8, 1.1), 60.0)
	fire.power = 0.15
	fire.create_tween().tween_property(fire, "power", 0.8, maxf(area.delay, 0.05)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.ground == "meltdown":
		# The core goes up: a pillar of fire, then the seams all around it.
		var core := FlameFx.ring(4, r * 0.16, r * 0.62, r * 1.15)
		FlameFx.light(root, CORE, core + FlameFx.ring(8, r * 0.48, r * 0.55, r * 0.8, 0.05)
				+ FlameFx.ring(13, r * 0.8, r * 0.42, r * 0.45, 0.12), 0.95)
	else:
		FlameFx.light(root, FIRE, FlameFx.ring(4, r * 0.24, r * 0.8, r * 1.25)
				+ FlameFx.ring(10, r * 0.7, r * 0.6, r * 0.8, 0.05), 0.75)


## Low flames lick around the feet for as long as the shield holds.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	FlameFx.light(root, FIRE, FlameFx.ring(9, 0.85 * sc, 0.7, 0.8 * sc, 0.25), life * 1.5)


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var hot := DarkRelay.glow_mat(rec.color, 2.2)
	var core := DarkRelay.glow_mat(rec.accent.lerp(Color.WHITE, 0.3), 2.6)
	# A compressed sun with two off-axis magnetic confinement loops.
	var sun := SphereMesh.new()
	sun.radius = w * 0.30
	sun.height = sun.radius * 2.0
	sun.radial_segments = 16
	sun.rings = 8
	AbilityFx._mesh(node, sun, core, Vector3.ZERO, Vector3.ZERO)
	var orbit := TorusMesh.new()
	orbit.inner_radius = w * 0.37
	orbit.outer_radius = w * 0.47
	orbit.rings = 24
	orbit.ring_segments = 6
	for tilt in [-1.0, 1.0]:
		var loop := AbilityFx._mesh(node, orbit, hot, Vector3.ZERO, Vector3(0, 0, tilt * 38.0))
		loop.scale.z = 1.55
	# Its tail streams out behind.
	var back := Vector3.FORWARD
	FlameFx.light(node, PLASMA, [[Vector3.ZERO, w * 1.5, w * 3.4, 0.0, back],
		[Vector3(w * 0.22, 0, 0), w * 0.9, w * 2.3, 0.0, back], [Vector3(-w * 0.22, 0, 0), w * 0.9, w * 2.6, 0.0, back]], 60.0)


## Basic attack: a spit of the plasma at his chest, burning all the way.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.flame(node, FIRE, [[Vector3(0, 0, 0.16), 0.5, 1.15, Vector3.FORWARD], [Vector3(0.1, 0.02, 0.08), 0.3, 0.85, Vector3(0.12, 0.05, -1)], [Vector3(-0.1, 0.02, 0.08), 0.3, 0.95, Vector3(-0.12, 0.05, -1)]], HandShots.FLIGHT)
	HandShots.flame(node, PLASMA, [[Vector3(0, 0, 0.18), 0.28, 0.6, Vector3.FORWARD]], HandShots.FLIGHT)
	AbilityFx.particles(node, {"tex": "dot", "col": Color(1.8, 0.9, 0.3), "sphere": 0.1, "amount": 12, "life": 0.45, "speed": 0.6, "spread": 180.0, "gravity": Vector3(0, 1.5, 0), "size": 0.07, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.flame(f, FIRE, [[Vector3.ZERO, 0.34, 0.5, Vector3(0.7, 0.3, 1)], [Vector3.ZERO, 0.34, 0.5, Vector3(-0.7, 0.3, 1)], [Vector3.ZERO, 0.3, 0.45, Vector3(0, 1, 0.8)]], 0.25)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	FlameFx.light(root, FIRE, FlameFx.ring(6, 0.24, 0.36, 0.7).map(func(t: Array) -> Array: return [t[0] - Vector3(0, 0.35, 0), t[1], t[2], t[3]]), 0.4)
	HandShots.burst(root, PLASMA, 6, 0.5, 0.15, 0.26, -0.6)
