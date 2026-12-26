extends "res://entities/models/magnetar.gd"
## Black Heart, a skin for Magnetar in three forms (Iron Cage, Bent Cage,
## Crushed Star). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/magnetar_black_heart.py) and rest at zero turn;
## they carry something in every form unless the line says otherwise.
## Magnetar's own _core is the star, _fields the thin lines of force round it.

const BEND := preload("res://visuals/skins/magnetar_black_heart_bend.gdshader")
const BARS := 8

var _cage: Node3D  ## The whole cage, round the star (it moves with the head).
var _bars: Array[Node3D] = []  ## Its eight iron bars, hinged at the bottom ring: bar i stands at 45 * i degrees from +X toward +Z, turned so that a positive x turn leans it outward and a negative one in over the star.
var _cap: Node3D  ## The ring that holds the bars at the top, with its hook. Lift or drop it.
var _chain_l: Node3D  ## The broken chain hanging from the collar at the left: turn x and z.
var _chain_r: Node3D  ## The right one.
var _lock: Node3D  ## The padlock on the breast: turn z. Form 3: what is left of it.
var _rib_l: Node3D  ## Forms 2 and 3: the bars that tore out of his back at the left and bend toward the star, from their root: turn z to spread them (positive), y to fold. Empty in form 1.
var _rib_r: Node3D  ## The right ones (negative z spreads them).

var _bend: MeshInstance3D  ## Form 3: the light bent round the star.
var _bend_mat: ShaderMaterial


func _build() -> void:
	super()
	_cage = pivot(Vector3.ZERO, head)
	for i in BARS:
		var a := TAU * i / BARS
		var bar := pivot(Vector3(cos(a) * 0.17, -0.215, sin(a) * 0.17), _cage)
		bar.rotation.y = PI * 0.5 - a
		_bars.append(bar)
	_cap = pivot(Vector3(0, 0.30, 0), _cage)
	_chain_l = pivot(Vector3(0.20, 0.62, 0.13), torso)
	_chain_r = pivot(Vector3(-0.20, 0.62, 0.13), torso)
	_lock = pivot(Vector3(0, 0.47, 0.19), torso)
	_rib_l = pivot(Vector3(0.09, 0.45, -0.19), torso)
	_rib_r = pivot(Vector3(-0.09, 0.45, -0.19), torso)
	_bend_mat = ShaderMaterial.new()
	_bend_mat.shader = BEND
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.78
	_bend = part(quad, _bend_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	_bend.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bend.visible = false


func _on_form() -> void:
	super()
	_bend.visible = form == 3
