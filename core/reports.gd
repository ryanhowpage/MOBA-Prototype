class_name Reports
extends RefCounted
## Report A Player, the game's side: who can be reported right now, what was
## already sent this match, and the flag that opens ui/report_window.gd
## (through Social.open_report()). The account service keeps the reports
## (tools/accounts/reports.go) and a person decides what happens.

## Who can be reported, as the server told it (DedicatedServer._report_state):
## {match, people: {net id: [account id, name]}}. Only players whose sign-in the
## server checked are in it: any other name could be someone else's. Someone who
## left stays in it while a bot has their seat.
static var known := {}
## Account ids reported in this match.
static var sent := {}


## Reads who can be reported in the match `net` is in. True when there is one:
## online, playing in it and signed in, on a server that checks sign-ins.
static func look(net: DedicatedServer) -> bool:
	known = {}
	if net != null and net.is_client() and not net.replaying and not net.spectating and Social.is_on():
		known = net.lobby.get("report", {})
	return not known.is_empty()


## The signed-in player on this Voyager, or the one who left it to a bot:
## {id, name, match}. {} for a bot or a guest.
static func person_on(c) -> Dictionary:
	var row: Array = known.get("people", {}).get(c.get_meta("net_id", -1), [])
	return {} if row.is_empty() else {"id": row[0], "name": row[1], "match": known.match}


## The name to show for this Voyager's player, "" for a bot.
static func player_of(c) -> String:
	return c.player_name if c.player_name != "" else person_on(c).get("name", "")


static func was_sent(person: Dictionary) -> bool:
	return sent.has(person.id)


static func tooltip(person: Dictionary) -> String:
	return ("You Reported %s" if was_sent(person) else "Report %s") % person.name


## The flag beside a player, or a check mark once they were reported.
static func draw_flag(on: CanvasItem, r: Rect2, person: Dictionary, hover: bool) -> void:
	var o := r.position
	var k := r.size.x / 24.0
	if was_sent(person):
		on.draw_polyline(PackedVector2Array([o + Vector2(6, 12.5) * k, o + Vector2(10.5, 17) * k, o + Vector2(18, 8) * k]), DarkRelay.GOOD, 2.0 * k, true)
		return
	if hover:
		on.draw_rect(r, Color(DarkRelay.UI_LINE, 0.14))
		on.draw_rect(r, Color(DarkRelay.UI_LINE, 0.8), false, 1.0)
	var col := DarkRelay.UI_LINE if hover else DarkRelay.TEXT_2
	on.draw_line(o + Vector2(7.5, 5) * k, o + Vector2(7.5, 19.5) * k, col, 2.0 * k, true)
	on.draw_colored_polygon(PackedVector2Array([o + Vector2(8.5, 5.5) * k, o + Vector2(18.5, 5.5) * k, o + Vector2(15.5, 9.5) * k, o + Vector2(18.5, 13.5) * k, o + Vector2(8.5, 13.5) * k]), col)
