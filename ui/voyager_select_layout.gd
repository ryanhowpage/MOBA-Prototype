class_name VoyagerSelectLayout
## The colors and styles the Voyager select screens share with the first
## matches' screen, the match list and the practice range's Voyager picker. The layout
## itself is VoyagerSelectStage (ui/voyager_select_stage.gd).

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


static func class_color(d: ChampionData) -> Color:
	return CLASS_COLORS.get(d.champion_class, d.color_tint) if d != null else BORDER


static func team_color(team: int) -> Color:
	if team < 0 or team >= TEAM_COLORS.size():
		return TITLE
	return TEAM_COLORS[team] if TeamColors.current == TeamColors.CLASSIC else Game.team_color(team)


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
