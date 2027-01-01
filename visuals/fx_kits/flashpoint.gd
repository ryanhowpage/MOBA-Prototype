class_name FlashpointFx
extends FxKit
## Flashpoint's effects: licking flames, furnace vents and molten seams. What
## the kit (abilities/kits/flashpoint_kit.gd) leaves on the ground is drawn here
## too: scorch() and blaze(), called each frame with the zone, and heat(), the
## fire in the vents. A skin's own effects override the matching *_look().

## Edge, body and heart of the flames: vent fire, the bolt's plasma, the core.
const FIRE := ["D9500C", "FF9A1F", "FFE97A"]
const PLASMA := ["F08A1C", "FFC83C", "FFFBE0"]
const CORE := ["C93A06", "FF8412", "FFE566"]
const STEAM := [Color("CDB391"), Color("FFF8EA")]
const SOOT := Color("2A211C")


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


## Heat Shield's fire goes on with the cast.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "jacket":
		var a: AbilityData = u.abilities.get("E") if u.get("abilities") is Dictionary else null
		AbilityFx.aura(u, rec, a.duration if a != null and a.is_kit() else float(ev.get("dur", 2.5)), "shield")


# ------------------------------------------------------- what the kit reports

func moment(what: String, ev: Dictionary, _u, _target, root: Node3D, rec: Dictionary) -> void:
	var r := float(ev.get("r", 1.0))
	match what:
		"steam":
			AbilityFx.ground_flash(root, rec, r, rec.color)
			steam(root, r, float(ev.get("n", 0)) / 10.0)
		"ignite":
			ignite(root, r)
		"overheat":
			burn_back(root)


## A ring of steam that rolls out to `r`, thicker and with fire in it the more
## heat was in it.
func steam(root: Node3D, r: float, hot: float) -> void:
	# A puff thrown at v m/s ends v / 3 m farther out (PuffFx's drag).
	PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(18 + roundi(12.0 * hot), 0.6, 1.3 + 0.6 * hot, (r - 1.2) * 3.0, 0.9), 1.0, 0.85)
	if hot > 0.3:
		FlameFx.light(root, FIRE, FlameFx.ring(8 + roundi(8.0 * hot), r * 0.8, 0.6, 0.5 + 0.6 * hot, 0.08), 0.4)


func ignite(root: Node3D, r: float) -> void:
	FlameFx.light(root, CORE, FlameFx.ring(10, r * 0.6, r * 0.45, r * 0.75), 0.45)


## The heat bites its owner.
func burn_back(root: Node3D) -> void:
	FlameFx.light(root, CORE, FlameFx.ring(6, 0.5, 0.6, 1.9), 0.45)


# ------------------------------------------------------ things on the ground

static func _draw(z: KitZone, key: String, how: StringName) -> void:
	if not z.has_meta("rec"):
		z.set_meta("rec", FxCatalog.recipe(key, "", z))
		z.set_meta("look", {})
	FxKit.script_for(z.get_meta("rec")).call(how, z, z.get_meta("rec"), z.get_meta("look"))
	SkinKit.painting = null


static func scorch(z: FlashpointKit.Scorch, _delta: float) -> void:
	_draw(z, "flashpoint:Q", &"scorch_look")


static func blaze(z: FlashpointKit.Blaze, _delta: float) -> void:
	_draw(z, "flashpoint:W", &"blaze_look")


## Black deck with embers still in the vents' pattern. No rim: it hurts nobody.
func scorch_look(z: FlashpointKit.Scorch, rec: Dictionary, look: Dictionary) -> void:
	if look.is_empty():
		var soot := AbilityFx.sprite(Color(SOOT, 0.75), z.radius * 2.3, "smoke", Vector3(0, 0.04, 0))
		soot.rotation.x = -PI / 2.0
		z.add_child(soot)
		look.soot = soot.material_override
		look.soot.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		look.soot.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		look.floor = AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, rec.color, "flare")
		look.floor.set_shader_parameter("edge_width", 0.0)
		look.fire = smolder(z)
	var there := clampf(z.left / 0.8, 0.0, 1.0)
	look.soot.albedo_color.a = 0.75 * there
	look.floor.set_shader_parameter("fade", there * (0.35 + 0.1 * sin(z.left * 5.0)))
	look.fire.power = 0.7 * there


## The low flames left on a scorch mark; anything with a `power`.
func smolder(z: KitZone):
	return FlameFx.light(z, CORE, FlameFx.ring(5, z.radius * 0.6, 0.35, 0.35), 60.0)


## Fire all over the spot, with the rim of what hurts.
func blaze_look(z: FlashpointKit.Blaze, rec: Dictionary, look: Dictionary) -> void:
	if look.is_empty():
		look.floor = AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, rec.color, "meltdown")
		AbilityFx.mark_zone(look.floor, z.team, z.caster.abilities.get("W") if is_instance_valid(z.caster) else null)
		look.fire = flames(z)
	var there := clampf(z.left / 0.4, 0.0, 1.0)
	look.floor.set_shader_parameter("fade", there * 0.8)
	look.fire.power = there


func flames(z: KitZone):
	return FlameFx.light(z, FIRE, FlameFx.ring(5, z.radius * 0.3, 0.7, 0.9) + FlameFx.ring(12, z.radius * 0.78, 0.65, 0.8), 60.0)


# ------------------------------------------------------------- heat on the body

## Fire standing in the back vents, higher the hotter `c` is (0 to 1).
static func heat(c: Champion, hot: float, look: Dictionary) -> void:
	if c.model == null or not c.model.has_method("stacks"):
		return
	c.model.heat = hot
	if look.get("model") != c.model or not is_instance_valid(look.get("root")):
		look.model = c.model
		look.root = null
		look.fires = []
	if hot <= 0.01 or not c.alive:
		if is_instance_valid(look.get("root")):
			look.root.queue_free()
		look.model = null
		return
	if look.root == null:
		var kit := FxKit.script_for(FxCatalog.recipe("passive:flashpoint", "", c))
		var root := Node3D.new()
		c.model.stacks().add_child(root)
		look.root = root
		look.fires = kit.stack_fires(root, c.model.stack_tops())
		SkinKit.painting = null
	for fire in look.fires:
		fire.power = hot * (1.0 if hot < 1.0 else 1.25 + 0.2 * sin(Game.match_time * 14.0))


## A flame on each of `tops`; each needs a `power`.
func stack_fires(root: Node3D, tops: Array) -> Array:
	return tops.map(func(at: Vector3): return FlameFx.light(root, CORE, [[at, 0.42, 0.95, 0.0], [at, 0.3, 0.7, 0.0]], 3600.0))
