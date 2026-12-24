class_name TeamColors
## The team color sets of Settings > Gameplay > Colorblind And Team Colors:
## today's blue, red and green, and three sets that stay apart for colorblind
## players. A set only changes this player's own screen. The simulation, the
## server and the network messages keep the team ids and the Classic names.
##
## Units, structures and maps take their colors when they are built, so a set
## applies between matches: Display saves the pick and Game.reset() puts it in
## use before the next world is built. Read colors with Game.team_color(t),
## Game.neutral_color() and names with Game.team_name(t) or Game.side_name(t).
##
## tests/team_colors_smoke.gd measures every set as players with each kind of
## colorblindness see it; a changed color has to pass it.

const CLASSIC := "classic"
## Set ids, in menu order.
const IDS := [CLASSIC, "red_green", "blue_yellow", "high_contrast"]
## Per set: menu label, the colors of teams 0-2, the color of neutral monsters
## and the team names that fit the colors. "own_ward" replaces OWN_WARD where
## a team is yellow.
const SETS := {
	CLASSIC: {"label": "Classic",
		"teams": [Color(0.3, 0.55, 1.0), Color(1.0, 0.32, 0.28), Color(0.45, 0.9, 0.5)],
		"neutral": Color(0.85, 0.7, 0.35), "names": ["Blue", "Red", "Green"]},
	"red_green": {"label": "Red-Green Colorblind",
		"teams": [Color("2B80FF"), Color("E8202A"), Color("FAFA70")],
		"neutral": Color("9A93A8"), "own_ward": Color("F4F6FF"), "names": ["Blue", "Red", "Yellow"]},
	"blue_yellow": {"label": "Blue-Yellow Colorblind",
		"teams": [Color("2E68FF"), Color("F5303A"), Color("8CFF8C")],
		"neutral": Color(0.85, 0.7, 0.35), "names": ["Blue", "Red", "Green"]},
	"high_contrast": {"label": "High Contrast",
		"teams": [Color("2E78FF"), Color("FF6A14"), Color("F4F6FF")],
		"neutral": Color("78747C"), "names": ["Blue", "Orange", "White"]},
}
## Team colors at least this light need a shield, own-ring or label color that
## isn't white.
const PALE := 0.8
## Your own team's wards on the minimap.
const OWN_WARD := Color(1.0, 0.9, 0.4)
## Shields on a pale team's health bar (every other team's shields are white).
const SHIELD_ON_PALE := Color(0.25, 0.72, 1.0, 0.95)

## The set in use. Change it with use().
static var current := CLASSIC
## A server keeps Classic whatever the settings file on its computer says:
## its colors and names go to every player.
static var locked := false


static func use(id: String) -> void:
	current = id if SETS.has(id) and not locked else CLASSIC


static func labels() -> Array:
	return IDS.map(func(id: String) -> String: return SETS[id].label)


static func color(team: int) -> Color:
	var row: Dictionary = SETS[current]
	return row.teams[team] if team >= 0 and team < row.teams.size() else row.neutral


## "Blue", "Red", "Green", or what the set in use calls that team.
static func name_of(team: int) -> String:
	var names: Array = SETS[current].names
	return names[team] if team >= 0 and team < names.size() else "Neutral"


static func own_ward() -> Color:
	return SETS[current].get("own_ward", OWN_WARD)


static func is_pale(c: Color) -> bool:
	return c.get_luminance() >= PALE
