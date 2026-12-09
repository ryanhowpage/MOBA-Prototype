extends RefCounted


static func build(d: ChampionData, minimum: Vector2, portrait_side: int, show_stats: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = minimum
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	# Head-and-shoulders portrait rendered from the Voyager's in-game model
	# (tools/champion_portraits), over a backdrop in its own color.
	var portrait := TextureRect.new()
	portrait.texture = AbilityIcons.portrait(d)
	portrait.custom_minimum_size = Vector2(portrait_side, portrait_side)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)

	var name_label := DarkRelay.label(d.display_name, 19)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(name_label)
	var cls := DarkRelay.label("%s · %s" % [d.class_and_style(), d.faction], 13)
	cls.add_theme_color_override("font_color", Color(0.70, 0.75, 0.83))
	cls.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(cls)

	# Abilities are on the hover card (scroll to step through), which keeps
	# the cards short enough for the bot and relic rows to fit below.

	if not show_stats:
		return card
	var ranged := "melee" if d.attack_range < 3.0 else "range %.1f" % d.attack_range
	var stats := DarkRelay.label("%d HP  %d KIN  %s" % [int(d.max_hp), int(d.attack_damage), ranged], 12)
	stats.add_theme_color_override("font_color", Color(0.70, 0.75, 0.83))
	box.add_child(stats)
	return card
