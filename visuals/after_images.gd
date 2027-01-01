class_name AfterImages
extends RefCounted
## The after-images of Redshift, Hush, Tachyon and Mirage: see-through copies
## of the Voyager's own sculpted mesh, in the pose it has right now. The model
## script still says where each one stands and how strong it is, through a
## pivot and a material of its own. This draws them there, in place of the
## plain figures the mesh has on those pivots.
##
## Skins that only change colors, or share the Voyager's model script, get
## matching ones. A skin with a script of its own (Deep Space and Flagship)
## keeps the after-images made for it, apart from the ones in PLAIN.

const SHADER := preload("res://visuals/shaders/fx_after_image.gdshader")
## Marks a copy, so nothing takes it for a part of the body.
const GROUP := &"after_image"
## Voyager -> [the variable with its pivots, the one with their materials, the
## paint they take their color from in a skin, what they keep of the pivot's
## turn: "all", "yaw" (the copy leans by itself) or "none"].
const WHO := {
	"redshift": ["_ghosts", "_ghost_mats", "B12C67", "all"],
	"hush": ["_ghosts", "_ghost_mat", "4F3B76", "yaw"],
	"tachyon": ["_ghost", "_ghost_mat", "D9A93C", "none"],
	"mirage": ["_decoys", "_decoy_mats", "D99EED", "all"],
}
## Skins with a script of their own that left the plain figure as it was.
const PLAIN := ["tachyon_before_the_bell", "tachyon_clockwork_racer"]

var model: ChampionModel
var _turn := "all"
var _pivots: Array[Node3D] = []
var _paints: Array[StandardMaterial3D] = []
var _copies: Array[MeshInstance3D] = []


## The after-images of `m`, or null when it has none (or nothing to draw on).
static func attach(m: ChampionModel) -> AfterImages:
	if not WHO.has(m.voyager_id) or m.sculpted == null or not AbilityFx.enabled():
		return null
	if m.get_script().resource_path != "res://entities/models/%s.gd" % m.voyager_id and not m.skin_id in PLAIN:
		return null
	var row: Array = WHO[m.voyager_id]
	var out := AfterImages.new()
	out.model = m
	out._turn = row[3]
	var pivots = m.get(row[0])
	var paints = m.get(row[1])
	pivots = pivots if pivots is Array else [pivots]
	var swap: Dictionary = VoyagerSkins.entry(m.voyager_id, m.skin_id).get("swap", {}) if m.skin_id != "" else {}
	for i in pivots.size():
		var at: Node3D = pivots[i]
		if not at in m.sculpted.drivers:
			# This skin's mesh has no after-image here.
			continue
		var paint: StandardMaterial3D = paints[i] if paints is Array else paints
		var color := Color(paint.albedo_color, 1.0)
		if swap.has(row[2]) and swap[row[2]] != row[2]:
			color = Color(str(swap[row[2]]))
			color.v = maxf(color.v, 0.9)
		out._add(at, paint, color)
	if out._copies.is_empty():
		return null
	m.sculpted.sync()
	out.sync()
	return out


func _add(at: Node3D, paint: StandardMaterial3D, color: Color) -> void:
	var body := model.sculpted.body
	var copy := MeshInstance3D.new()
	copy.name = "AfterImage%d" % _copies.size()
	copy.add_to_group(GROUP)
	copy.mesh = body.mesh
	copy.skin = body.skin
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("color", color)
	copy.material_override = mat
	model.sculpted.skeleton.add_child(copy)
	copy.skeleton = NodePath("..")
	model.sculpted.stop_drawing(at)
	_pivots.append(at)
	_paints.append(paint)
	_copies.append(copy)


## Puts every copy where its pivot is. ChampionModel calls this once the pose
## and the mesh are set.
func sync() -> void:
	for i in _copies.size():
		var at := _pivots[i]
		var copy := _copies[i]
		var strength := _paints[i].albedo_color.a
		# They fade into the body as it falls, and never paint over it.
		if model.dying:
			strength *= 1.0 - ChampionModel.ease01(model.death_t / 0.4)
		strength *= lerpf(0.35, 1.0, clampf(Vector2(at.position.x, at.position.z).length() / 0.3, 0.0, 1.0))
		if _turn == "none":
			# A skin's script shrinks the pivot to put the after-image away.
			strength *= clampf(at.scale.x, 0.0, 1.0)
		copy.visible = at.visible and strength > 0.01 and model.sculpted.body.visible
		if not copy.visible:
			continue
		var t := at.transform
		if _turn == "yaw":
			t = Transform3D(Basis(Vector3.UP, at.rotation.y), t.origin)
		elif _turn == "none":
			# It has her lean and her step already. As she falls, it falls into her.
			t = Transform3D(Basis.IDENTITY, Vector3(t.origin.x, 0.0, t.origin.z))
			if model.dying:
				t.origin = Vector3(0, 0, -0.3 * (1.0 - model.death_t))
		copy.transform = t
		(copy.material_override as ShaderMaterial).set_shader_parameter("strength", strength)
