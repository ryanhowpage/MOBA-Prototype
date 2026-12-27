class_name Recommended
extends RefCounted
## The game's recommended talent and relic, for the green Recommended tag in the
## pickers and for matches where the game picks for you (core/first_matches.gd).
## A talent is the one bots prefer (TalentOption.bot_weight); where bots have no
## favorite, data/recommended_talents.json names it, so what bots pick stays as
## it was. A relic is the first in the loadout, which you get when time runs out.
##
## Settings > Gameplay > Show Recommended Picks turns the tags off.

const TALENTS := "res://data/recommended_talents.json"

static var _talents := {}


## Which option of `tier` is recommended for the Voyager `data`.
static func talent(data: ChampionData, tier: TalentTier) -> int:
	var best := 0
	var tied := true
	for i in range(1, tier.options.size()):
		var a: float = tier.options[i].bot_weight
		var b: float = tier.options[best].bot_weight
		if a != b:
			tied = false
		if a > b:
			best = i
	if tied:
		if _talents.is_empty():
			_talents = JSON.parse_string(FileAccess.get_file_as_string(TALENTS))
		var id := data.resource_path.get_file().get_basename() if data != null else ""
		var title := str(_talents.get(id, {}).get(str(tier.level), ""))
		for i in tier.options.size():
			if tier.options[i].display_name == title:
				return i
	return best


## The green tag, the same on every recommended pick.
static func tag() -> Label:
	var l := Label.new()
	l.text = "Recommended"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", DarkRelay.ui_font(700))
	l.add_theme_font_size_override("font_size", DarkRelay.FS_MICRO)
	l.add_theme_color_override("font_color", DarkRelay.VOID)
	var box := StyleBoxFlat.new()
	box.bg_color = DarkRelay.GOOD
	box.set_corner_radius_all(DarkRelay.R_CHIP)
	box.content_margin_left = 7
	box.content_margin_right = 7
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	l.add_theme_stylebox_override("normal", box)
	return l
