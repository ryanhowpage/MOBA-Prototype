extends "res://entities/models/quasar.gd"
## Galaxy Eater, a skin for Quasar in three forms (Hungry Spark, Swallowed
## Stars, Spiral Galaxy). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/quasar_galaxy_eater.py) and rest at zero turn.
## Quasar's own _core is the star in her chest, _rings[0] the thin ring behind
## her head in every form, _sash the torn end of cloth at her left hip.

const DISC := preload("res://visuals/skins/quasar_galaxy_eater_disc.gdshader")
## Where the galaxy turns: round her waist, leaning a little.
const GALAXY_AT := Vector3(0, 0.10, 0)
const GALAXY_LEAN := Vector3(0.20, 0, -0.16)
const GALAXY_R := 0.88

var _maw: Node3D  ## The mouth round the star in her chest, facing +Z: teeth in every form. Scale it to open and close.
var _stars: Node3D  ## Form 2: the stars she swallowed, on a ring round her shoulders; form 3: five of them, loose. Turn y. Empty in form 1.
var _galaxy: Node3D  ## Form 3 only: the middle of the galaxy round her waist; its Y axis is the disc's. Turn it round its own Y (rotate_object_local).
var _arms: Array[Node3D] = []  ## Form 3 only: the galaxy's four spiral arms of stars, each round the middle: turn y to wind them, scale or move them out to let them fly.
var _crown: Node3D  ## The tip of the hood; forms 2 and 3: a crown of star points on it.
var _cape: Node3D  ## The torn cloak, from the shoulders: turn x to blow it back (positive).
var _sleeve_l: Node3D  ## The hanging end of the left sleeve, from the wrist.
var _sleeve_r: Node3D  ## The right one.

var _disc: MeshInstance3D  ## The galaxy's haze, on _galaxy.
var _disc_mat: ShaderMaterial


func _build() -> void:
	super()
	_maw = pivot(Vector3(0, 0.46, 0.14), torso)
	_stars = pivot(Vector3(0, 0.60, 0), torso)
	_galaxy = pivot(GALAXY_AT, torso)
	_galaxy.rotation = GALAXY_LEAN
	for i in 4:
		_arms.append(pivot(Vector3.ZERO, _galaxy))
	_crown = pivot(Vector3(0, 0.12, 0), head)
	_cape = pivot(Vector3(0, 0.66, -0.17), torso)
	_sleeve_l = pivot(Vector3(0, 0.12, 0), hand_l)
	_sleeve_r = pivot(Vector3(0, 0.12, 0), hand_r)
	_disc_mat = ShaderMaterial.new()
	_disc_mat.shader = DISC
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * GALAXY_R * 2.0
	_disc = part(plane, _disc_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _galaxy)
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc.visible = false


func _on_form() -> void:
	super()
	_disc.visible = form == 3
