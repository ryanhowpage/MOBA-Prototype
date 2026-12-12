class_name DarkRelay
extends RefCounted
## The "Ryan's Relay" look, in its "neon nebula" style: dark matte shapes that
## sink into space until a glowing edge outlines them. Holds the palette and
## the material helpers every visual uses. Presentation only: nothing here
## touches the simulation.
##
## Team colors stay the gameplay ones (blue and red, see CLAUDE.md), so they
## never clash with the yellow stun and orange damage circles.

const VOID := Color("0B0F1A")      ## Space, off-lane, fog.
const HULL := Color("1C2538")      ## Lane plating, bodies, panels.
const HULL_EDGE := Color("2A3550") ## Seams and panel borders.
const NEBULA := Color("7A5CC2")    ## Neutral haze. Never marks a team.
const SIGNAL := Color("E8ECF4")    ## Text, hits, sparks.
const UI_LINE := Color("4FC3F7")   ## HUD line work.
const CRIT_ATTACK := Color("FFC94A") ## Attack crit numbers and sparks.
const CRIT_SPELL := Color("5FF2E6")  ## Spell crit numbers and sparks.
const MANA := Color("7FE3FF")      ## Mana bars over champions (paler than blue team).
const STATIC_CLOUD := Color("3FB8A8") ## Static clouds (the map's brush).
## Floating combat text (visuals/combat_text.gd).
const KINETIC_TEXT := Color("FF8F3F") ## Kinetic damage numbers.
const ENERGY_TEXT := Color("B583FF")  ## Energy damage numbers.
const TRUE_TEXT := Color("F4F6FA")    ## True damage numbers.
const HURT_TEXT := Color("FF5A52")    ## Damage your own Voyager takes.
const HEAL_TEXT := Color("6BF08A")    ## Heals.
const SHIELD_TEXT := Color("BFE6FF")  ## Shields.
const GOLD_TEXT := Color("FFD54F")    ## "+N gold" on a last hit.

## Background of every UI panel.
const UI_BG := Color(0.043, 0.059, 0.102, 0.9)

## Relay Prime's lighter map palette (MapLayout.light_palette): a pale steel
## deck and lane plating so units, towers and ability circles read clearly for
## spectators, with darker jungle blocks and walls for contrast.
const LIGHT_SPACE := Color("2B3550")      ## Background and the nebula below the deck.
const LIGHT_HAZE := Color("6A5A9E")       ## Nebula haze below the deck.
const LIGHT_DECK := Color("4C5872")       ## Deck plating (the shader brightens it).
const LIGHT_DECK_SEAM := Color("3A4560")
const LIGHT_LANE := Color("5C6884")       ## Lane plating.
const LIGHT_LANE_SEAM := Color("48536E")
const LIGHT_BLOCK := Color("2A3554")      ## Jungle blocks.
const LIGHT_BLOCK_SEAM := Color("1A2238")
const LIGHT_WALL := Color("3E4C70")       ## Rim and lane walls.
const LIGHT_WALL_SEAM := Color("262F48")
const LIGHT_RIVER := Color("5A4C92")      ## River depth.
const LIGHT_RIVER_FLOW := Color("9C88E0") ## River current.
const LIGHT_AMBIENT := Color(0.72, 0.75, 0.95)
const LIGHT_AMBIENT_ENERGY := 0.95


## Dark matte body. `tint` shades it a little so shapes still differ.
static func hull_mat(tint := HULL) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.65
	m.metallic = 0.35
	return m


## Self-lit material that blooms with the environment's glow.
static func glow_mat(c: Color, energy := 2.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## Adds a glowing outline in `c` around every mesh drawn with `body`
## (an inverted-hull pass). This is the "team edge" of the style.
static func add_rim(body: StandardMaterial3D, c: Color, width := 0.05, energy := 2.2) -> StandardMaterial3D:
	var rim := StandardMaterial3D.new()
	rim.cull_mode = BaseMaterial3D.CULL_FRONT
	rim.grow = true
	rim.grow_amount = width
	rim.albedo_color = Color(0, 0, 0)
	rim.roughness = 1.0
	rim.emission_enabled = true
	rim.emission = c
	rim.emission_energy_multiplier = energy
	body.next_pass = rim
	return rim


## A UI panel box: dark glass, thin line border and chamfered corners.
static func panel_style(border := Color(UI_LINE, 0.6), width := 1, chamfer := 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = UI_BG
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(chamfer)
	box.corner_detail = 1
	return box


## A plain UI label that ignores the mouse, with `font_size` and, if given,
## a font color. Screens build their text with this.
static func label(text: String, font_size: int, col = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	if col != null:
		l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Tooltip text size and the widest a tooltip grows before it wraps.
const TOOLTIP_FONT := 16
const TOOLTIP_MAX_W := 620.0


## A readable tooltip body: `text` at TOOLTIP_FONT, wrapped at TOOLTIP_MAX_W
## (narrower when every line is short), with `icon` beside it if given.
## The text is styled by TooltipFormat (bold title and numbers, current rank
## in gold, KIN/NRG/heal/shield/crowd control colored); the plain text stays
## in the "plain_text" meta. Return it from a Control's _make_custom_tooltip.
static func tooltip(text: String, icon: Texture2D = null) -> Control:
	# Recently added content (core/new_content.gd): the NEW badge on top.
	if NewContent.has_tag(text):
		return NewContent.wrap(tooltip(NewContent.strip(text), icon))
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", TOOLTIP_FONT)
	l.add_theme_font_size_override("bold_font_size", TOOLTIP_FONT)
	l.add_theme_font_size_override("italics_font_size", TOOLTIP_FONT)
	l.add_theme_constant_override("line_separation", 4)
	l.add_theme_color_override("default_color", TooltipFormat.COL_BODY)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_meta("plain_text", text)
	l.text = TooltipFormat.bbcode(text)
	var font := ThemeDB.fallback_font
	var widest := 0.0
	var lines := text.split("\n")
	for i in lines.size():
		# The title is drawn bigger (and may carry a key badge).
		var fs := TooltipFormat.TITLE_SIZE if i == 0 else TOOLTIP_FONT
		widest = maxf(widest, font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + (24.0 if i == 0 else 0.0))
	l.custom_minimum_size.x = minf(widest + 12.0, TOOLTIP_MAX_W)
	if icon == null:
		return l
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var pic := AbilityIcons.rect(icon, 56)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pic)
	row.add_child(l)
	return row


## Gives every tooltip in the game a solid dark panel and larger text (the
## engine default is small and see-through over the map). Display calls it
## once at startup.
static func style_tooltips() -> void:
	var th := ThemeDB.get_default_theme()
	if th == null:
		return
	var box := panel_style(Color(UI_LINE, 0.8), 1, 6)
	box.bg_color = Color(UI_BG, 0.97)
	box.set_content_margin_all(10)
	th.set_stylebox("panel", "TooltipPanel", box)
	th.set_font_size("font_size", "TooltipLabel", TOOLTIP_FONT)
	th.set_color("font_color", "TooltipLabel", Color(0.95, 0.96, 1.0))


## Solid fill of every button (never see-through, so text stays readable
## over the animated menu art and the map).
const BUTTON_FILL := Color("1A2236")
const BUTTON_HOVER := Color("243050")
const BUTTON_PRESSED := Color("121A2B")
const BUTTON_DISABLED := Color("151B29")


## The game-wide theme, set on the root window by Game: solid chamfered
## buttons, drop-downs and menu buttons in the hull colors with a line
## border that lights up on hover and focus. Controls with their own style
## overrides keep them.
static func ui_theme() -> Theme:
	var t := Theme.new()
	for type in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", type, _button_box(BUTTON_FILL, HULL_EDGE))
		t.set_stylebox("hover", type, _button_box(BUTTON_HOVER, Color(UI_LINE, 0.8)))
		t.set_stylebox("pressed", type, _button_box(BUTTON_PRESSED, UI_LINE))
		t.set_stylebox("hover_pressed", type, _button_box(BUTTON_PRESSED, UI_LINE))
		t.set_stylebox("disabled", type, _button_box(BUTTON_DISABLED, Color(HULL_EDGE, 0.6)))
		var focus := _button_box(Color(0, 0, 0, 0), UI_LINE)
		focus.draw_center = false
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, SIGNAL)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, UI_LINE)
		t.set_color("font_hover_pressed_color", type, UI_LINE)
		t.set_color("font_focus_color", type, Color.WHITE)
		t.set_color("font_disabled_color", type, Color(SIGNAL, 0.4))
	# Check boxes: the engine's unchecked box is nearly invisible on the dark
	# panels, so both states get an outlined box in the HUD line color.
	for type in ["CheckBox"]:
		t.set_icon("unchecked", type, _check_icon(false, false))
		t.set_icon("checked", type, _check_icon(true, false))
		t.set_icon("unchecked_disabled", type, _check_icon(false, true))
		t.set_icon("checked_disabled", type, _check_icon(true, true))
	return t


## An 18 px check box icon: an outlined square, filled with a tick when on.
static func _check_icon(on: bool, disabled: bool) -> Texture2D:
	var line := UI_LINE.to_html(false)
	var line_a := 0.45 if disabled else 1.0
	var fill_a := 0.3 if disabled else 0.9
	var tick := UI_BG.to_html(false)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18">'
	if on:
		svg += '<rect x="1.5" y="1.5" width="15" height="15" rx="3" fill="#%s" fill-opacity="%.2f" stroke="#%s" stroke-opacity="%.2f" stroke-width="1.5"/>' % [line, fill_a, line, line_a]
		svg += '<path d="M4.8 9.4 L7.8 12.2 L13.4 5.8" fill="none" stroke="#%s" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>' % tick
	else:
		svg += '<rect x="1.5" y="1.5" width="15" height="15" rx="3" fill="#0b0f1a" stroke="#%s" stroke-opacity="%.2f" stroke-width="1.5"/>' % [line, line_a]
	svg += '</svg>'
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	return ImageTexture.create_from_image(img)


## A 14 px line glyph for small icon buttons: "up", "down" (chevrons) or
## "close" (a cross), drawn in the button text color. Buttons dim it when disabled.
static func glyph_icon(kind: String) -> Texture2D:
	var paths := {
		"up": "M3 9.5 L7 5 L11 9.5",
		"down": "M3 4.5 L7 9 L11 4.5",
		"close": "M3.5 3.5 L10.5 10.5 M10.5 3.5 L3.5 10.5",
	}
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="14" height="14">'
	svg += '<path d="%s" fill="none" stroke="#%s" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>' % [paths.get(kind, paths["close"]), SIGNAL.to_html(false)]
	svg += '</svg>'
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	return ImageTexture.create_from_image(img)


static func _button_box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.corner_detail = 1
	box.set_content_margin_all(4)
	return box
