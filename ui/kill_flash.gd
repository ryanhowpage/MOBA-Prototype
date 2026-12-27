class_name KillFlash
extends ColorRect
## The screen effect of a Flagship skin (SkinKit.kill): for a second after the
## player takes down an enemy Voyager, its shader draws round the edge of the
## player's own screen. Nobody else sees it. Settings can turn it off, and it
## never plays in a tournament match.

const DIR := "res://visuals/skins/kills/"
const LENGTH := 1.0

var _left := 0.0


static func path(kill: String) -> String:
	return DIR + kill + ".gdshader"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1
	hide()
	set_process(false)
	Game.unit_died.connect(_on_unit_died)


func _on_unit_died(u, killer) -> void:
	if is_instance_valid(u) and u.is_champion and killer != null and is_instance_valid(killer) and killer == Game.player and u.team != killer.team:
		var kit := SkinKit.of(VoyagerSkins.worn(killer))
		if kit != null and kit.kill != "" and Display.kill_effects and not Game.team_labels.any(func(t: String) -> bool: return t != ""):
			play(kit.kill)


func play(kill: String) -> void:
	if not ResourceLoader.exists(path(kill)):
		return
	var mat := ShaderMaterial.new()
	mat.shader = load(path(kill))
	material = mat
	_left = LENGTH
	_show()
	show()
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		hide()
		set_process(false)
	else:
		_show()


func _show() -> void:
	material.set_shader_parameter("t", 1.0 - _left / LENGTH)
	material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
