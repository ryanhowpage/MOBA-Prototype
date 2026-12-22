class_name RankedScreen
extends Control
## Ranked, opened from Play on the main menu: the player's emblem, rating and
## record on the left, the queue (alone or with a friend) in the middle, and
## the rank ladder with the season's top ten on the right. Shows what the
## account service answers (RankedClient); nothing is decided here.

signal closed

const NAME_HINT := "Friend's Name"

var client: RankedClient

var _margin: MarginContainer
var _season: Label
var _icon := RankIcon.make(-1, 190)
var _rank: Label
var _rating: Label
var _progress := XpBar.new()
var _progress_text: Label
var _pips: HBoxContainer
var _record: Label
var _last: Label
var _status: Label
var _queue_button: Button
var _queue_text: Label
var _message: Label
var _pair_text: Label
var _name: LineEdit
var _invite: Button
var _pair_accept: Button
var _pair_leave: Button
var _ladder: VBoxContainer
var _top: VBoxContainer
var _busy := false
var _ladder_for := []


func _ready() -> void:
	name = "RankedScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if client == null:
		client = RankedClient.instance(get_tree())
	client.watching = true
	client.show_result = false
	client.note = ""
	client.changed.connect(_show_state)
	_build()
	resized.connect(_fit)
	# Wrapped text asks for a tall column until it knows its width, and a
	# control never shrinks back by itself.
	_margin.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_fit()
	_show_state()
	_queue_button.grab_focus.call_deferred()
	_load_top.call_deferred()


func _exit_tree() -> void:
	client.watching = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


# ------------------------------------------------------------- layout

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_margin = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_4)
	add_child(_margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	_margin.add_child(col)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(header)
	var back := _button("Back", close)
	back.tooltip_text = "Back to the main menu (Esc). You stay in the queue."
	header.add_child(back)
	header.add_child(DarkRelay.title_label("Ranked", DarkRelay.FS_TITLE + 4))
	_season = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	header.add_child(_season)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", DarkRelay.SP_4)
	col.add_child(body)
	body.add_child(_build_rank())
	body.add_child(_build_queue())
	body.add_child(_build_ladder())


## Never below the 1280x720 layout: smaller windows shrink it.
func _fit() -> void:
	var fit := clampf(minf(size.x / 1280.0, size.y / 720.0), 0.01, 1.0)
	_margin.scale = Vector2.ONE * fit
	_margin.size = size / fit


func _column(width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.35), 1, DarkRelay.R_PANEL)
	style.set_content_margin_all(DarkRelay.SP_4)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size.x = width
	if width <= 0.0:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	panel.add_child(col)
	return col


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = DarkRelay.H_MD
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	b.pressed.connect(action)
	return b


func _centered(font_size: int, color: Color) -> Label:
	var l := DarkRelay.label("", font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _spring() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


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


func _build_queue() -> Control:
	var col := _column(0)
	col.add_child(DarkRelay.title_label("5v5 On Relay Prime", DarkRelay.FS_TITLE))
	var how := DarkRelay.label("Alone or with one friend. The queue finds ten players near your rating, everyone accepts, then you ban and pick in tournament order. A match never starts with bots.", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(how)
	col.add_child(_spring())
	_queue_text = DarkRelay.title_label("", DarkRelay.FS_DISPLAY)
	_queue_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_queue_text)
	_status = _centered(DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	col.add_child(_status)
	_queue_button = _button("Find Match", _on_queue)
	_queue_button.name = "RankedQueue"
	_queue_button.custom_minimum_size = Vector2(300, 64)
	_queue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	DarkRelay.make_primary(_queue_button)
	_queue_button.add_theme_font_override("font", DarkRelay.display_font(true))
	_queue_button.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE + 4)
	col.add_child(_queue_button)
	_message = _centered(DarkRelay.FS_BODY, DarkRelay.WARN)
	_message.custom_minimum_size.y = 44
	col.add_child(_message)
	col.add_child(_spring())
	var rule := HSeparator.new()
	col.add_child(rule)
	col.add_child(DarkRelay.caps_label("Play With A Friend"))
	_pair_text = DarkRelay.label("", DarkRelay.FS_BODY)
	_pair_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_pair_text)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = DarkRelay.H_MD
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(row)
	_name = LineEdit.new()
	_name.name = "RankedFriend"
	_name.placeholder_text = NAME_HINT
	_name.max_length = 32
	_name.custom_minimum_size.x = 240
	_name.text_submitted.connect(func(_t: String) -> void: _on_invite())
	_name.text_changed.connect(func(_t: String) -> void: _show_state())
	row.add_child(_name)
	_invite = _button("Invite", _on_invite)
	row.add_child(_invite)
	_pair_accept = _button("Join", _on_pair_accept)
	DarkRelay.make_primary(_pair_accept)
	row.add_child(_pair_accept)
	_pair_leave = _button("Leave Pair", _on_pair_leave)
	row.add_child(_pair_leave)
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


# ------------------------------------------------------------- actions

func _act(action: String, body := {}) -> void:
	if _busy:
		return
	_busy = true
	_show_state()
	await client.act(action, body)
	_busy = false
	if is_inside_tree():
		_show_state()


func _on_queue() -> void:
	match client.queue_state():
		"ready":
			client.join()
		"idle":
			_act("queue")
		"queued":
			_act("leave")


func _on_invite() -> void:
	var friend := _name.text.strip_edges()
	if friend == "":
		return
	await _act("pair", {"action": "invite", "name": friend})
	if is_inside_tree() and client.note == "":
		client.note = "Invite sent to %s. They have a minute to join." % friend
		_name.clear()
		_show_state()


func _on_pair_accept() -> void:
	_act("pair", {"action": "accept"})


func _on_pair_leave() -> void:
	_act("pair", {"action": "leave" if str(client.state.pair.get("friend", "")) != "" else "decline"})


func _load_top() -> void:
	var rows := await client.top()
	if is_inside_tree():
		show_top(rows)


# --------------------------------------------------------------- state

func _process(_delta: float) -> void:
	# The queue clock and the waits count down between answers.
	_show_queue()


func _show_state() -> void:
	if not is_inside_tree():
		return
	var ready := client.available()
	var s := client.state
	_season.text = "Season %d: %s" % [s.season.get("number", 1), s.season.get("name", "")] if ready else ""
	_show_rank(s.you if ready else {}, s.ranks if ready else [])
	_last.text = RankedClient.result_text(client.last_result()) if ready else ""
	_show_pair(s.pair if ready else {})
	_show_queue()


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


func _show_pair(pair: Dictionary) -> void:
	var friend := str(pair.get("friend", ""))
	var invite := str(pair.get("invite", ""))
	var idle := client.queue_state() == "idle" and client.available()
	_name.visible = friend == "" and invite == ""
	_name.editable = idle
	_invite.visible = _name.visible
	_invite.disabled = _busy or not idle or _name.text.strip_edges() == ""
	_pair_accept.visible = friend == "" and invite != ""
	_pair_accept.disabled = _busy or not idle
	_pair_leave.visible = not _name.visible
	_pair_leave.text = "Leave Pair" if friend != "" else "Decline"
	_pair_leave.disabled = _busy or not idle
	if friend != "":
		_pair_text.text = "You are paired with %s. %s" % [friend, "Find Match queues both of you." if pair.get("leader", true) else "They start the queue."]
	elif invite != "":
		_pair_text.text = "%s wants to queue with you." % invite
	else:
		_pair_text.text = "Your friend needs Ranked open too, and a rank next to yours at most."


func _show_queue() -> void:
	var s := client.state
	var ready := client.available()
	var q := client.queue()
	var idle: bool = q.state == "idle"
	var follower: bool = ready and str(s.pair.get("friend", "")) != "" and not s.pair.get("leader", true)
	match q.state:
		"queued":
			_queue_button.text = "Leave Queue"
		"ready":
			_queue_button.text = "Rejoin Match"
		_:
			_queue_button.text = "Find Match"
	_queue_button.disabled = _busy or not ready or q.state in ["found", "starting"] or idle and (why_closed(s, client.now()) != "" or follower)
	_queue_text.text = RankedClient.clock(client.now() - float(q.get("since", client.now()))) if q.state == "queued" else ""
	_queue_text.visible = _queue_text.text != ""
	_message.text = client.note
	if not ready:
		_status.text = "Asking The Account Service..." if AccountSession.signed_in() else "Sign in with Discord in the launcher to play ranked."
	elif q.state == "ready":
		_status.text = "Your match is still running. Your seat is yours until it ends."
	elif q.state == "queued":
		var n := int(q.get("searching", 0))
		_status.text = "%d player%s searching. You can play vs bots or use the Practice Range while you wait." % [n, "" if n == 1 else "s"]
	elif why_closed(s, client.now()) != "":
		_status.text = why_closed(s, client.now())
	elif follower:
		_status.text = "%s starts the queue for both of you." % s.pair.friend
	else:
		var searching := int(q.get("searching", 0))
		_status.text = "%d player%s in the queue right now." % [searching, "" if searching == 1 else "s"]


## Why this player can't queue right now, or "".
static func why_closed(s: Dictionary, now: float) -> String:
	if s.closed == "hours":
		var text := "Ranked is open %s." % hours_text(s.hours)
		var wait := float(s.get("change_at", 0)) - now
		return text + (" It opens in %s." % RankedClient.long_wait(wait) if wait > 0.0 else "")
	if int(s.get("level", 0)) < int(s.get("entry_level", 0)):
		return "Ranked opens at account level %d. You are level %d." % [s.entry_level, s.level]
	if float(s.get("penalty_until", 0)) > now:
		var why: String = {"accept": "You didn't accept a match", "draft": "You left a draft", "left": "You left a ranked match"}.get(s.get("penalty", ""), "You left a match")
		return "%s, so you can queue again in %s." % [why, RankedClient.long_wait(float(s.penalty_until) - now)]
	return ""


## "Friday, Saturday and Sunday, 7 PM to 11 PM ET".
static func hours_text(hours: Dictionary) -> String:
	var days: Array = hours.get("days", [])
	var list := str(days[0]) if days.size() == 1 else "every day" if days.size() == 7 else ", ".join(days.slice(0, -1)) + " and " + str(days[-1]) if days.size() > 1 else ""
	return "%s, %s to %s ET" % [list, _hour(int(hours.get("from", 0))), _hour(int(hours.get("to", 0)))]


static func _hour(h: int) -> String:
	return "%d %s" % [12 if h % 12 == 0 else h % 12, "AM" if h % 24 < 12 else "PM"]
