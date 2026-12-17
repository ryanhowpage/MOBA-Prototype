class_name AbilityRangePreview
extends Node3D
## Visual only: what an ability reaches, drawn on the ground around a
## Voyager while the player hovers its icon on the ability panel. A ring
## shows the cast range, and the ability's shape sits inside it, pointing the
## way the Voyager faces: a strip for skillshots, hooks, waves and corridors,
## a fan for cones, a circle at the far end for ground-targeted areas, and a
## circle around the Voyager for abilities centered on them.

const COL_RANGE := Color(1, 1, 1, 0.55)
const COL_SHAPE := Color(DarkRelay.UI_LINE, 0.22)
const COL_EDGE := Color(DarkRelay.UI_LINE, 0.9)

## Kinds drawn as a strip from the Voyager out to cast_range.
const LINE_KINDS := ["skillshot", "hook", "grapple", "pin_shot", "wave", "corridor", "dash", "engage_dash", "blink", "slide_step", "pin_down", "ram", "pod_spike", "ripcord", "evac", "siren_pulse", "all_hands"]
## Kinds that hit around the Voyager (radius, or ally_radius for team buffs).
const SELF_KINDS := ["repulse", "field", "team_shield", "guard_allies", "scatter", "burn", "jammer", "reveal", "midnight"]

var champ = null
var ability: AbilityData = null
var _shape: Node3D
var _reach := 0.0


func setup(c, a: AbilityData) -> void:
	champ = c
	ability = a


func _ready() -> void:
	top_level = true
	_build()


func _process(_delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or not champ.alive:
		visible = false
		return
	visible = true
	if ability != null and ability.kind in ["pod_spike", "ripcord"] and _reach != DrogueKit.cast_range(champ, ability.key, ability):
		for child in get_children():
			remove_child(child)
			child.queue_free()
		_build()
	var p: Vector3 = champ.global_position
	global_position = Vector3(p.x, 0.04, p.z)
	if _shape != null:
		_shape.rotation.y = champ.rotation.y


func _build() -> void:
	var a := ability
	if a == null:
		return
	if DroneDruidKit.is_spawn(a) or a.kind in ["hot_mags", "twin_overclock", "empower", "brood_shift"]:
		return
	var reach := DrogueKit.cast_range(champ, a.key, a)
	_reach = reach
	if reach > 0.0 and not a.kind in SELF_KINDS:
		add_child(_ring(reach, COL_RANGE, 0.05))
	_shape = Node3D.new()
	add_child(_shape)
	if a.kind in ["cone", "spanner_swing"] and a.rectangle_width <= 0.0:
		_shape.add_child(_fan(reach, a.cone_angle))
	elif a.kind in LINE_KINDS or a.rectangle_width > 0.0:
		var w := a.rectangle_width if a.rectangle_width > 0.0 else maxf(a.width, 0.4)
		if a.kind == "ram":
			w = a.radius * 2.0
		var strip := _plane(Vector2(w, reach))
		strip.position = Vector3(0, 0, reach * 0.5)
		_shape.add_child(strip)
	elif a.kind == "area":
		var disc := _disc(a.radius)
		disc.position = Vector3(0, 0, reach)
		_shape.add_child(disc)
		var edge := _ring(a.radius, COL_EDGE, 0.04)
		edge.position = disc.position
		_shape.add_child(edge)
	elif a.kind == "transfer_orbit":
		_mooring_rings()
		var land := _ring(a.radius, COL_EDGE, 0.04)
		_shape.add_child(land)
	elif a.kind in SELF_KINDS or reach <= 0.0:
		var r := a.ally_radius if a.ally_radius > 0.0 else a.radius
		if r > 0.0:
			_shape.add_child(_disc(r))
			_shape.add_child(_ring(r, COL_EDGE, 0.04))


## Transfer Orbit: each of the Voyager's Moorings gets a filled circle of its
## sight radius, where the ultimate can land anywhere. Drawn in world space
## (the buoys don't move). Online the client's puppet buoys carry no owner,
## so a buoy of the Voyager's team with no owner counts as its own.
func _mooring_rings() -> void:
	var holder := Node3D.new()
	holder.top_level = true
	add_child(holder)
	for u in Game.units:
		if not is_instance_valid(u) or not u is MooringBuoy or not u.alive or u.team != champ.team:
			continue
		if u.owner_champ != null and u.owner_champ != champ:
			continue
		var at := Vector3(u.global_position.x, 0.04, u.global_position.z)
		var disc := _disc(u.sight_radius)
		disc.position = at
		holder.add_child(disc)
		var edge := _ring(u.sight_radius, COL_EDGE, 0.05)
		edge.position = at
		holder.add_child(edge)


func _ring(r: float, c: Color, thick: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = maxf(r - thick, 0.01)
	t.outer_radius = r + thick
	mi.mesh = t
	mi.scale.y = 0.05
	mi.material_override = Unit.make_ground_mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _disc(r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.02
	mi.mesh = cyl
	mi.material_override = Unit.make_ground_mat(COL_SHAPE)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _plane(size: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var m := Unit.make_ground_mat(COL_SHAPE)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A flat fan `length` long and `angle_deg` wide, pointing along +Z.
func _fan(length: float, angle_deg: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(angle_deg) * 0.5
	var steps := 16
	for i in steps:
		var a0 := -half + (2.0 * half) * float(i) / steps
		var a1 := -half + (2.0 * half) * float(i + 1) / steps
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(sin(a0), 0, cos(a0)) * length)
		st.add_vertex(Vector3(sin(a1), 0, cos(a1)) * length)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Unit.make_ground_mat(COL_SHAPE)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
