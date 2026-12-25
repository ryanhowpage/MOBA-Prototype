class_name VoyagerSelectLayout
extends HBoxContainer
## The shared Voyager select body: your team's panel on the left, the card
## grid and selected-Voyager strip in the middle, the other teams' panels
## stacked on the right. Also holds the screen's palette and panel styles, so
## offline, online, The Spire and The Delta look the same.

## Mirrors the DarkRelay design tokens (VOID, INSET, HULL, HULL_EDGE, SIGNAL).
const BG := DarkRelay.VOID
const SEAT := DarkRelay.INSET
const CARD := DarkRelay.HULL
const BORDER := DarkRelay.HULL_EDGE
const BAR := DarkRelay.INSET
const TEXT := DarkRelay.SIGNAL
const SOFT := Color("C9D1E0")
const DIM := Color("8A93A8")
const TITLE := DarkRelay.UI_LINE
const GOLD := DarkRelay.WARN
const TEAM_COLORS := [Color("5B8DEF"), Color("FF6B5E"), Color("73E680")]
const CLASS_COLORS := {
	"Engage": Color("E0864F"), "Warden": Color("6FA8DC"), "Enchanter": Color("8BD17C"),
	"Mage": DarkRelay.ENERGY_TEXT, "Marksman": DarkRelay.MANA, "Fighter": DarkRelay.WARN,
	"Tank": Color("B89A72"), "Assassin": Color("E25C6A"),
}
const SIDE_WIDTH := 250.0

var allies := VBoxContainer.new()
var selection := VBoxContainer.new()
var opponents := VBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 20)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for column in [allies, selection, opponents]:
		add_child(column)
		column.add_theme_constant_override("separation", 12)
	allies.custom_minimum_size.x = SIDE_WIDTH
	opponents.custom_minimum_size.x = SIDE_WIDTH
	selection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection.add_theme_constant_override("separation", 10)


func place_team(panel: Control, local_team: bool) -> void:
	var column := allies if local_team else opponents
	if panel.get_parent() == null:
		column.add_child(panel)
	elif panel.get_parent() != column:
		panel.reparent(column, false)


static func class_color(d: ChampionData) -> Color:
	return CLASS_COLORS.get(d.champion_class, d.color_tint) if d != null else BORDER


static func team_color(team: int) -> Color:
	if team < 0 or team >= TEAM_COLORS.size():
		return TITLE
	return TEAM_COLORS[team] if TeamColors.current == TeamColors.CLASSIC else Game.team_color(team)


## A team's panel: 1 px border in the team color, 8 px corners, a faint team tint.
static func team_style(team: int) -> StyleBoxFlat:
	var col := team_color(team)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.06)
	sb.border_color = col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(DarkRelay.R_CTL)
	sb.corner_detail = 1
	sb.set_content_margin_all(12)
	return sb


## One seat's box; your own seat is outlined in the title blue.
static func seat_style(mine: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(TITLE, 0.12) if mine else SEAT
	sb.border_color = TITLE if mine else CARD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(DarkRelay.R_CTL)
	sb.corner_detail = 1
	sb.set_content_margin_all(8)
	return sb


## A team panel with its title; add seats to the returned "seats" box.
static func team_panel(team: int, heading: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	panel.add_theme_stylebox_override("panel", team_style(team))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := DarkRelay.label(heading, DarkRelay.FS_SUB, team_color(team))
	box.add_child(head)
	var seats := VBoxContainer.new()
	seats.add_theme_constant_override("separation", 8)
	box.add_child(seats)
	return {"panel": panel, "head": head, "seats": seats, "box": box}


## A seat row: round portrait, then a column for the name, a dim status line
## and (offline bots) the small dropdowns. Returns the parts.
static func seat(mine: bool) -> Dictionary:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", seat_style(mine))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var portrait := preload("res://ui/voyager_seat_portrait.gd").new()
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	var name_label := DarkRelay.label("", DarkRelay.FS_BODY, TEXT)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_label)
	var badge := BadgeIcon.make("", 24)
	badge.hide()
	name_row.add_child(badge)
	col.add_child(name_row)
	var sub := DarkRelay.label("", DarkRelay.FS_SMALL, DIM)
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(sub)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 4)
	controls.hide()
	col.add_child(controls)
	return {"box": box, "portrait": portrait, "name": name_label, "sub": sub, "controls": controls, "badge": badge}


## The full-width bottom bar (loadout and the main buttons).
static func bar_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = BAR
	sb.border_color = BORDER
	sb.border_width_top = 1
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


## The filled primary button (Start Match, Lock In) and the outlined secondary one.
static func style_button(b: Button, primary: bool) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(DarkRelay.R_CTL)
		sb.corner_detail = 1
		sb.set_border_width_all(1)
		sb.content_margin_left = 26 if primary else 18
		sb.content_margin_right = sb.content_margin_left
		if primary:
			sb.bg_color = TITLE.lightened(0.15) if state == "hover" else (Color(TITLE, 0.4) if state == "disabled" else TITLE)
			sb.border_color = TITLE
		else:
			sb.bg_color = Color(1, 1, 1, 0.06) if state == "hover" else Color(0, 0, 0, 0)
			sb.border_color = BORDER
		if state == "focus":
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = Color(0, 0, 0, 0)
		b.add_theme_stylebox_override(state, sb)
	var fg := BG if primary else TEXT
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.6))
	b.add_theme_font_size_override("font_size", 16 if primary else 15)
	b.custom_minimum_size.y = 48
