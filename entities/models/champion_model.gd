class_name ChampionModel
extends Node3D
## A champion's low-poly body in the Dark Relay style, built from primitive
## meshes in code, with simple procedural animation (idle, move, attack wind-up
## and release, cast). Presentation only: it reads the champion's state each
## frame and never changes the simulation.
##
## One script per champion lives next to this file, named after the champion
## (`dart.gd` for Dart). It extends ChampionModel and overrides `_build()` to
## add parts and `_pose()` to move them. A champion without a model script
## keeps the plain capsule from Champion._build_visual().
##
## Local +Z is the front (Unit.face_point turns the champion that way).
## Height: about 2 m tall for a person, so the health bar at 2.7 m clears it.

const MODEL_DIR := "res://entities/models/"

## Signature tint from the champion data, and the team colour for edges.
var tint := Color.WHITE
var team_color := Color.WHITE

## Animation inputs, set by update_state() every frame.
var time := 0.0
## 0 standing still, 1 moving at full speed; eases between the two.
var move_blend := 0.0
## True while an auto-attack winds up.
var winding_up := false
## 0..1 progress of the current wind-up (eases in while winding_up).
var windup_blend := 0.0
## Jumps to 1 when an attack releases, then decays to 0.
var attack_kick := 0.0
## Jumps to 1 when an ability is cast, then decays to 0.
var cast_pulse := 0.0
## Kind of the last ability cast ("dash", "shield", ...), for models that
## react differently per kind.
var cast_kind := ""
var stunned := false

## Shared materials, made in setup() so every part of one model shares them.
var mat_hull: StandardMaterial3D   ## Dark body with the glowing team edge.
var mat_trim: StandardMaterial3D   ## Dark body without an edge (inner parts).
var mat_tint: StandardMaterial3D   ## Softly lit signature colour.
var mat_core: StandardMaterial3D   ## Bright core light (eyes, visors, cells).
var mat_team: StandardMaterial3D   ## Team-coloured glow strips.


## Returns the model for `data`, or null when that champion has no model yet.
static func create(data: ChampionData, team_col: Color) -> ChampionModel:
	var path := MODEL_DIR + data.display_name.to_lower() + ".gd"
	if not ResourceLoader.exists(path):
		return null
	var script: Script = load(path)
	var m: ChampionModel = script.new()
	m.setup(data.color_tint, team_col)
	return m


func setup(champion_tint: Color, team_col: Color) -> void:
	tint = champion_tint
	team_color = team_col
	mat_hull = DarkRelay.hull_mat(tint.darkened(0.72))
	DarkRelay.add_rim(mat_hull, team_color, 0.045, 2.4)
	mat_trim = DarkRelay.hull_mat(tint.darkened(0.55))
	mat_tint = DarkRelay.glow_mat(tint, 1.0)
	mat_core = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.7), 3.0)
	mat_team = DarkRelay.glow_mat(team_color, 2.6)
	_build()
	_pose(0.0)


## Called by the champion every frame with its current state.
func update_state(delta: float, speed: float, max_speed: float, is_winding: bool, is_stunned: bool) -> void:
	time += delta
	var target_move := clampf(speed / maxf(max_speed, 0.1), 0.0, 1.0)
	move_blend = move_toward(move_blend, target_move, delta * 6.0)
	winding_up = is_winding
	windup_blend = move_toward(windup_blend, 1.0 if is_winding else 0.0, delta * (8.0 if is_winding else 5.0))
	attack_kick = move_toward(attack_kick, 0.0, delta * 4.0)
	cast_pulse = move_toward(cast_pulse, 0.0, delta * 2.2)
	stunned = is_stunned
	_pose(delta)


## The auto-attack just released (the shot left or the hit landed).
func on_attack() -> void:
	attack_kick = 1.0


## An ability was cast. `kind` is AbilityData.kind.
func on_cast(kind: String) -> void:
	cast_kind = kind
	cast_pulse = 1.0


# ------------------------------------------------------------ for subclasses

## Add the parts here.
func _build() -> void:
	pass


## Move the parts here from the animation inputs above.
func _pose(_delta: float) -> void:
	pass


## Adds a mesh part. `parent` defaults to the model itself.
func part(mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	(parent if parent != null else self).add_child(mi)
	return mi


## An empty joint to animate a group of parts around.
func pivot(pos := Vector3.ZERO, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(parent if parent != null else self).add_child(n)
	return n


static func box(w: float, h: float, d: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(w, h, d)
	return m


static func cyl(top: float, bottom: float, h: float, sides := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	return m


static func sphere(r: float, segs := 16) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = segs
	m.rings = segs / 2
	return m


static func torus(inner: float, outer: float, sides := 24) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = sides
	m.ring_segments = 6
	return m


static func prism(w: float, h: float, d: float) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(w, h, d)
	return m


## Smooth 0..1 for a value that eases in and out.
static func ease01(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
