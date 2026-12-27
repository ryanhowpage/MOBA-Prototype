class_name QueueScreen
extends Control
## A queue's page over the main menu: the Find Match column and the party box.
## RankedScreen and UnrankedScreen add their own columns around them. Shows
## what the account service answers (RankedClient); nothing is decided here.

signal closed

var client: RankedClient
var mode := RankedMatch.RANKED
var title := "Ranked"
## What the queue does, in two or three lines.
var how := ""
var party: PartyBox

var _margin: MarginContainer
var _subtitle: Label
var _body: HBoxContainer
var _status: Label
var _queue_button: Button
var _queue_text: Label
var _message: Label
var _busy := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if client == null:
		client = RankedClient.instance(get_tree())
	client.watching = true
	client.open_screen = ""
	client.note = ""
	client.changed.connect(_show_state)
	party = PartyBox.new(self)
	_build()
	resized.connect(_fit)
	# Wrapped text asks for a tall column until it knows its width, and a
	# control never shrinks back by itself.
	_margin.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_fit()
	_show_state()
	_queue_button.grab_focus.call_deferred()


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
	var back := button("Back", close)
	back.tooltip_text = "Back to the main menu (Esc). You stay in the queue."
	header.add_child(back)
	header.add_child(DarkRelay.title_label(title, DarkRelay.FS_TITLE + 4))
	_subtitle = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	header.add_child(_subtitle)
	_body = HBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", DarkRelay.SP_4)
	col.add_child(_body)
	_build_columns()


## Adds the columns to _body, _build_queue() among them.
func _build_columns() -> void:
	_body.add_child(_build_queue())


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


static func button(text: String, action: Callable) -> Button:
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


func _build_queue() -> Control:
	var col := _column(0)
	col.add_child(DarkRelay.title_label("5v5 On Relay Prime", DarkRelay.FS_TITLE))
	var about := DarkRelay.label(how, DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(about)
	col.add_child(_spring())
	_queue_text = DarkRelay.title_label("", DarkRelay.FS_DISPLAY)
	_queue_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_queue_text)
	_status = _centered(DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	col.add_child(_status)
	_queue_button = button("Find Match", _on_queue)
	_queue_button.name = "QueueButton"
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
	return col.get_parent()


# ------------------------------------------------------------- actions

## Runs one action at a time and shows its result.
func act(action: String, body := {}) -> void:
	if _busy:
		return
	_busy = true
	_show_state()
	await client.act(action, body)
	_busy = false
	if is_inside_tree():
		_show_state()


func is_busy() -> bool:
	return _busy


func _on_queue() -> void:
	match client.queue_state():
		"ready":
			client.join()
		"idle":
			act("queue", {"mode": mode})
		"queued":
			act("leave")


# --------------------------------------------------------------- state

func _process(_delta: float) -> void:
	# The queue clock and the waits count down between answers.
	_show_queue()


func _show_state() -> void:
	if not is_inside_tree():
		return
	party.show_state()
	_show_queue()


func _show_queue() -> void:
	var s := client.state
	var ready := client.available(mode)
	var q := client.queue()
	var idle: bool = q.state == "idle"
	var members := client.party()
	var follower: bool = not members.is_empty() and not s.pair.get("leader", true)
	match q.state:
		"queued":
			_queue_button.text = "Leave Queue"
		"ready":
			_queue_button.text = "Rejoin Match"
		_:
			_queue_button.text = "Find Match"
	var why := _why_closed() if ready and idle else ""
	_queue_button.disabled = _busy or q.state in ["found", "starting"] or idle and (not ready or why != "" or follower)
	_queue_text.text = RankedClient.clock(client.now() - float(q.get("since", client.now()))) if q.state == "queued" else ""
	_queue_text.visible = _queue_text.text != ""
	_message.text = client.note
	if q.state == "ready":
		_status.text = "Your match is still running. Your seat is yours until it ends."
	elif q.state == "queued":
		_status.text = _queued_text(int(q.get("searching", 0)))
	elif not ready:
		_status.text = "Asking The Account Service..." if AccountSession.signed_in() else "Sign in with Discord in the launcher to play %s." % mode
	elif why != "":
		_status.text = why
	elif follower:
		_status.text = "%s starts the queue for your party." % members[0]
	else:
		var searching := _searching()
		_status.text = "%d player%s in the queue right now." % [searching, "" if searching == 1 else "s"]


## The line under the clock while waiting. When we are in the other queue, it
## says so.
func _queued_text(n: int) -> String:
	if client.queue_mode() != mode:
		return "You are in the %s queue." % client.queue_mode()
	return "%d player%s searching. You can play vs bots or use the Practice Range while you wait." % [n, "" if n == 1 else "s"]


## The biggest party this queue takes.
func max_party() -> int:
	return 1


## What the party box says while nobody is in the party.
func party_hint() -> String:
	return ""


## Players waiting in this queue while we are not.
func _searching() -> int:
	return int(client.queue().get("searching", 0))


## Why this player can't queue right now, or "".
func _why_closed() -> String:
	return ""
