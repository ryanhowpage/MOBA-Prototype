class_name UnrankedScreen
extends QueueScreen
## Unranked, opened from Play on the main menu: the party on the left and the
## queue next to it. No rank, no points: only who to play with.


func _init() -> void:
	name = "UnrankedScreen"
	mode = RankedMatch.UNRANKED
	title = "Unranked"
	how = "Alone or with up to four friends. No rank and no points. If ten players don't turn up in time, bots take the empty seats."


func _build_columns() -> void:
	var col := _column(400)
	col.add_child(DarkRelay.title_label("Your Party", DarkRelay.FS_TITLE))
	party.slots = max_party()
	col.add_child(party)
	_body.add_child(col.get_parent())
	_body.add_child(_build_queue())


func max_party() -> int:
	return int(client.unranked().get("party", 5))


func party_hint() -> String:
	return "Your friends need the game open in the main menu."


func _show_state() -> void:
	super._show_state()
	if is_inside_tree():
		_subtitle.text = "Bots Fill In After %s" % Social.title_case(RankedClient.long_wait(float(client.unranked().get("bots_after", 180)))) if client.available(mode) else ""


func _searching() -> int:
	return int(client.unranked().get("searching", 0))


func _queued_text(n: int) -> String:
	if client.queue_mode() != mode:
		return super._queued_text(n)
	if client.unranked().get("server_starting", false) and not client.unranked().get("server_free", true):
		return "%d player%s searching. Every server is busy, so another one is starting for you. That takes a few minutes. You can play vs bots or use the Practice Range while you wait." % [n, "" if n == 1 else "s"]
	if not client.unranked().get("server_free", true):
		return "%d player%s searching. The server is busy, so your match starts when it is free. You can play vs bots or use the Practice Range while you wait." % [n, "" if n == 1 else "s"]
	return super._queued_text(n)


func _why_closed() -> String:
	return why_closed(client.unranked(), client.now())


## Why this player can't queue right now, or "".
static func why_closed(s: Dictionary, now: float) -> String:
	if float(s.get("penalty_until", 0)) <= now:
		return ""
	var why: String = {"skip": "You didn't accept a match", "quit": "You left a match"}.get(s.get("penalty", ""), "You left a match")
	return "%s, so you can queue again in %s." % [why, RankedClient.long_wait(float(s.penalty_until) - now)]
