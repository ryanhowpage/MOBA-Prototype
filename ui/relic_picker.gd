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
var _about: Label
var _shown_for := []
var _marks_shown := false


func _ready() -> void:
	custom_minimum_size = SIZE
	add_theme_stylebox_override("panel", DarkRelay.panel_style(Color(DarkRelay.NEBULA, 0.9), 2, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	add_child(col)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	col.add_child(_title)
	_about = DarkRelay.label("A free bonus you keep all match. If time runs out, you get the recommended one.", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_about)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 8)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_row)
	visible = false


func _process(_delta: float) -> void:
	var on: bool = champ != null and is_instance_valid(champ) and champ.relic_choice_pending and not FirstMatches.hides("relics")
	visible = on
	if not on:
		return
	_title.text = "Your Team Won The Relay Gate! Pick Your Relic (%d s)" % ceili(maxf(0.0, champ.relic_choice_until - Game.match_time))
	if _shown_for != champ.relic_loadout or _marks_shown != Display.recommended_picks:
		_shown_for = champ.relic_loadout.duplicate()
		_marks_shown = Display.recommended_picks
		_about.visible = _marks_shown
		for c in _row.get_children():
			c.queue_free()
		for i in champ.relic_loadout.size():
			var r: RelicData = champ.relic_loadout[i]
			_row.add_child(_card(r, i))


## One relic's card: icon and name on top, what it does under them. The card
## sizes to its text; a clear button over it takes the click.
func _card(r: RelicData, i: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(230, 100)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Time running out picks the first relic (Champion._tick_relic_state).
	var best := i == 0 and Display.recommended_picks
	card.add_theme_stylebox_override("panel", DarkRelay.panel_style(DarkRelay.GOOD if best else Color(r.color, 0.7), 3 if best else 2, 8))
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_2)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	pad.add_child(col)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	# The same picture its slot shows after the pick.
	var icon := TextureRect.new()
	icon.texture = AbilityIcons.relic(r)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(44, 44)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(icon)
	var title := DarkRelay.title_label(r.display_name, DarkRelay.FS_SUB, r.color.lightened(0.15))
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var body := DarkRelay.label(r.text_at(1), DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	if best:
		var tag := Recommended.tag()
		tag.size_flags_horizontal = Control.SIZE_SHRINK_END
		tag.size_flags_vertical = Control.SIZE_SHRINK_END
		var corner := MarginContainer.new()
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in ["right", "bottom"]:
			corner.add_theme_constant_override("margin_" + side, DarkRelay.SP_2)
		corner.add_child(tag)
		card.add_child(corner)
		# Room for the tag under the text's last line.
		pad.add_theme_constant_override("margin_bottom", DarkRelay.SP_2 + 16)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var lit := DarkRelay.panel_style(Color(r.color.lightened(0.3), 1.0), 3, 8)
	lit.bg_color = Color(r.color, 0.1)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.pressed.connect(func(): champ.order_pick_relic(i))
	card.add_child(b)
	return card
