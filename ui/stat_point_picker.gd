class_name StatPointPicker
extends PanelContainer
## Shown while you have a skill point with nothing else to spend it on (every
## rank you can learn is learned and no talent is open): one button per stat
## in data/stat_points.tres, with how many points it already has. Clicking one
## (or its key, Ctrl+1-4 by default) buys it through Champion.order_stat_point. Hidden otherwise.

const SIZE := Vector2(264, 176)

var champ = null
var _title: Label
var _buttons: Array = []
var _shown_key := ""


func _ready() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := StyleBoxFlat.new()
	box.bg_color = Color(DarkRelay.VOID, 0.9)
	box.border_color = Color(1.0, 0.78, 0.2, 0.85)
	box.set_border_width_all(2)
	box.set_corner_radius_all(DarkRelay.R_PANEL)
	box.corner_detail = 1
	box.set_content_margin_all(8)
	add_theme_stylebox_override("panel", box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	v.add_child(_title)
	var options: Array = StatPointRules.get_rules().options
	for i in mini(options.size(), 4):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		b.clip_text = true
		b.pressed.connect(_on_pressed.bind(i))
		v.add_child(b)
		_buttons.append(b)
	visible = false


func _process(_delta: float) -> void:
	var on: bool = champ != null and is_instance_valid(champ) and champ.alive \
		and not Game.game_over and champ.has_leftover_point()
	visible = on
	if not on:
		return
	# Rebuild the text only when the points or picks change.
	var key := "%d %s" % [champ.skill_points, str(champ.stat_point_picks)]
	if key == _shown_key:
		return
	_shown_key = key
	_title.text = "Stat point%s (%d): pick one" % ["" if champ.skill_points == 1 else "s", champ.skill_points]
	var options: Array = StatPointRules.get_rules().options
	for i in _buttons.size():
		var b: Button = _buttons[i]
		var opt: StatPointOption = options[i]
		var have: int = champ.stat_point_picks.get(opt.id, 0)
		b.text = TalentPicker._with_key("talent_%d" % (i + 1), opt.display_name + (("   (%d)" % have) if have > 0 else ""))
		b.tooltip_text = opt.display_name
		b.disabled = not champ.can_buy_stat_point(i)


func _on_pressed(i: int) -> void:
	if champ != null and is_instance_valid(champ):
		champ.order_stat_point(i)
	_shown_key = ""
