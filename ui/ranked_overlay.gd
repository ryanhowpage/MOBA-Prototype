class_name RankedOverlay
extends CanvasLayer
## The queues on top of whatever is open: a bar while the player waits in one
## (it keeps running in the Practice Range and bot matches), the Match Found
## box with Accept and Decline, a bar to rejoin a match that is still running
## and one for a party invite. Shows what RankedClient knows; nothing is
## decided here.

## The bar showed, hid or changed size (see menu_room).
signal bar_changed

## Seconds in the queue before the bar suggests a bot match meanwhile.
const LONG_WAIT := 600.0
## Gap to the top of the window: below the scoreboard in a match.
const TOP_MENU := 12.0
const TOP_MATCH := 96.0

var client: RankedClient

var _bar := PanelContainer.new()
var _bar_text := DarkRelay.label("", DarkRelay.FS_BODY)
var _bar_button := Button.new()
var _bar_decline := Button.new()
var _found := Control.new()
var _found_title := DarkRelay.title_label("", DarkRelay.FS_HERO, DarkRelay.GOLD)
var _found_text := DarkRelay.label("", DarkRelay.FS_SUB)
var _count_bar := ProgressBar.new()
var _pips := HBoxContainer.new()
var _back := Button.new()
var _accept := Button.new()
var _decline := Button.new()


func _init(for_client: RankedClient = null) -> void:
	client = for_client
	# Over loading screens too (ui/match_loading.gd): Accept can't wait.
	layer = 125


func _ready() -> void:
	_build_bar()
	_build_found()
	client.changed.connect(_show_state)
	_show_state()


func _build_bar() -> void:
	_bar.name = "RankedBar"
	var style := DarkRelay.panel_style(DarkRelay.GOLD, 1, DarkRelay.R_PANEL)
	style.set_content_margin_all(DarkRelay.SP_2)
	style.content_margin_left = DarkRelay.SP_4
	_bar.add_theme_stylebox_override("panel", style)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_bar)
	_bar.visibility_changed.connect(bar_changed.emit)
	_bar.resized.connect(bar_changed.emit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	_bar.add_child(row)
	row.add_child(_bar_text)
	_bar_button.pressed.connect(_on_bar)
	_bar_decline.text = "Decline"
	_bar_decline.pressed.connect(func() -> void: client.act("pair", {"action": "decline"}))
	for b: Button in [_bar_button, _bar_decline]:
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = DarkRelay.H_SM
		row.add_child(b)


func _on_bar() -> void:
	match client.queue_state():
		"ready":
			client.join()
		"idle":
			client.act("pair", {"action": "accept"})
		_:
			client.act("leave")


func _build_found() -> void:
	_found.name = "RankedFound"
	_found.set_anchors_preset(Control.PRESET_FULL_RECT)
	_found.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_found)
	var dim := ColorRect.new()
	dim.color = Color(DarkRelay.VOID, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_found.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_found.add_child(center)
	var panel := PanelContainer.new()
	var style := DarkRelay.panel_style(DarkRelay.GOLD, 2, 14)
	style.set_content_margin_all(DarkRelay.SP_5)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 440
	col.add_theme_constant_override("separation", DarkRelay.SP_4)
	panel.add_child(col)
	for l: Label in [_found_title, _found_text]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	_pips.add_theme_constant_override("separation", DarkRelay.SP_1)
	col.add_child(_pips)
	_count_bar.show_percentage = false
	_count_bar.custom_minimum_size.y = 6
	_count_bar.max_value = 1.0
	_count_bar.step = 0.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = DarkRelay.GOLD
	_count_bar.add_theme_stylebox_override("fill", fill)
	col.add_child(_count_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(row)
	_accept.text = "Accept"
	_accept.name = "RankedAccept"
	_accept.size_flags_stretch_ratio = 2.0
	DarkRelay.make_primary(_accept)
	_accept.pressed.connect(func() -> void:
		Audio.play_ui("ui_confirm")
		client.act("accept"))
	_decline.text = "Decline"
	_decline.name = "RankedDecline"
	_decline.tooltip_text = "Leaves the queue. You wait a few minutes before you can queue again."
	_decline.pressed.connect(func() -> void: client.act("leave"))
	_back.name = "RankedBack"
	_back.text = "Back To Menu"
	_back.pressed.connect(func() -> void:
		client.offer_dismissed = true
		_show_state())
	for b: Button in [_accept, _decline, _back]:
		# No keyboard focus: a key pressed in a match must not answer.
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = DarkRelay.H_LG
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
		row.add_child(b)


func _process(_delta: float) -> void:
	if _bar.visible or _found.visible or client.queue_state() != "idle" or _invite() != "":
		_show_state()


## Match Found covers the main menu: keys must not work what is under it.
func _unhandled_key_input(_event: InputEvent) -> void:
	if _found.visible and get_tree().current_scene is MainMenu:
		get_viewport().set_input_as_handled()


## Pixels a full-window menu screen leaves free at the top so the bar covers
## none of its buttons: 0 while the bar is hidden.
func menu_room() -> float:
	return TOP_MENU + _bar.size.y if _bar.visible else 0.0


## Who invited us to their party, "" if nobody did.
func _invite() -> String:
	return str(client.state.get("pair", {}).get("invite", "")) if client.queue_state() == "idle" and client.party().is_empty() else ""


func _show_state() -> void:
	var q := client.queue()
	var net: DedicatedServer = get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME)
	var online := net != null and net.is_client()
	var rejoin: bool = q.state == "ready"
	var stalled := client.offer_stalled()
	_found.visible = q.state in ["found", "starting"] and not (stalled and client.offer_dismissed)
	var invite := _invite()
	# The Ranked and Unranked screens show the queue and the party themselves.
	_bar.visible = not online and (not client.watching and (q.state == "queued" or invite != "") or rejoin)
	if _bar.visible:
		var selecting := get_tree().get_nodes_in_group("voyager_select").any(func(screen: CanvasLayer) -> bool: return screen.visible)
		var menu := get_tree().current_scene as MainMenu
		_bar.position.y = TOP_MENU + menu.top_room() if menu != null else TOP_MENU if selecting else TOP_MATCH
		_bar_text.text = bar_text(q, client.now()) if invite == "" else "%s Invites You To Their Party" % invite
		_bar_button.text = "Rejoin" if rejoin else "Leave Queue"
		if invite != "":
			_bar_button.text = "Join"
		_bar_decline.visible = invite != ""
	if not _found.visible:
		return
	_back.visible = stalled
	_pips.visible = not stalled
	if stalled:
		_found_title.text = "Match Status Unknown"
		_found_text.text = "The Account Service Didn't Answer. Still Checking…"
		_accept.hide()
		_decline.hide()
		_count_bar.hide()
		return
	var accepted: bool = q.get("accepted", false)
	var needed := int(q.get("needed", 10))
	var count := int(q.get("count", 0))
	var left := client.seconds_until(q.get("until", 0))
	var starting: bool = q.state == "starting"
	_found_title.text = "Match Starting" if starting else "Match Found"
	_found_text.text = "Everyone Is In. Setting Up The Server" if starting else "%d Of %d Accepted" % [count, needed]
	var bots := int(q.get("bots", 0))
	if bots > 0 and not starting:
		_found_text.text += "  ·  %d Bot%s" % [bots, "" if bots == 1 else "s"]
	_accept.visible = not starting
	_decline.visible = not starting and not accepted
	_accept.disabled = accepted
	_accept.text = "Accepted" if accepted else "Accept"
	_count_bar.visible = not starting
	_count_bar.max_value = maxf(_count_bar.max_value, left)
	_count_bar.value = left
	while _pips.get_child_count() < needed:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(28, 8)
		_pips.add_child(pip)
	for i in _pips.get_child_count():
		_pips.get_child(i).visible = i < needed
		_pips.get_child(i).color = DarkRelay.GOLD if starting or i < count else DarkRelay.HULL_EDGE


static func bar_text(q: Dictionary, now: float) -> String:
	var queue := str(q.get("mode", RankedMatch.RANKED)).capitalize()
	if q.state == "ready":
		return "Your %s Match Is Still Running" % queue
	var waited := now - float(q.get("since", now))
	var n := int(q.get("searching", 0))
	var text := "In %s Queue %s  ·  %d Player%s Searching" % [queue, RankedClient.clock(waited), n, "" if n == 1 else "s"]
	return text + "  ·  Play Vs Bots While You Wait" if waited >= LONG_WAIT else text
