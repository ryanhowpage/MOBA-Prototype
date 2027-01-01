class_name DarkRelay
extends RefCounted
## The game's look, in its "neon nebula" style: dark matte shapes that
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
const STEEL := Color("5D6C92")     ## The metal of frames and buttons.
const LAMP := Color("8F72E0")      ## The ship's own light in metal frames. Never on anything clickable.
const STATIC_CLOUD := Color("3FB8A8") ## Static clouds (the map's brush).
## Floating combat text (visuals/combat_text.gd).
const KINETIC_TEXT := Color("FF8F3F") ## Kinetic damage numbers.
const ENERGY_TEXT := Color("B583FF")  ## Energy damage numbers.
const TRUE_TEXT := Color("F4F6FA")    ## True damage numbers.
const HURT_TEXT := Color("FF5A52")    ## Damage your own Voyager takes.
const HEAL_TEXT := Color("6BF08A")    ## Heals.
const SHIELD_TEXT := Color("BFE6FF")  ## Shields.
const GOLD_TEXT := Color("FFD54F")    ## "+N Gold" on a last hit.

## Background of every UI panel.
const UI_BG := Color(0.043, 0.059, 0.102, 0.9)

## --- UI design system (Dec 2026 overhaul) -------------------------------
## One set of tokens for the HUD, shop, Voyager select and menus. Use these
## instead of new literal colors, sizes or radii. Cyan (UI_LINE) only ever
## means "clickable or focused"; team colors only ever mean a team (shown as
## an edge, never a fill); NEBULA is decoration only.
const TEXT_2 := Color("A7B1C6")    ## Secondary labels.
const TEXT_3 := Color("6C7790")    ## Hints, units, disabled text.
const INSET := Color("121A2B")     ## Wells: slots, rows, text fields.
const GOOD := Color("6BF08A")      ## Owned, ready, heals, "At Your Fountain".
const BAD := Color("FF5A52")       ## Errors, can't afford.
const WARN := Color("FFC94A")      ## DEV badge, warnings.
const GOLD := Color("FFD54F")      ## Currency and learnable points.

## Type scale at 1080p (Display's UI scale multiplies it). Seven steps.
const FS_MICRO := 11    ## Caps labels, keycaps.
const FS_SMALL := 13    ## Stat labels, hints.
const FS_BODY := 15     ## Default text, rows, buttons.
const FS_SUB := 18      ## Section headers, menu buttons.
const FS_TITLE := 22    ## Panel titles.
const FS_DISPLAY := 30  ## Timer, screen titles, gold.
const FS_HERO := 44     ## Victory / defeat, the logo line.

## Spacing on a 4 px grid.
const SP_1 := 4
const SP_2 := 8
const SP_3 := 12
const SP_4 := 16
const SP_5 := 24
const SP_6 := 32

## Chamfer sizes (corner_detail 1, so corners are cut, not rounded).
const R_CHIP := 3
const R_CTL := 6
const R_PANEL := 10

## Control heights.
const ICON_BUTTON := &"IconButton"
const H_SM := 28
const H_MD := 36
const H_LG := 48
const FRAME := 8.0               ## How thick window_style's steel frame is.
const BIG_MARGIN := 30.0         ## Room inside big_window_style.
const KNOB := Vector2i(16, 22)   ## A slider's knob.
const CHECK := Vector2i(20, 20)  ## A check box.

static var _fonts := {}


## Inter (OFL, art/fonts) at `weight` (100-900), with tabular numbers so
## changing values don't jitter. The UI font for everything you read.
static func ui_font(weight := 500) -> Font:
	var key := "ui%d" % weight
	if not _fonts.has(key):
		var base: Font = load("res://art/fonts/Inter-Variable.ttf")
		if base == null:
			# Missing font file: fall back to Godot's built-in font.
			return ThemeDB.fallback_font if ThemeDB.fallback_font != null else SystemFont.new()
		var f := FontVariation.new()
		f.base_font = base
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
		_fonts[key] = f
	return _fonts[key]


## Relay Gate, our own font (drawn by tools/game_font/relayfont.py): titles,
## buttons and numbers you glance at (timer, gold, cooldowns, level, damage).
## SemiBold by default, Bold with `bold`. Digits are all one width. Inter fills
## in the characters it doesn't have, such as accented letters in names.
static func display_font(bold := false) -> Font:
	var key := "display_bold" if bold else "display"
	if not _fonts.has(key):
		var base: Font = load("res://art/fonts/RelayGate-Bold.ttf" if bold else "res://art/fonts/RelayGate-SemiBold.ttf")
		if base == null:
			return ui_font(700)
		var f := FontVariation.new()
		f.base_font = base
		f.fallbacks = [ui_font(700 if bold else 600)]
		_fonts[key] = f
	return _fonts[key]


## A display-font label (panel and screen titles, big numbers).
static func title_label(text: String, font_size := FS_TITLE, col = null) -> Label:
	var l := label(text, font_size, col)
	l.add_theme_font_override("font", display_font())
	return l


## A small caps label ("COMPLETED", "STATS"): Inter bold 11, TEXT_3.
static func caps_label(text: String, col = null) -> Label:
	var l := label(text.to_upper(), FS_MICRO, TEXT_3 if col == null else col)
	l.add_theme_font_override("font", ui_font(700))
	return l


## A window (anything opened on purpose): a thin steel frame around dark glass
## with the ship's violet light inside it, over a soft shadow. Set bg_color and
## border_color for another glass or light, and the content margin: text wants
## 14 px or more, and what touches the frame wants FRAME.
static func window_style() -> ShipBox:
	return _shadow(ShipBox.make(&"panel", SP_1))


## The heavy frame with bolted corners, for the big screens (Settings, patch
## notes). Its corners reach in further: content stays BIG_MARGIN from the edge.
static func big_window_style() -> ShipBox:
	return _shadow(ShipBox.make(&"window", BIG_MARGIN))


static func _shadow(box: ShipBox) -> ShipBox:
	box.bg_color = Color("0E1526", 0.95)
	box.glow(Color(0, 0, 0, 0.5), 22)
	box.shadow_offset = Vector2(0, 8)
	return box


## A card or side panel: the thin steel frame, lit in `light`.
static func card_style(light := LAMP, margin := SP_4) -> ShipBox:
	var box := ShipBox.make(&"panel", margin)
	box.border_color = light
	return box


## A well (rows, slots, fields): one step darker than a panel, no border.
static func inset_style(chamfer := R_CTL) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = INSET
	box.set_corner_radius_all(chamfer)
	box.corner_detail = 1
	box.set_content_margin_all(SP_2)
	return box


## Makes `b` the screen's one primary action: a lit cyan core, dark text.
static func make_primary(b: Button) -> void:
	for state: String in PRIMARY_PARTS:
		var box := _button_box(PRIMARY_PARTS[state])
		if state == "hover":
			box.glow(Color(UI_LINE, 0.5), 18)
		b.add_theme_stylebox_override(state, box)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color("06121E"))


const LIGHT_DECK := Color("4C5872")       ## Floor under the model previews (tools, tests).
const LIGHT_AMBIENT := Color(0.72, 0.75, 0.95) ## Ambient light on the menus' 3D models.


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


## The metal parts of every button, by state (core/ship_box.gd).
const BUTTON_PARTS := {
	"normal": &"button", "hover": &"button_hover", "pressed": &"button_on",
	"hover_pressed": &"button_on", "disabled": &"button_off",
}
const PRIMARY_PARTS := {
	"normal": &"primary", "hover": &"primary_hover", "pressed": &"primary_down", "hover_pressed": &"primary_down",
}
## Flat fills for a screen's own rows and chips, in the buttons' colors.
const BUTTON_FILL := Color("1A2236")
const BUTTON_HOVER := Color("243050")
const BUTTON_PRESSED := Color("121A2B")
const BUTTON_DISABLED := Color("151B29")


## The game-wide theme, set on the root window by Game: solid metal
## buttons, drop-downs and menu buttons whose edge lights up cyan on hover. Controls with their own style
## overrides keep them.
static func ui_theme() -> Theme:
	var t := Theme.new()
	# Inter everywhere by default; screens that set their own size keep it.
	t.default_font = ui_font()
	# Buttons and dropdowns are in the display face; a dropdown's list isn't.
	for type in ["Button", "OptionButton"]:
		t.set_font("font", type, display_font())
	t.default_font_size = FS_BODY
	t.set_font("bold_font", "RichTextLabel", ui_font(700))
	t.set_font("normal_font", "RichTextLabel", ui_font(450))
	t.set_color("font_color", "Label", SIGNAL)
	# Text fields: a dark well that lights its edge when focused.
	for type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, ShipBox.make(&"field", SP_3, SP_2))
		t.set_stylebox("focus", type, ShipBox.make(&"field_on", SP_3, SP_2))
		var ro := ShipBox.make(&"field", SP_3, SP_2)
		ro.modulate = Color(1, 1, 1, 0.6)
		t.set_stylebox("read_only", type, ro)
		t.set_color("font_color", type, SIGNAL)
		t.set_color("font_placeholder_color", type, TEXT_3)
		t.set_color("caret_color", type, UI_LINE)
		t.set_color("selection_color", type, Color(UI_LINE, 0.3))
	# Drop-down lists and right-click menus.
	var popup := panel_style(Color(UI_LINE, 0.35), 1, R_CTL)
	popup.bg_color = Color("0E1322")
	popup.set_content_margin_all(SP_1)
	t.set_stylebox("panel", "PopupMenu", popup)
	var popup_hover := StyleBoxFlat.new()
	popup_hover.bg_color = BUTTON_HOVER
	popup_hover.set_corner_radius_all(R_CHIP)
	popup_hover.corner_detail = 1
	t.set_stylebox("hover", "PopupMenu", popup_hover)
	t.set_color("font_color", "PopupMenu", SIGNAL)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("font_disabled_color", "PopupMenu", TEXT_3)
	# Scroll bars: a thin track with a hull grabber that turns cyan on hover.
	for type in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color(INSET, 0.7)
		track.set_corner_radius_all(3)
		track.set_content_margin_all(3)
		t.set_stylebox("scroll", type, track)
		var grab := StyleBoxFlat.new()
		grab.bg_color = HULL_EDGE.lightened(0.15)
		grab.set_corner_radius_all(3)
		t.set_stylebox("grabber", type, grab)
		var grab_hi := grab.duplicate()
		grab_hi.bg_color = Color(UI_LINE, 0.7)
		t.set_stylebox("grabber_highlight", type, grab_hi)
		t.set_stylebox("grabber_pressed", type, grab_hi)
	# Sliders (volume, sensitivity): a rail that fills with cyan light up to
	# a metal knob.
	t.set_stylebox("slider", "HSlider", ShipBox.make(&"bar", 0.0, 7.0))
	for part: String in ["grabber_area", "grabber_area_highlight"]:
		var fill := ShipBox.make(&"fill", 0.0, 7.0)
		fill.draw_inset = 4.0
		fill.modulate = UI_LINE if part == "grabber_area" else UI_LINE.lightened(0.3)
		t.set_stylebox(part, "HSlider", fill)
	t.set_icon("grabber", "HSlider", ShipBox.picture(&"knob", KNOB))
	t.set_icon("grabber_highlight", "HSlider", ShipBox.picture(&"knob_hover", KNOB))
	t.set_icon("grabber_disabled", "HSlider", ShipBox.picture(&"knob", KNOB))
	# Tabs: an underline strip, cyan under the open tab.
	var tab_off := StyleBoxFlat.new()
	tab_off.bg_color = Color(0, 0, 0, 0)
	tab_off.content_margin_left = SP_3
	tab_off.content_margin_right = SP_3
	tab_off.content_margin_top = SP_2
	tab_off.content_margin_bottom = SP_2
	var tab_on := tab_off.duplicate()
	tab_on.border_color = UI_LINE
	tab_on.border_width_bottom = 2
	var tab_hover := tab_off.duplicate()
	tab_hover.bg_color = Color(BUTTON_HOVER, 0.5)
	# Keyboard focus: a quiet outline (the engine default is a white box).
	var tab_focus := StyleBoxFlat.new()
	tab_focus.draw_center = false
	tab_focus.border_color = Color(UI_LINE, 0.45)
	tab_focus.set_border_width_all(1)
	tab_focus.set_corner_radius_all(R_CHIP)
	tab_focus.corner_detail = 1
	for type in ["TabContainer", "TabBar"]:
		t.set_stylebox("tab_unselected", type, tab_off)
		t.set_stylebox("tab_hovered", type, tab_hover)
		t.set_stylebox("tab_selected", type, tab_on)
		t.set_stylebox("tab_focus", type, tab_focus)
		t.set_color("font_unselected_color", type, TEXT_2)
		t.set_color("font_hovered_color", type, Color.WHITE)
		t.set_color("font_selected_color", type, UI_LINE)
	var rule := StyleBoxLine.new()
	rule.color = HULL_EDGE
	t.set_stylebox("separator", "HSeparator", rule)
	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color(0, 0, 0, 0)
	tab_panel.border_color = HULL_EDGE
	tab_panel.border_width_top = 1
	tab_panel.set_content_margin_all(SP_3)
	t.set_stylebox("panel", "TabContainer", tab_panel)
	for type in ["Button", "OptionButton", "MenuButton"]:
		for state: String in BUTTON_PARTS:
			t.set_stylebox(state, type, button_box(state))
		# Keyboard focus: the lit edge alone, over whatever the button shows.
		t.set_stylebox("focus", type, _focus_box())
		t.set_color("font_color", type, SIGNAL)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, UI_LINE)
		t.set_color("font_hover_pressed_color", type, UI_LINE)
		t.set_color("font_focus_color", type, Color.WHITE)
		t.set_color("font_disabled_color", type, Color(SIGNAL, 0.4))
	# Buttons that hold only a picture or one character: the same box with
	# no side room, so the picture fills it (`b.theme_type_variation = DarkRelay.ICON_BUTTON`).
	t.add_type(ICON_BUTTON)
	t.set_type_variation(ICON_BUTTON, "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var tight: StyleBox = t.get_stylebox(state, "Button").duplicate()
		tight.set_content_margin_all(SP_1)
		t.set_stylebox(state, ICON_BUTTON, tight)
	t.set_constant("arrow_margin", "OptionButton", SP_3)
	t.set_icon("unchecked", "CheckBox", ShipBox.picture(&"check", CHECK))
	t.set_icon("checked", "CheckBox", ShipBox.picture(&"check_on", CHECK))
	t.set_icon("unchecked_disabled", "CheckBox", ShipBox.picture(&"check_off", CHECK))
	t.set_icon("checked_disabled", "CheckBox", ShipBox.picture(&"check_on_off", CHECK))
	# The box alone is the control; the row behind it only warms up on hover.
	for type in ["CheckBox", "CheckButton"]:
		for state in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
			var row := StyleBoxFlat.new()
			row.bg_color = Color(BUTTON_HOVER, 0.55 if state.begins_with("hover") else 0.0)
			row.set_corner_radius_all(R_CHIP)
			row.corner_detail = 1
			row.set_content_margin_all(SP_1)
			row.content_margin_left = SP_2
			row.content_margin_right = SP_2
			t.set_stylebox(state, type, row)
		t.set_color("font_pressed_color", type, SIGNAL)
		t.set_color("font_hover_pressed_color", type, Color.WHITE)
	return t


## A 14 px line glyph for small icon buttons: "up", "down" (chevrons),
## "close" (a cross), "lock" (a padlock) or "chat" (a speech bubble), drawn in the button text color. Buttons dim it when disabled.
static func glyph_icon(kind: String) -> Texture2D:
	var paths := {
		"up": "M3 9.5 L7 5 L11 9.5",
		"down": "M3 4.5 L7 9 L11 4.5",
		"close": "M3.5 3.5 L10.5 10.5 M10.5 3.5 L3.5 10.5",
		"chat": "M1.5 2.5 H12.5 V9.5 H6.5 L4 12 V9.5 H1.5 Z",
		"lock": "M3 6.5 H11 V12 H3 Z M4.8 6.5 V4.4 A2.2 2.2 0 0 1 9.2 4.4 V6.5",
	}
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="14" height="14">'
	svg += '<path d="%s" fill="none" stroke="#%s" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>' % [paths.get(kind, paths["close"]), SIGNAL.to_html(false)]
	svg += '</svg>'
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	return ImageTexture.create_from_image(img)


## Every button's box in `state` (a key of BUTTON_PARTS), for a button that
## wants other margins.
static func button_box(state: String) -> ShipBox:
	var box := _button_box(BUTTON_PARTS[state])
	if state == "hover":
		box.glow(Color(UI_LINE, 0.38), 16)
	return box


static func _button_box(part: StringName) -> ShipBox:
	# Room at the sides, so a label never touches the button's edge.
	return ShipBox.make(part, SP_3, SP_1)


static func _focus_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = UI_LINE
	box.set_border_width_all(1)
	box.set_corner_radius_all(R_CTL)
	box.corner_detail = 1
	box.set_content_margin_all(SP_1)
	box.content_margin_left = SP_3
	box.content_margin_right = SP_3
	return box
