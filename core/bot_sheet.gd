class_name BotSheet
extends RefCounted
## One team's sheet for Manager Night (docs/events/manager-night.md): how each
## bot plays, the Voyagers it likes, the team's plan and its bans. The match
## server loads both sheets from one private file and sets them by side before
## the draft. With no sheet set, bots play as they always do.
## Sheets are secret: never print one, send one or put one in `error`.

const VERSION := 1
const SEATS := 5
const LANES := ["top", "jungle", "mid", "bottom", "bottom"]
const LANE_IDS := {"top": 0, "mid": 1, "bottom": 2, "jungle": MatchSetup.LANE_JUNGLE}
const SKILLS := ["farming", "reactions", "fight_sense", "map_sense"]
const PLAN := ["group_up", "objectives", "towers"]
## Points a skill level costs, from 1 to 5.
const SKILL_COST := {1: 0, 2: 1, 3: 2, 4: 4, 5: 6}
const BUDGET := 40
const MAX_POOL := 3
const MAX_BANS := 5

## Why the last parse or load failed, without anything from the sheet.
static var error := ""
static var _by_team := {}

## Seat order: {name, lane, skills, style, pool}, as in the file.
var players: Array[Dictionary] = []
var plan := {}
var bans := PackedStringArray()


## Reads a sheet out of parsed JSON. Null if it is invalid (see `error`).
static func parse(data) -> BotSheet:
	error = ""
	if not data is Dictionary:
		return _fail("a sheet must be an object")
	if _whole(data.get("version"), VERSION, VERSION) == 0:
		return _fail("unknown sheet version")
	var rows = data.get("players")
	if not rows is Array or rows.size() != SEATS:
		return _fail("a sheet needs exactly %d players" % SEATS)
	var sheet := BotSheet.new()
	var name_rule := RegEx.create_from_string("^[A-Za-z0-9 ._'&-]{1,16}\\z")
	var names := {}
	var cost := 0
	for seat in SEATS:
		var row = rows[seat]
		var where := "player %d: " % (seat + 1)
		if not row is Dictionary:
			return _fail(where + "must be an object")
		var player_name = row.get("name")
		if not player_name is String or name_rule.search(player_name) == null:
			return _fail(where + "invalid name")
		if names.has(player_name):
			return _fail(where + "name used twice")
		names[player_name] = true
		if not row.get("lane") is String or row.lane != LANES[seat]:
			return _fail(where + "wrong lane for this seat")
		if not row.get("skills") is Dictionary:
			return _fail(where + "missing skills")
		var skills := {}
		for key in SKILLS:
			skills[key] = _whole(row.skills.get(key), 1, 5)
			if skills[key] == 0:
				return _fail(where + "%s must be 1 to 5" % key)
			cost += SKILL_COST[skills[key]]
		var style := _whole(row.get("style"), 1, 5)
		if style == 0:
			return _fail(where + "style must be 1 to 5")
		var pool = _voyagers(row.get("pool"), MAX_POOL)
		if pool == null:
			return _fail(where + "invalid pool")
		sheet.players.append({"name": player_name, "lane": LANES[seat], "skills": skills, "style": style, "pool": pool})
	if cost > BUDGET:
		return _fail("skills cost more than %d points" % BUDGET)
	if not data.get("plan") is Dictionary:
		return _fail("missing plan")
	for key in PLAN:
		sheet.plan[key] = _whole(data.plan.get(key), 1, 5)
		if sheet.plan[key] == 0:
			return _fail("plan: %s must be 1 to 5" % key)
	var ban_list = _voyagers(data.get("bans"), MAX_BANS)
	if ban_list == null:
		return _fail("invalid bans")
	sheet.bans = ban_list
	return sheet


## Reads the match file: team name -> BotSheet. Empty if the file or any sheet
## in it is invalid (see `error`).
static func load_match_file(path: String) -> Dictionary:
	error = ""
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		error = "can't read the match file"
		return {}
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		error = "the match file isn't valid JSON"
		return {}
	var data: Dictionary = json.data
	if _whole(data.get("version"), VERSION, VERSION) == 0 or not data.get("teams") is Dictionary or data.teams.is_empty():
		error = "the match file has the wrong shape"
		return {}
	var out := {}
	var at := 0
	for team_name in data.teams:
		at += 1
		var sheet := parse(data.teams[team_name])
		if sheet == null:
			error = "team %d: %s" % [at, error]
			return {}
		out[team_name] = sheet
	return out


## Gives `team`'s bots `sheet`. Call it before the match is built.
static func set_team(team: int, sheet: BotSheet) -> void:
	if sheet == null:
		_by_team.erase(team)
		BotTuning.set_team(team, null)
	else:
		_by_team[team] = sheet
		BotTuning.set_team(team, BotSheetRules.get_rules().team_tuning(BotTuning.get_rules(), sheet.plan))


## The sheet `team`'s bots follow, or null.
static func for_team(team: int) -> BotSheet:
	return _by_team.get(team)


static func clear() -> void:
	for team in _by_team.keys():
		set_team(team, null)


## A sheet with every setting at 3, no pools and no bans.
static func average() -> BotSheet:
	var sheet := BotSheet.new()
	for seat in SEATS:
		sheet.players.append({"name": "Player %d" % (seat + 1), "lane": LANES[seat],
			"skills": {"farming": 3, "reactions": 3, "fight_sense": 3, "map_sense": 3},
			"style": 3, "pool": PackedStringArray()})
	sheet.plan = {"group_up": 3, "objectives": 3, "towers": 3}
	return sheet


## Where each seat plays, as MatchSetup lane choices.
func lanes() -> Array:
	return players.map(func(p: Dictionary) -> int: return LANE_IDS[p.lane])


## The Voyagers `seat` likes, best first, by data file name.
func pool_for(seat: int) -> PackedStringArray:
	return players[seat].pool if seat >= 0 and seat < players.size() else PackedStringArray()


static func _fail(why: String) -> BotSheet:
	error = why
	return null


## `value` as a whole number from `lowest` to `highest`, or 0.
static func _whole(value, lowest: int, highest: int) -> int:
	if not (value is int or value is float) or value != floorf(value) or value < lowest or value > highest:
		return 0
	return int(value)


## Up to `most` Voyager file names with no repeats, or null.
static func _voyagers(value, most: int) -> Variant:
	if not value is Array or value.size() > most:
		return null
	var rule := RegEx.create_from_string("^[a-z0-9_]{1,40}\\z")
	var out := PackedStringArray()
	for id in value:
		if not id is String or rule.search(id) == null or id in out:
			return null
		out.append(id)
	return out
