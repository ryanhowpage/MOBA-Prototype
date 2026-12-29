class_name FriendToast
extends PanelContainer
## The pop-up for a lobby or captain draft invite (Join), a friend request
## (Accept) or a friend's message (Reply), at the right edge of whatever screen
## is up. It leaves by itself; what it was about stays in the friends panel. Made by core/social.gd.

const SECONDS := {"invite": 25.0, "draft": 25.0, "request": 10.0, "message": 10.0}
const WIDTH := 340.0
## From the top: clear of the menu's profile chip and the match's score.
const TOP := 150.0

var kind := ""
var who := {}
var _left := 0.0
var _line: Label


func _init(toast_kind := "", person := {}) -> void:
	kind = toast_kind
	who = person
	_left = SECONDS.get(kind, 10.0)
	name = "FriendToast"


func _ready() -> void:
	theme = DarkRelay.ui_theme()
	custom_minimum_size.x = WIDTH
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, DarkRelay.SP_4)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_top = TOP
	var style := DarkRelay.window_style()
	style.border_color = DarkRelay.UI_LINE if kind in ["request", "message"] else DarkRelay.GOOD
	style.set_content_margin_all(DarkRelay.SP_3)
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(top)
	top.add_child(FriendFace.make(who))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	top.add_child(words)
	var title := DarkRelay.label(who.name, DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(title)
	var line := "Wants To Be Friends"
	if kind == "draft":
		line = "Invites You To A Captain Draft"
	elif kind == "invite":
		line = "Invites You To %s" % Social.game_name(who)
	elif kind == "message":
		line = who.text
	_line = DarkRelay.label(line, DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.max_lines_visible = 3
	_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	words.add_child(_line)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(buttons)
	var invite := kind in ["invite", "draft"]
	var yes := _button({"message": "Reply", "request": "Accept"}.get(kind, "Join"), _on_yes)
	DarkRelay.make_primary(yes)
	buttons.add_child(yes)
	buttons.add_child(_button({"request": "Later"}.get(kind, "Dismiss"), _on_no))
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = DarkRelay.H_MD
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Never takes the keys from the game under it.
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b


func _process(delta: float) -> void:
	# Reading it holds it.
	if get_global_rect().has_point(get_global_mouse_position()):
		return
	_left -= delta
	if _left <= 0.0:
		queue_free()


func _on_yes() -> void:
	Audio.play_ui("ui_click")
	var why := ""
	match kind:
		"invite":
			why = Social.join(who)
		"draft":
			why = Social.join_draft(who)
		"message":
			Social.open_chat(who.id)
		_:
			why = await Social.act("accept", {"id": who.id})
	if not is_inside_tree():
		return
	if why == "":
		queue_free()
	else:
		_line.text = why
		_line.add_theme_color_override("font_color", DarkRelay.BAD)
		_left = 8.0


func _on_no() -> void:
	if kind == "invite":
		Social.act("dismiss", {"id": who.id})
	elif kind == "draft":
		Social.dismiss_draft(who)
	queue_free()
