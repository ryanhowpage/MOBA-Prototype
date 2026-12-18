class_name TalentPicker
extends PanelContainer
## Shown while a talent tier is open and you have a skill point: two buttons,
## one per option, each with what it does to your abilities underneath.
## Clicking one (or its talent key, Ctrl+1 / Ctrl+2 by default) takes it through
## Champion.order_pick_talent. Hidden otherwise.

const SIZE := Vector2(264, 224)

var champ = null
var _title: Label
var _buttons: Array = []
var _texts: Array = []
var _tier_shown := -1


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
	for i in 2:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		b.clip_text = true
		b.pressed.connect(_on_pressed.bind(i))
		v.add_child(b)
		_buttons.append(b)
		var t := Label.new()
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(SIZE.x - 16, 0)
		t.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		t.add_theme_color_override("font_color", Color(0.78, 0.82, 0.9))
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
		_texts.append(t)
	visible = false


func _process(_delta: float) -> void:
	var tier: TalentTier = null
	if champ != null and is_instance_valid(champ) and champ.alive and not Game.game_over:
		tier = champ.pending_talent_tier()
	visible = tier != null
	if tier == null or tier.level == _tier_shown:
		return
	_tier_shown = tier.level
	_title.text = "Talent (level %d): pick one" % tier.level
	for i in _buttons.size():
		var b: Button = _buttons[i]
		var t: Label = _texts[i]
		b.visible = i < tier.options.size()
		t.visible = b.visible
		if b.visible:
			var opt: TalentOption = tier.options[i]
			b.text = _with_key("talent_%d" % (i + 1), opt.display_name)
			b.tooltip_text = opt.text()
			t.text = opt.description


func _on_pressed(i: int) -> void:
	if champ != null and is_instance_valid(champ):
		champ.order_pick_talent(i)
	_tier_shown = -1


## A picker button's text: the live key for `action`, then `text`
## ("Ctrl+1   Hull Breaker"). Just `text` when the action is unbound.
## StatPointPicker uses it too.
static func _with_key(action: String, text: String) -> String:
	var key := Keybinds.label(action)
	return text if key == "" else "%s   %s" % [key, text]
