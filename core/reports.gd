class_name Reports
extends RefCounted
## Report A Player, the game's side: who can be reported right now, what was
## already sent this match, and the flag that opens ui/report_window.gd
## (through Social.open_report()). The account service keeps the reports
## (tools/accounts/reports.go) and a person decides what happens.

## Meta on a Voyager: the last player seen on it. Someone who left has a bot in
## their seat, and leaving is a reason to report them.
const LAST_PLAYER := "last_player"

## Lowercase names reported in this match.
static var sent := {}


## True in an online match the player is part of, signed in.
static func available(net: DedicatedServer) -> bool:
	return net != null and net.is_client() and not net.replaying and not net.spectating and Social.is_on()


## Keeps the name of whoever plays `c`, for after they leave.
static func note_player(c) -> void:
	if c.player_name != "":
		c.set_meta(LAST_PLAYER, c.player_name)


## The player on this Voyager, or the last one if they left. "" for a bot.
static func player_of(c) -> String:
	return c.player_name if c.player_name != "" else str(c.get_meta(LAST_PLAYER, ""))


static func was_sent(player: String) -> bool:
	return sent.has(player.to_lower())


static func tooltip(player: String) -> String:
	return ("You Reported %s" if was_sent(player) else "Report %s") % player


## The flag beside a player, or a check mark once they were reported.
static func draw_flag(on: CanvasItem, r: Rect2, player: String, hover: bool) -> void:
	var o := r.position
	var k := r.size.x / 24.0
	if was_sent(player):
		on.draw_polyline(PackedVector2Array([o + Vector2(6, 12.5) * k, o + Vector2(10.5, 17) * k, o + Vector2(18, 8) * k]), DarkRelay.GOOD, 2.0 * k, true)
		return
	if hover:
		on.draw_rect(r, Color(DarkRelay.UI_LINE, 0.14))
		on.draw_rect(r, Color(DarkRelay.UI_LINE, 0.8), false, 1.0)
	var col := DarkRelay.UI_LINE if hover else DarkRelay.TEXT_2
	on.draw_line(o + Vector2(7.5, 5) * k, o + Vector2(7.5, 19.5) * k, col, 2.0 * k, true)
	on.draw_colored_polygon(PackedVector2Array([o + Vector2(8.5, 5.5) * k, o + Vector2(18.5, 5.5) * k, o + Vector2(15.5, 9.5) * k, o + Vector2(18.5, 13.5) * k, o + Vector2(8.5, 13.5) * k]), col)
