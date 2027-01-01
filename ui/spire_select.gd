extends VBoxContainer

signal chosen(path: String)

var _heading := Label.new()
var _detail := preload("res://ui/voyager_select_detail.gd").new()
var _choices := HFlowContainer.new()
var _options := []
var _mine := ""
var _locked := false

## Pool cards: a big square portrait over a class-colored strip, then the
## name and class (the mockup's Spire board).
const CARD_W := 210


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Spacers center the pool in the column and push the detail strip down.
	add_child(_spacer())
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	_heading.add_theme_color_override("font_color", VoyagerSelectLayout.DIM)
	add_child(_heading)
	_choices.alignment = FlowContainer.ALIGNMENT_CENTER
	_choices.add_theme_constant_override("h_separation", 22)
	_choices.add_theme_constant_override("v_separation", 12)
	var offers_scroll := ScrollContainer.new()
	offers_scroll.custom_minimum_size.y = CARD_W + 64
	offers_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	offers_scroll.follow_focus = true
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offers_scroll.add_child(_choices)
	add_child(offers_scroll)
	add_child(_spacer())
	add_child(_detail)
	_detail.hide()


func display(state: Dictionary, team: int, seat: int) -> void:
	var mine := ""
	if team >= 0 and team < state.teams.size() and seat >= 0 and seat < state.teams[team].size():
		mine = state.teams[team][seat].pick
	var selected := DedicatedServer.load_champion(mine)
	var locked: bool = state.confirmed or state.phase != Draft.PHASE_PICK
	_heading.text = "Your team's pool for The Spire. Confirm your Voyager." if state.shared else "Your personal pool for The Spire. The other Voyagers are hidden this match."
	if state.phase in [Draft.PHASE_FINAL, Draft.PHASE_DONE]:
		_heading.text = "Draft Complete"
	elif team < 0:
		_heading.text = "Team Pool" if state.shared else "Personal Pools"
	elif selected != null:
		_heading.text += "\nSelected: " + selected.display_name
	if _options == state.options and _mine == mine and _locked == locked:
		return
	_options = state.options.duplicate()
	_mine = mine
	_locked = locked
	_detail.visible = selected != null
	if selected != null:
		_detail.display(selected)
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for path in _options:
		if not path is String:
			continue
		var voyager := DedicatedServer.load_champion(path)
		if voyager == null:
			continue
		if not _detail.visible:
			_detail.show()
			_detail.display(voyager)
		var button := _pool_card(voyager, path == mine)
		button.tooltip_text = "%s, %s" % [voyager.champion_class, voyager.attack_style()]
		button.toggle_mode = true
		button.button_pressed = path == mine
		button.disabled = locked
		button.focus_entered.connect(_detail.display.bind(voyager))
		button.mouse_entered.connect(_detail.display.bind(voyager))
		button.pressed.connect(func():
			button.set_pressed_no_signal(path == _mine)
			chosen.emit(path))
		_choices.add_child(button)


## One pool card: a Button (so keys, toggling and disabling still work)
## with the portrait, class strip, name and class drawn as children.
func _pool_card(voyager: ChampionData, picked: bool) -> Button:
	var button := Button.new()
	button.name = voyager.display_name
	button.custom_minimum_size = Vector2(CARD_W, CARD_W + 56)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var ring := VoyagerSelectLayout.GOLD if picked else VoyagerSelectLayout.BORDER
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = VoyagerSelectLayout.CARD if state != "focus" else Color(0, 0, 0, 0)
		sb.draw_center = state != "focus"
		sb.border_color = VoyagerSelectLayout.GOLD if state in ["hover", "pressed", "hover_pressed"] else ring
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(DarkRelay.R_CTL)
		sb.corner_detail = 1
		button.add_theme_stylebox_override(state, sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	button.add_child(col)
	var portrait := TextureRect.new()
	# These cards are far bigger than a headshot, so they show the splash art
	# (its middle square).
	portrait.texture = AbilityIcons.splash(voyager)
	portrait.material = AbilityIcons.sharp_material()
	portrait.custom_minimum_size = Vector2(CARD_W - 4, CARD_W - 4)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SplashMotion.on(portrait, voyager)
	col.add_child(portrait)
	var strip := ColorRect.new()
	strip.color = VoyagerSelectLayout.class_color(voyager)
	strip.custom_minimum_size = Vector2(0, 4)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(strip)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_top", 6)
	col.add_child(pad)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(text)
	var name_label := DarkRelay.label(voyager.display_name, DarkRelay.FS_SUB, VoyagerSelectLayout.TEXT)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(name_label)
	var tag := DarkRelay.label("%s · %s" % [voyager.champion_class, voyager.attack_style()], 12, VoyagerSelectLayout.DIM)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(tag)
	return button


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
