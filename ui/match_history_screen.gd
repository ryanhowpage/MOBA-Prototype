class_name MatchHistoryScreen
extends AccountPage
## The player's finished online matches: the list on the left and the one they
## click on the right (MatchDetails), with its replay when the DEV server or
## the replays folder still has it. Opened from the Profile and the Collection.

signal closed

const TIP := "Your online matches: scoreboards, builds, damage and replays"
const REPLAY_DIR := "user://replays"
const SERVER_RETRYING := "The server isn't answering. Trying again…"
const DOWNLOADING := "Downloading the replay…"

var _margin: MarginContainer
var _rail: PanelContainer
var _list := VBoxContainer.new()
var _details := MatchDetails.new()
var _pane: PanelContainer
var _matches: Array = []
var _selected := -1
## Scoreboards already fetched, by match id.
var _known := {}
## Replay files the DEV server has, once it answered.
var _shared: Array = []
var _asked_server := false
var _retrying := false
var _unreadable := {}
var _fetch: ReplayFetch


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_fit)
	RankedClient.instance(get_tree()).overlay.bar_changed.connect(_fit)
	_margin.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_fit()
	_load.call_deferred()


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
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	var back := _button("Back", close)
	back.tooltip_text = "Back (Esc)"
	head.add_child(back)
	head.add_child(DarkRelay.title_label("Match History", DarkRelay.FS_TITLE + 4))
	_status = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.WARN)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.hide()
	head.add_child(_status)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", DarkRelay.SP_4)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	_rail = _panel()
	body.add_child(_rail)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rail.add_child(scroll)
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_pane = _panel()
	_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_pane)
	_pane.add_child(_details)
	_details.replay_pressed.connect(_watch)
	_rail.hide()
	_pane.hide()


## Never below the layout of 1280x720 with the menu bar on top: smaller windows
## shrink it. The queue's bar
## gets its own room at the top.
func _fit() -> void:
	if not is_inside_tree():
		return
	var room := RankedClient.instance(get_tree()).overlay.menu_room()
	var space := Vector2(size.x, size.y - room)
	var fit := clampf(minf(space.x / 1280.0, space.y / 640.0), 0.01, 1.0)
	_margin.position.y = room
	_margin.scale = Vector2.ONE * fit
	_margin.size = space / fit
	_rail.custom_minimum_size.x = clampf(space.x / fit * 0.235, 300.0, 400.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


# --------------------------------------------------------------- matches

func _load() -> void:
	if not AccountSession.signed_in():
		_say("Sign in with Discord in the launcher to keep a match history.")
		return
	_say("Loading your matches…")
	var found = await MatchHistory.fetch_list(self)
	if not is_inside_tree():
		return
	if found == null:
		_say("The account service didn't answer. Try again in a moment.")
		return
	show_list(found)
	if BuildChannel.is_dev() and not found.is_empty():
		_load_replays()
	else:
		_asked_server = true
		_show_replay()


func _load_replays() -> void:
	while is_inside_tree() and not _leaving():
		var names = await ReplayFetch.names(self, MainMenu.BETA_SERVER, MainMenu.BETA_SERVER_PORT)
		if not is_inside_tree() or _leaving():
			return
		_retrying = names == null
		if not _retrying:
			_shared = names
			_asked_server = true
		_show_replay()
		if not _retrying:
			return
		await get_tree().create_timer(4.0).timeout


func show_list(found: Array) -> void:
	_matches = found
	_free_children(_list)
	_say("" if not found.is_empty() else "No online matches yet. Finish one and it shows up here.")
	_rail.visible = not found.is_empty()
	_pane.visible = _rail.visible
	var group := ButtonGroup.new()
	for i in found.size():
		var row := MatchRow.make(found[i])
		row.button_group = group
		row.pressed.connect(pick.bind(i))
		_list.add_child(row)
	if not found.is_empty():
		pick(0)


## Shows match `i`, fetching its scoreboard the first time.
func pick(i: int) -> void:
	_selected = i
	for n in _list.get_child_count():
		(_list.get_child(n) as MatchRow).set_pressed_no_signal(n == i)
	var entry: Dictionary = _matches[i]
	var id: String = entry.match_id
	_details.show_match(entry.merged(_known.get(id, {"teams": []})))
	_say("" if _fetch == null else DOWNLOADING)
	_show_replay()
	if _known.has(id):
		return
	var found := await MatchHistory.fetch_match(self, id)
	if not is_inside_tree():
		return
	if not found.is_empty():
		_known[id] = found
	if _selected != i:
		return
	if found.is_empty():
		# An older request can fail after a newer one brought the scoreboard.
		if _known.has(id):
			return
		_say("Couldn't load this scoreboard. Click the match to try again.")
	else:
		_details.show_match(entry.merged(found))


# --------------------------------------------------------------- replays

## Why this match has no replay to watch, or "".
func replay_problem(entry: Dictionary) -> String:
	var file := str(entry.get("replay", ""))
	if not ReplayShare.valid_name(file):
		return "This match wasn't recorded."
	if int(entry.get("protocol", 0)) != DedicatedServer.PROTOCOL_VERSION:
		return "This match was played on another version of the game, so its replay can't play here."
	if (not FileAccess.file_exists(REPLAY_DIR.path_join(file)) or file in _unreadable) and file not in _shared:
		if _retrying:
			return SERVER_RETRYING
		if file in _unreadable and _asked_server:
			return "The local replay can't be read and no replacement is available."
		return "Looking for the replay…" if not _asked_server else "The server no longer has this replay."
	return ""


func _show_replay() -> void:
	if _selected < 0:
		return
	if _fetch != null:
		_details.show_replay("Downloading…", "A replay is on its way.")
		return
	var why := replay_problem(_matches[_selected])
	var replace: bool = _matches[_selected].get("replay", "") in _unreadable
	var label := "Download Again" if replace else "Watch Replay"
	_details.show_replay(label if why == "" else "No Replay", why)
	if why == SERVER_RETRYING:
		_say(why)
	elif _status.text == SERVER_RETRYING:
		_say("")


func _watch() -> void:
	var file: String = _matches[_selected].replay
	if FileAccess.file_exists(REPLAY_DIR.path_join(file)) and file not in _unreadable:
		_play(file)
		return
	if not BuildChannel.is_dev() or file not in _shared:
		return
	_fetch = ReplayFetch.new()
	add_child(_fetch)
	_fetch.finished.connect(_on_downloaded.bind(file))
	_say(DOWNLOADING)
	_show_replay()
	_fetch.start_one(MainMenu.BETA_SERVER, MainMenu.BETA_SERVER_PORT, file, REPLAY_DIR)


func _on_downloaded(_count: int, error: String, file: String) -> void:
	_fetch = null
	if error == "":
		_unreadable.erase(file)
	# A replay closes any connection first, so one that arrives as this screen
	# goes away must not start: the player may be joining a match.
	if _leaving():
		return
	_show_replay()
	# Someone who clicked on to another match meanwhile stays there, and keeps
	# whatever that match's status line says.
	if _matches[_selected].get("replay", "") != file:
		if _status.text == DOWNLOADING:
			_say("")
		return
	_say("" if error == "" else "The replay didn't download. Try again in a moment.")
	if error == "":
		_play(file)


## Whether this screen, or one it sits in, is closing this frame.
func _leaving() -> bool:
	var node: Node = self
	while node != null:
		if node.is_queued_for_deletion():
			return true
		node = node.get_parent()
	return false


func _play(file: String) -> void:
	var error := ReplayPlayer.play(get_tree(), REPLAY_DIR.path_join(file))
	if error != "" and BuildChannel.is_dev():
		_unreadable[file] = true
		_show_replay()
	_say(error)
