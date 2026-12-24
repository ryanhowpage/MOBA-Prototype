class_name RankedScreen
extends QueueScreen
## Ranked, opened from Play on the main menu: the player's emblem, rating and
## record on the left, the queue (alone or with a friend) in the middle, and
## the rank ladder with the season's top ten on the right. Shows what the
## account service answers (RankedClient); nothing is decided here.

var _icon := RankIcon.make(-1, 190)
var _rank: Label
var _rating: Label
var _progress := XpBar.new()
var _progress_text: Label
var _pips: HBoxContainer
var _record: Label
var _last: Label
var _ladder: VBoxContainer
var _top: VBoxContainer
var _ladder_for := []


func _init() -> void:
	name = "RankedScreen"
	how = "Alone or with one friend. The queue finds ten players near your rating, everyone accepts, then you ban and pick in tournament order. A match never starts with bots."


func _ready() -> void:
	super._ready()
	_load_top.call_deferred()


func _build_columns() -> void:
	_body.add_child(_build_rank())
	var queue := _build_queue()
	var col := queue.get_child(0)
	col.add_child(HSeparator.new())
	col.add_child(DarkRelay.caps_label("Play With A Friend"))
	col.add_child(party)
	_body.add_child(queue)
	_body.add_child(_build_ladder())


func max_party() -> int:
	return 2


func party_hint() -> String:
	return "Your friend needs the game open in the main menu, and a rank next to yours at most."


func _build_rank() -> Control:
	var col := _column(330)
	col.add_child(_spring())
	_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_icon)
	_rank = DarkRelay.title_label("", DarkRelay.FS_DISPLAY)
	_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_rank)
	_rating = _centered(DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	col.add_child(_rating)
	_pips = HBoxContainer.new()
	_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	_pips.add_theme_constant_override("separation", DarkRelay.SP_1)
	col.add_child(_pips)
	col.add_child(_progress)
	_progress_text = _centered(DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	col.add_child(_progress_text)
	_record = _centered(DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	col.add_child(_record)
	col.add_child(_spring())
	_last = _centered(DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	col.add_child(_last)
	return col.get_parent()


func _build_ladder() -> Control:
	var col := _column(330)
	col.add_child(DarkRelay.title_label("Ranks", DarkRelay.FS_TITLE))
	_ladder = VBoxContainer.new()
	_ladder.add_theme_constant_override("separation", 2)
	col.add_child(_ladder)
	col.add_child(HSeparator.new())
	col.add_child(DarkRelay.title_label("Top Ten", DarkRelay.FS_TITLE))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_top = VBoxContainer.new()
	_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_theme_constant_override("separation", 2)
	scroll.add_child(_top)
	show_top([])
	return col.get_parent()


func _load_top() -> void:
	var rows := await client.top()
	if is_inside_tree():
		show_top(rows)


# --------------------------------------------------------------- state

func _show_state() -> void:
	super._show_state()
	if not is_inside_tree():
		return
	var ready := client.available()
	var s := client.state
	_subtitle.text = "Season %d: %s" % [s.season.get("number", 1), s.season.get("name", "")] if ready else ""
	_show_rank(s.you if ready else {}, s.ranks if ready else [])
	_last.text = RankedClient.result_text(client.last_result()) if ready else ""


func _show_rank(you: Dictionary, ranks: Array) -> void:
	var placed: bool = you.get("placed", false)
	var rank := int(you.get("rank", -1))
	_icon.rank = rank
	_rank.text = RankIcon.title(rank, int(you.get("step", 0)))
	_rank.add_theme_color_override("font_color", RankIcon.color(rank))
	_rating.text = "%d" % you.rating if placed else ""
	_rating.visible = placed
	_progress.visible = placed and rank < ranks.size() - 1
	_pips.visible = not placed and not you.is_empty()
	if placed:
		_progress.ratio = RankedClient.step_progress(ranks, you)
		_progress_text.text = "%d points to %s" % [ceili(RankedClient.points_to_next(ranks, you)), RankIcon.title(rank, int(you.step) - 1) if you.step > 1 else RankIcon.title(rank + 1, 3 if rank + 1 < ranks.size() - 1 else 0)] if _progress.visible else "The last rank. The ten highest ratings are on the board."
	elif not you.is_empty():
		var left := int(you.placements_left)
		_progress_text.text = "%d placement match%s to go. Your rank shows after the last one." % [left, "" if left == 1 else "es"]
		while _pips.get_child_count() < int(you.placements):
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(22, 8)
			_pips.add_child(pip)
		for i in _pips.get_child_count():
			_pips.get_child(i).visible = i < int(you.placements)
			_pips.get_child(i).color = DarkRelay.GOLD if i < int(you.matches) else DarkRelay.HULL_EDGE
	else:
		_progress_text.text = ""
	var matches := int(you.get("matches", 0))
	var wins := int(you.get("wins", 0))
	_record.text = "%d won, %d lost (%d%%)" % [wins, matches - wins, roundi(100.0 * wins / matches)] if matches > 0 else ""
	_show_ladder(ranks, rank)


func _show_ladder(ranks: Array, mine: int) -> void:
	if _ladder_for == [ranks.size(), mine]:
		return
	_ladder_for = [ranks.size(), mine]
	for c in _ladder.get_children():
		c.queue_free()
	for i in range(ranks.size() - 1, -1, -1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", DarkRelay.SP_3)
		row.add_child(RankIcon.make(i, 40))
		var title := DarkRelay.label(str(ranks[i].get("name", "")), DarkRelay.FS_SUB, RankIcon.color(i) if i == mine else DarkRelay.SIGNAL)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var from := int(ranks[i].get("from", 0))
		row.add_child(DarkRelay.label("%d and up" % from if from > 0 else "Under %d" % int(ranks[1].get("from", 0)), DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		_ladder.add_child(row)


func show_top(rows: Array) -> void:
	for c in _top.get_children():
		c.queue_free()
	if rows.is_empty():
		var none := DarkRelay.label("Nobody has reached Galactic yet this season.", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_top.add_child(none)
		return
	for i in rows.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", DarkRelay.SP_2)
		var place := DarkRelay.label("%d" % (i + 1), DarkRelay.FS_BODY, DarkRelay.GOLD if i < 3 else DarkRelay.TEXT_2)
		place.custom_minimum_size.x = 24
		row.add_child(place)
		var who := DarkRelay.label(str(rows[i].get("name", "")), DarkRelay.FS_BODY, DarkRelay.GOLD if rows[i].get("name") == AccountSession.display_name() else DarkRelay.SIGNAL)
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		row.add_child(DarkRelay.label("%d" % int(rows[i].get("rating", 0)), DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		_top.add_child(row)


func _why_closed() -> String:
	return why_closed(client.state, client.now())


## Why this player can't queue right now, or "".
static func why_closed(s: Dictionary, now: float) -> String:
	if s.closed == "hours":
		var text := "Ranked is open %s." % hours_text(s.hours)
		var wait := float(s.get("change_at", 0)) - now
		return text + (" It opens in %s." % RankedClient.long_wait(wait) if wait > 0.0 else "")
	if int(s.get("level", 0)) < int(s.get("entry_level", 0)):
		return "Ranked opens at account level %d. You are level %d." % [s.entry_level, s.level]
	if float(s.get("penalty_until", 0)) > now:
		var why: String = {"accept": "You didn't accept a match", "skip": "You didn't accept a match", "quit": "You left a match", "draft": "You left a draft", "left": "You left a ranked match"}.get(s.get("penalty", ""), "You left a match")
		return "%s, so you can queue again in %s." % [why, RankedClient.long_wait(float(s.penalty_until) - now)]
	return ""


## "Friday, Saturday and Sunday, 7 PM to 11 PM ET".
static func hours_text(hours: Dictionary) -> String:
	var days: Array = hours.get("days", [])
	var list := str(days[0]) if days.size() == 1 else "every day" if days.size() == 7 else ", ".join(days.slice(0, -1)) + " and " + str(days[-1]) if days.size() > 1 else ""
	return "%s, %s to %s ET" % [list, _hour(int(hours.get("from", 0))), _hour(int(hours.get("to", 0)))]


static func _hour(h: int) -> String:
	return "%d %s" % [12 if h % 12 == 0 else h % 12, "AM" if h % 24 < 12 else "PM"]
