class_name PlacedGear
extends RefCounted
## The solid things Voyagers set down, drop or leave behind, as models of
## their own: Photon's mirror on its stand, Lagrange's mooring buoy,
## Astronaut's field sample, Summit's landing beacon and the pack shell, axe
## and rope she drops, and Vesper's Proximity Mine. Each is sculpted
## (tools/npc_meshes/npcs/<id>.py, drawn through NpcSculpt) in its owner's
## colors; the plain parts below are the rig the sculpt hangs on and what
## draws if its mesh is missing.
##
## Presentation only: whoever places the thing owns its timing, size and
## rules, and animates the named nodes. Build one with the function named
## after it; mat() gives the material of a named part (lamps, glass).

## id -> [paint, trim, roundness, ink width (m)], as in NpcLook. These are
## small things seen from far off, so the ink is thinner than on a unit.
const LOOKS := {
	"photon_mirror": [Color("F1ECDC"), Color("22384C"), 0.3, 0.018],
	"lagrange_buoy": [Color("E39A2C"), Color("50554F"), 0.45, 0.018],
	"astronaut_sample": [Color("F3EEE2"), Color("4A5160"), 0.45, 0.014],
	"summit_beacon": [Color("EAD9B2"), Color("444A53"), 0.45, 0.014],
	"summit_shell": [Color("EAD9B2"), Color("4A4F57"), 0.45, 0.018],
	"summit_axe": [Color("C4362B"), Color("444A53"), 0.3, 0.014],
	"summit_rope": [Color("C4362B"), Color("8E2219"), 0.9, 0.012],
	"vesper_mine": [Color("DDD6C4"), Color("3A4245"), 0.45, 0.013],
}
## Voyager id -> the gear it can put in the world (MatchLoading warms these).
const OWNERS := {
	"photon": ["photon_mirror"],
	"lagrange": ["lagrange_buoy"],
	"astronaut": ["astronaut_sample"],
	"summit": ["summit_beacon", "summit_shell", "summit_axe", "summit_rope"],
	"vesper": ["vesper_mine"],
}

const LAMP_GOLD := Color("FFD27A")
const ROSE := Color("FF5AB4")
const GLASS_CREAM := Color(1.0, 0.95, 0.66)


## Any of the above by id, in a team's color (tools, tests and warm-up).
static func build(id: String, team_color: Color) -> Node3D:
	match id:
		"photon_mirror":
			return photon_mirror(team_color)
		"lagrange_buoy":
			return lagrange_buoy(team_color)
		"astronaut_sample":
			return astronaut_sample(team_color)
		"summit_beacon":
			return summit_beacon(team_color)
		"summit_shell":
			return summit_shell(team_color)
		"summit_axe":
			return summit_axe()
		"summit_rope":
			return summit_rope()
		_:
			return vesper_mine(team_color)


## The material of the part named `part` (its node stays once sculpted).
static func mat(model: Node3D, part: String) -> StandardMaterial3D:
	var n := model.find_child(part, true, false) as MeshInstance3D
	return n.material_override as StandardMaterial3D if n != null else null


## Puts `id` in place of what `holder` draws, once. For a node of a Voyager's
## own model (Summit's dropped pack, axe and rope): its parts stay in the tree
## unseen, because the Voyager's sculpted body is matched against them.
static func dress(holder: Node3D, id: String, team_color := Color.WHITE) -> void:
	if holder.has_node("Gear") or not NpcSculpt.has_mesh(id):
		return
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		mi.visible = false
	var m := build(id, team_color)
	m.name = "Gear"
	holder.add_child(m)


## Draws a Voyager's gear once behind the loading screen, so the first cast
## neither loads a mesh nor compiles a material.
static func warm(root: Node3D, champion_id: String) -> void:
	for id: String in OWNERS.get(champion_id, []):
		root.add_child(build(id, Color.WHITE))


# ------------------------------------------------------------ the models

## Photon's mirror (Mirror): a brass-framed hexagonal pane in the yoke she
## unbolted from a mast, held up by a beam from its lamp stand. "Panel" turns
## and bobs; "Pane" is the glass, brighter while an ability aims at it.
static func photon_mirror(team_color: Color) -> Node3D:
	var root := _root("photon_mirror")
	var stand := _node(root, "Stand")
	_part(stand, "Pylon", PropLook.cyl(0.025, 0.06, 1.0), PropLook.light(Color.WHITE, 2.0), Vector3(0, 0.5, 0))
	var panel := _node(root, "Panel", Vector3(0, 1.35, 0))
	var glass := DarkRelay.glow_mat(GLASS_CREAM, 1.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.55
	glass.metallic = 1.0
	glass.roughness = 0.05
	_part(panel, "Pane", PropLook.cyl(0.42, 0.42, 0.03, 6), glass, Vector3.ZERO, Vector3(90, 0, 0))
	_part(panel, "Frame", _torus(0.42, 0.48, 6, 4), PropLook.light(Color.WHITE, 2.4), Vector3.ZERO, Vector3(90, 0, 0))
	_part(panel, "Team", PropLook.box(Vector3.ONE * 0.12), PropLook.team_light(team_color), Vector3(0, 0.55, 0))
	return _finish(root)


## Lagrange's Mooring (MooringBuoy): one of the marker buoys from her
## shoulders, on a weighted mooring foot. "Orb" is the float, "Spin" the
## balance ring with its two lit pips that turns round it.
static func lagrange_buoy(team_color: Color) -> Node3D:
	var root := _root("lagrange_buoy")
	var amber: Color = MooringBuoy.AMBER
	var trim := PropLook.trim(PropLook.GEAR[1], 0.025)
	var foot := _node(root, "Foot")
	_part(foot, "Weight", PropLook.cyl(0.2, 0.26, 0.12, 6), trim, Vector3(0, 0.06, 0)).set_meta("sharp", true)
	_part(foot, "Mast", PropLook.cyl(0.05, 0.1, 0.7), trim, Vector3(0, 0.45, 0))
	_part(foot, "Team", PropLook.cyl(0.18, 0.18, 0.04), PropLook.team_light(team_color), Vector3(0, 0.05, 0))
	var orb := _node(root, "Orb", Vector3(0, 0.95, 0))
	_part(orb, "Float", PropLook.ball(0.2), PropLook.body(amber.darkened(0.25), 0.025)).scale = Vector3(1.0, 0.85, 1.0)
	_part(orb, "Lamp", PropLook.cyl(0.215, 0.215, 0.07), PropLook.light(amber))
	_part(orb, "Cap", PropLook.cyl(0.03, 0.06, 0.16), trim, Vector3(0, 0.22, 0))
	var spin := _node(root, "Spin", Vector3(0, 0.95, 0))
	var tilt := _node(spin, "Tilt")
	tilt.rotation.x = 1.2
	_part(tilt, "Hoop", _torus(0.33, 0.39, 40, 8), PropLook.body(PropLook.GEAR[0], 0.02))
	var pip := PropLook.light(amber.lightened(0.2))
	for s in [1.0, -1.0]:
		_part(tilt, "Pip" if s > 0.0 else "Pip2", PropLook.ball(0.05, 12), pip, Vector3(0.36 * s, 0, 0))
	return _finish(root)


## Astronaut's field sample (FieldSample): a glass vial of nebula in brass
## caps, like the three on his chest strap. "Core" is the sample's own glow.
static func astronaut_sample(team_color: Color) -> Node3D:
	var root := _root("astronaut_sample")
	var glow := sample_glow(team_color)
	var glass := DarkRelay.glow_mat(Color(0.85, 0.95, 1.0), 0.3)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.3
	_part(root, "Glass", PropLook.cyl(0.14, 0.14, 0.5), glass)
	_part(root, "Core", PropLook.ball(0.1), PropLook.light(glow, ArtDirection.CORE_ENERGY))
	var cap := PropLook.trim(PropLook.GEAR[1], 0.02)
	_part(root, "Lid", PropLook.cyl(0.16, 0.16, 0.08), cap, Vector3(0, 0.29, 0))
	_part(root, "Base", PropLook.cyl(0.16, 0.13, 0.06), cap, Vector3(0, -0.28, 0))
	_part(root, "Team", PropLook.cyl(0.165, 0.165, 0.03), PropLook.light(glow), Vector3(0, 0.235, 0))
	return _finish(root)


## The light of a sample: nebula green leaning to its team's color.
static func sample_glow(team_color: Color) -> Color:
	return team_color.lerp(Color(0.6, 1.0, 0.9), 0.5)


## Summit's landing beacon, planted where Peak Drop lifts off: the caged
## lamp from the side of the pack, on its folding tripod.
static func summit_beacon(team_color: Color) -> Node3D:
	var root := _root("summit_beacon")
	_part(root, "Post", PropLook.cyl(0.04, 0.04, 0.7), PropLook.trim(PropLook.GEAR[1], 0.014), Vector3(0, 0.35, 0))
	_part(root, "Lamp", PropLook.ball(0.05), PropLook.light(LAMP_GOLD, 2.0), Vector3(0, 0.8, 0))
	_part(root, "Team", PropLook.cyl(0.045, 0.045, 0.03), PropLook.team_light(team_color), Vector3(0, 0.62, 0))
	return _finish(root)


## The cream outer shell of Summit's pack, dropped in Second Wind. Same place
## and size as the one on her back (its origin is the pack's, not its middle).
static func summit_shell(team_color: Color) -> Node3D:
	var root := _root("summit_shell")
	_part(root, "Bag", PropLook.box(Vector3(0.36, 0.7, 0.24)), PropLook.body(LOOKS["summit_shell"][0], 0.018), Vector3(0, 0.03, -0.15))
	_part(root, "Team", PropLook.box(Vector3(0.37, 0.03, 0.25)), PropLook.team_light(team_color), Vector3(0, 0.27, -0.15))
	return _finish(root)


## Summit's ice axe where it falls when she dies: handle along +Y from the
## grip, pick toward +Z, like the one in her hand.
static func summit_axe() -> Node3D:
	var root := _root("summit_axe")
	_part(root, "Shaft", PropLook.cyl(0.022, 0.026, 0.78, 6), PropLook.body(LOOKS["summit_axe"][0], 0.014), Vector3(0, 0.27, 0))
	_part(root, "Pick", PropLook.box(Vector3(0.045, 0.06, 0.36)), PropLook.trim(PropLook.GEAR[1], 0.014), Vector3(0, 0.66, 0.05))
	return _finish(root)


## The rope that slides off Summit's pack when she dies: a coil at the origin
## and a loose end out along +Z (the model stretches it as it runs out).
static func summit_rope() -> Node3D:
	var root := _root("summit_rope")
	var red := PropLook.body(LOOKS["summit_rope"][0], 0.012)
	_part(root, "Line", PropLook.box(Vector3(0.035, 0.03, 1.0)), red, Vector3(0, 0, 0.5))
	_part(root, "Coil", _torus(0.06, 0.12, 14, 8), red)
	return _finish(root)


## Vesper's Proximity Mine, grown from the one she keeps at her feet so it
## reads from the game camera. "Eye" is its rose lamp; "Arm0" to "Arm2" fold
## out as it lands.
static func vesper_mine(team_color: Color) -> Node3D:
	var root := _root("vesper_mine")
	_part(root, "Shell", PropLook.cyl(0.18, 0.28, 0.12, 14), PropLook.body(LOOKS["vesper_mine"][0], 0.018), Vector3(0, 0.08, 0))
	_part(root, "Eye", PropLook.ball(0.08), PropLook.light(ROSE), Vector3(0, 0.17, 0))
	_part(root, "Team", PropLook.cyl(0.285, 0.285, 0.03), PropLook.team_light(team_color), Vector3(0, 0.06, 0))
	for i in 3:
		var arm := _node(root, "Arm%d" % i, Vector3(0, 0.07, 0))
		arm.rotation.y = TAU * i / 3.0
		_part(arm, "Foot%d" % i, PropLook.box(Vector3(0.1, 0.03, 0.12)), PropLook.trim(PropLook.GEAR[1], 0.018), Vector3(0, -0.05, 0.32))
	return _finish(root)


## A Proximity Mine lying in `area` (an AreaEffect) for as long as the area
## warns: `parent` is the warning, so the mine is seen exactly when it is.
static func lay_mine(parent: Node3D, area: Node) -> void:
	var m := vesper_mine(Game.team_color(area.team))
	m.name = "ProximityMine"
	parent.add_child(m)
	var arming := MineArming.new()
	arming.mine = m
	arming.area = area
	m.add_child(arming)


## The mine lands, folds its arms out, then blinks faster and faster until
## the area goes off.
class MineArming extends Node:
	const LAND := 0.16
	const UNFOLD := 0.18
	var mine: Node3D
	var area: Node
	var _eye: StandardMaterial3D
	var _arms: Array[Node3D] = []
	var _beat := 0.0

	func _ready() -> void:
		_eye = PlacedGear.mat(mine, "Eye")
		for i in 3:
			_arms.append(mine.get_node("Arm%d" % i))
		_process(0.0)

	func _process(delta: float) -> void:
		if area == null or not is_instance_valid(area):
			return
		var t: float = area._time
		var fall := clampf(t / LAND, 0.0, 1.0)
		mine.position.y = 0.55 * (1.0 - fall * fall)
		mine.rotation.y = (1.0 - fall) * 2.5
		var out := clampf((t - LAND) / UNFOLD, 0.0, 1.0)
		for arm in _arms:
			arm.rotation.x = lerpf(-1.15, 0.0, ease(out, 0.4))
		var u := clampf(t / maxf(area.delay, 0.01), 0.0, 1.0)
		_beat += delta * lerpf(3.0, 14.0, u)
		var lit := out > 0.0 and fmod(_beat, 1.0) < 0.5
		_eye.emission_energy_multiplier = ArtDirection.GLOW_CAP if lit else 0.35


# ------------------------------------------------------------ helpers

static func _root(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = id.to_pascal_case()
	n.set_meta("gear", id)
	return n


static func _node(parent: Node3D, called: String, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = called
	n.position = at
	parent.add_child(n)
	return n


static func _part(parent: Node3D, called: String, mesh: Mesh, m: Material, at := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := PropLook.part(parent, mesh, m, at, rot_deg)
	mi.name = called
	return mi


static func _torus(inner: float, outer: float, rings: int, sides: int) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = rings
	t.ring_segments = sides
	return t


## Swaps the parts for the sculpt; light and glass throw no shadow.
static func _finish(root: Node3D) -> Node3D:
	var id: String = root.get_meta("gear")
	NpcSculpt.apply(root, id, LOOKS[id])
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as StandardMaterial3D
		if m != null and (m.emission_enabled or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root
