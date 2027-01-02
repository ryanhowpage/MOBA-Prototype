class_name HoldoutMarker
extends Node3D
## Where a teammate fell in Holdout: someone of their team who stands on it for
## HoldoutRules.revive_seconds brings them back on the spot
## (core/holdout_director.gd ticks it). Gone once they are back.

var fallen = null
## Seconds someone has stood here, up to revive_seconds.
var held := 0.0
## The teammate standing here.
var helper = null
var rules := HoldoutRules.get_rules()
var _meter: MeshInstance3D = null
var _label: Label3D = null


func _ready() -> void:
	if not Game.presentation:
		return
	var col := Game.team_color(fallen.team)
	_meter = NpcCue.meter(self, rules.revive_radius, Color(col, 0.9), 0.07)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.pixel_size = 0.01
	_label.outline_size = 8
	_label.position.y = 1.9
	_label.modulate = Color(col.lerp(Color.WHITE, 0.5), 0.95)
	add_child(_label)


## One step. False once the marker is no longer needed.
func tick(delta: float) -> bool:
	if not is_instance_valid(fallen) or fallen.alive:
		return false
	helper = null
	for c in Game.voyagers:
		if is_instance_valid(c) and c.alive and c.team == fallen.team and Game.flat_dist(c.global_position, global_position) <= rules.revive_radius:
			helper = c
			break
	held = clampf(held + (delta if helper != null else -delta), 0.0, rules.revive_seconds)
	if held >= rules.revive_seconds:
		fallen.revive_at(global_position, rules.revive_hp, rules.revive_hp, 1.0)
		return false
	if _meter != null:
		NpcCue.set_meter(_meter, held / rules.revive_seconds, Color(Game.team_color(fallen.team), 0.9))
		_label.text = "%s\n%s" % [fallen.unit_name, "Stand Here To Revive" if helper == null else "Reviving %.1f" % (rules.revive_seconds - held)]
	return true
