class_name RelicPicker
extends PanelContainer
## 5v5: after your team's first Relay gate win, offers the 3 relics of your
## loadout, each with its icon, to pick one (click it). If you don't pick in time the first is
## chosen for you. Hidden otherwise. Picking goes through
## Champion.order_pick_relic.

const SIZE := Vector2(720, 150)

var champ = null
var _row: HBoxContainer
var _title: Label
var _shown_for := []


func _ready() -> void:
	custom_minimum_size = SIZE
	add_theme_stylebox_override("panel", DarkRelay.panel_style(Color(DarkRelay.NEBULA, 0.9), 2, 10))
	var col := VBoxContainer.new()
	add_child(col)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	col.add_child(_title)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 8)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_row)
	visible = false


func _process(_delta: float) -> void:
	var on: bool = champ != null and is_instance_valid(champ) and champ.relic_choice_pending
	visible = on
	if not on:
		return
	_title.text = "Relay gate won! Pick your relic (%d s)" % ceili(maxf(0.0, champ.relic_choice_until - Game.match_time))
	if _shown_for != champ.relic_loadout:
		_shown_for = champ.relic_loadout.duplicate()
		for c in _row.get_children():
			c.queue_free()
		for i in champ.relic_loadout.size():
			var r: RelicData = champ.relic_loadout[i]
			var b := Button.new()
			b.custom_minimum_size = Vector2(230, 100)
			b.focus_mode = Control.FOCUS_NONE
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.text = "%s\n%s" % [r.display_name, r.text_at(1)]
			b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
			b.add_theme_color_override("font_color", r.color)
			# The relic's icon on the left, the same picture its slot shows after the pick.
			b.icon = AbilityIcons.relic(r)
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 48)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_stylebox_override("normal", DarkRelay.panel_style(Color(r.color, 0.7), 2, 8))
			b.add_theme_stylebox_override("hover", DarkRelay.panel_style(Color(r.color.lightened(0.3), 1.0), 3, 8))
			b.add_theme_stylebox_override("pressed", DarkRelay.panel_style(Color(r.color.lightened(0.3), 1.0), 3, 8))
			b.pressed.connect(func(): champ.order_pick_relic(i))
			_row.add_child(b)
