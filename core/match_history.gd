class_name MatchHistory
extends RefCounted
## The signed-in player's finished online matches, as the account service keeps
## them (tools/accounts/matches.go), and how the Match History screens word and
## draw them.

const DAY := 86400.0
const LIMIT := 50
## Every number a scoreboard row needs, for reports from older servers.
const EMPTY_ROW := {"name": "", "champion": "", "class": "", "level": 0, "kills": 0, "deaths": 0, "assists": 0, "cs": 0, "monsters": 0, "gold_earned": 0, "items": [],
	"damage_to_champions": [0.0, 0.0, 0.0], "damage_total": 0.0, "damage_to_structures": 0.0, "damage_taken": [0.0, 0.0, 0.0], "damage_mitigated": 0.0, "healing": 0.0, "healing_allies": 0.0,
	"shielding": 0.0, "shielding_allies": 0.0, "cc_seconds": 0.0, "towers": 0, "objectives": 0, "wards_placed": 0, "wards_destroyed": 0, "largest_spree": 0, "largest_multi_kill": 0, "time_dead": 0.0, "score": 0.0}


## The newest matches, newest first, or null when the service didn't answer.
static func fetch_list(parent: Node):
	var reply := await AccountSession.request(parent, HTTPClient.METHOD_GET, "/v1/me/matches?details=1&limit=%d&channel=%s" % [LIMIT, BuildChannel.id()], "", 262144)
	if reply.code != 200 or not reply.data is Array:
		return null
	return reply.data.filter(func(m) -> bool: return m is Dictionary and m.has("match_id"))


## One match's {winner, teams}, or {} when the service didn't answer. Your team
## comes first.
static func fetch_match(parent: Node, id: String) -> Dictionary:
	var reply := await AccountSession.request(parent, HTTPClient.METHOD_GET, "/v1/me/matches/" + id + "?channel=" + BuildChannel.id(), "", 262144)
	return tidy(reply.data) if reply.code == 200 and reply.data is Dictionary and reply.data.get("teams") is Array else {}


static func tidy(m: Dictionary) -> Dictionary:
	for t: Dictionary in m.teams:
		for i in t.players.size():
			t.players[i] = EMPTY_ROW.merged(t.players[i], true)
	var mine := func(t: Dictionary) -> bool: return t.players.any(func(r: Dictionary) -> bool: return r.get("you", false))
	m.teams = m.teams.filter(mine) + m.teams.filter(func(t: Dictionary) -> bool: return not mine.call(t))
	return m


static func voyager(path: String) -> ChampionData:
	var d = load(path) if path != "" and ResourceLoader.exists(path) else null
	return d as ChampionData


static func item(id: String) -> ItemData:
	var path := "res://data/items/%s.tres" % id
	return load(path) as ItemData if id != "" and ResourceLoader.exists(path) else null


## "Victory", "Defeat", or the finishing place on The Delta.
static func result_text(m: Dictionary) -> String:
	var place := int(m.get("place", 0))
	if not m.won and place > 1:
		return "%s Place" % ["2nd", "3rd"][mini(place, 3) - 2]
	return "Victory" if m.won else "Defeat"


static func result_color(m: Dictionary) -> Color:
	return PostGameScreen.COL_WIN if m.won else PostGameScreen.COL_LOSS


## "Relay Prime 5v5".
static func mode_text(m: Dictionary) -> String:
	var size := int(m.get("team_size", 5))
	var sides := "%dv%dv%d" % [size, size, size] if m.get("map", "") == MatchSetup.MAP_DELTA else "%dv%d" % [size, size]
	return "%s %s" % [MatchSetup.map_title(m.get("map", "")), sides]


## "Just now", "3 hours ago", "Yesterday" or "Dec 14".
## `short` says "3h ago".
static func ago(at: float, short := false) -> String:
	var past := Time.get_unix_time_from_system() - at
	if past < 60.0:
		return "Just Now"
	if past < DAY and short:
		return "%dh Ago" % int(past / 3600.0) if past >= 3600.0 else "%dm Ago" % int(past / 60.0)
	if past < DAY:
		return Social.title_case(ProfileScreen.time_left(past)) + " Ago"
	if past < DAY * 2.0:
		return "Yesterday"
	if past < DAY * 7.0:
		return "%d Days Ago" % int(past / DAY)
	var d := Time.get_datetime_dict_from_unix_time(int(at) + int(Time.get_time_zone_from_system().bias) * 60)
	return "%s %d" % [["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.month - 1], d.day]


## Six item slots and the ward slot. Returns [Rect2, ItemData] for tooltips.
static func draw_items(on: CanvasItem, ids: Array, at: Vector2, side: float) -> Array:
	var boxes := []
	for i in 7:
		var r := Rect2(at.x + i * (side + 3.0) + (5.0 if i == 6 else 0.0), at.y, side, side)
		var it := item(ids[i]) if i < ids.size() else null
		on.draw_rect(r, DarkRelay.HULL if it != null else Color(DarkRelay.VOID, 0.7))
		if it != null:
			if it.icon != null:
				on.draw_texture_rect(it.icon, r.grow(-1.0), false)
			boxes.append([r, it])
		on.draw_rect(r, Color(DarkRelay.HULL_EDGE, 1.0 if it != null else 0.55), false, 1.0)
	return boxes
