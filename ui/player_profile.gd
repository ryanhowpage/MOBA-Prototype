class_name PlayerProfileWindow
extends Control
## Another player's profile, over the main menu or a lobby: name, badge, title,
## banner and level on top, then their most played Voyagers and newest matches.
## Opened by Social.open_profile() from the friends list and from a lobby seat.
## The account service (tools/accounts/profiles.go) decides what it may show: a
## private profile has only the top. All text is in Title Case, like the main
## menu it opens on.

const SIZE := Vector2(1200, 700)
const HEAD := 216.0
const LOADING := "Loading…"

static var _by_name := {}

## {id, name}, or {name} from a lobby seat.
var who := {}
var profile := {}
var _window: PanelContainer
var _body: VBoxContainer
var _status: Label
var _more: Button
var _menu := PopupMenu.new()


## True for an answer this window can draw.
static func valid(data) -> bool:
	if not data is Dictionary or not data.get("id") is String or not data.get("name") is String or not data.get("badge") is Dictionary:
		return false
	if data.get("private", true):
		return true
	return ["badges", "played", "matches"].all(func(key: String) -> bool: return data.get(key) is Array) and data.get("mastery") is Dictionary


func _init(player := {}) -> void:
	who = player
	name = "PlayerProfileWindow"


func _ready() -> void:
	theme = DarkRelay.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Clicks beside the window close it (_gui_input).
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(DarkRelay.VOID, 0.8)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_window = PanelContainer.new()
	_window.mouse_filter = Control.MOUSE_FILTER_STOP
	_window.custom_minimum_size = SIZE
	var style := DarkRelay.window_style()
	style.bg_color.a = 1.0
	style.set_content_margin_all(DarkRelay.FRAME)
	_window.add_theme_stylebox_override("panel", style)
	# The banner follows the window's cut corners.
	_window.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(_window)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 0)
	_window.add_child(_body)
	add_child(_menu)
	_menu.id_pressed.connect(_on_menu)
	Social.changed.connect(_on_social)
	resized.connect(_fit)
	_fit()
	_draw_all()
	load_profile()


func _exit_tree() -> void:
	Social.changed.disconnect(_on_social)


## In the middle, smaller where the window has less room.
func _fit() -> void:
	var fit := clampf(minf(size.x / (SIZE.x + 40.0), size.y / (SIZE.y + 20.0)), 0.01, 1.0)
	_window.scale = Vector2.ONE * fit
	_window.size = SIZE
	_window.position = ((size - SIZE * fit) * 0.5).round()


func close() -> void:
	Audio.play_ui("ui_close")
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		close()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Enter never readies up in the lobby under it.
func _unhandled_key_input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func load_profile() -> void:
	_say(LOADING, DarkRelay.TEXT_2)
	var answer: Dictionary = await Social.fetch_profile(who)
	if not is_inside_tree():
		return
	if answer.why != "":
		_say(answer.why, DarkRelay.BAD)
		return
	profile = answer.profile
	who = {"id": profile.id, "name": profile.name}
	_draw_all()


func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.visible = text != ""
	_status.add_theme_color_override("font_color", color)


# -------------------------------------------------------------- drawing

func _draw_all() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_body.add_child(_head())
	_status = DarkRelay.label("", DarkRelay.FS_SUB)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.hide()
	if profile.is_empty() or profile.get("private", true):
		var middle := VBoxContainer.new()
		middle.alignment = BoxContainer.ALIGNMENT_CENTER
		middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
		middle.add_theme_constant_override("separation", DarkRelay.SP_3)
		_body.add_child(middle)
		if not profile.is_empty():
			var title := DarkRelay.title_label("This Profile Is Private", DarkRelay.FS_TITLE + 4)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			middle.add_child(title)
			_say("Only Their Name, Title, Badge, Banner And Level Show.", DarkRelay.TEXT_2)
		middle.add_child(_status)
		return
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_6)
	margin.add_theme_constant_override("margin_top", DarkRelay.SP_4)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(margin)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	margin.add_child(columns)
	var left := _column("Most Played Voyagers", profile.played.map(_played_row))
	left.custom_minimum_size.x = 400
	columns.add_child(left)
	var right := _column("Recent Matches", profile.matches.map(_match_row))
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	_body.add_child(_status)


## The banner with who they are, their badges and the buttons.
func _head() -> Control:
	var head := Control.new()
	head.custom_minimum_size.y = HEAD
	head.clip_contents = true
	var art := ProfileScreen._banner_art(HEAD)
	art.texture = Cosmetics.banner(str(profile.get("banner", "")))
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	head.add_child(art)
	# Dark on the left, so the words stay readable on any banner.
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(DarkRelay.VOID, 0.95))
	fade.gradient.set_color(1, Color(DarkRelay.VOID, 0.2))
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	head.add_child(shade)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_5)
	head.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = DarkRelay.SP_6
	row.offset_right = -DarkRelay.SP_6
	var worn: Dictionary = profile.get("badge", {})
	if BadgeIcon.known(str(worn.get("id", ""))):
		row.add_child(BadgeIcon.make(worn.id, 124))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", DarkRelay.SP_1)
	row.add_child(words)
	var title := DarkRelay.title_label(str(profile.get("name", who.get("name", ""))), 40)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(title)
	var worn_title := Cosmetics.item_name("title", str(profile.get("title", "")))
	if worn_title != "":
		words.add_child(DarkRelay.label(worn_title, DarkRelay.FS_SUB, DarkRelay.GOLD))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", DarkRelay.SP_3)
	words.add_child(line)
	# 0 for an account that shows none.
	var level := int(profile.get("level", 0))
	if level > 0:
		line.add_child(DarkRelay.title_label("Level %d" % level, DarkRelay.FS_TITLE, DarkRelay.UI_LINE))
	var badge_name := BadgeIcon.title(str(worn.get("id", "")), str(worn.get("note", "")))
	if badge_name != "":
		line.add_child(DarkRelay.label(badge_name, DarkRelay.FS_BODY, BadgeIcon.color(worn.id)))
	var badges: Array = profile.get("badges", []).filter(func(b) -> bool: return b is Dictionary and BadgeIcon.known(str(b.get("id", ""))))
	if not badges.is_empty():
		row.add_child(_badge_shelf(badges))

	var actions := HBoxContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override("separation", DarkRelay.SP_2)
	head.add_child(actions)
	if profile.get("friend", false) and Social.messages.available:
		var talk := Button.new()
		talk.text = "Message"
		talk.focus_mode = Control.FOCUS_NONE
		talk.custom_minimum_size.y = DarkRelay.H_MD
		DarkRelay.make_primary(talk)
		talk.pressed.connect(Social.open_chat.bind(profile.id))
		actions.add_child(talk)
	_more = _icon_button("…", "Add, Remove, Block Or Report")
	_more.visible = not profile.is_empty() and profile.id != AccountSession.account_id()
	_more.pressed.connect(_open_menu)
	actions.add_child(_more)
	var shut := _icon_button("", "Close (Esc)")
	shut.icon = DarkRelay.glyph_icon("close")
	shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shut.pressed.connect(close)
	actions.add_child(shut)
	actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, DarkRelay.SP_4)
	actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return head


func _icon_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = DarkRelay.ICON_BUTTON
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(DarkRelay.H_MD, DarkRelay.H_MD)
	b.tooltip_text = tip
	return b


func _badge_shelf(badges: Array) -> Control:
	var box := MarginContainer.new()
	box.size_flags_vertical = Control.SIZE_SHRINK_END
	box.add_theme_constant_override("margin_bottom", DarkRelay.SP_4)
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", DarkRelay.SP_2)
	box.add_child(shelf)
	for b: Dictionary in badges:
		var plate := _plate(DarkRelay.SP_1 + 2)
		plate.tooltip_text = BadgeIcon.title(b.id, str(b.get("note", "")))
		plate.add_child(BadgeIcon.make(b.id, 34))
		shelf.add_child(plate)
	return box


func _plate(pad: int) -> PanelContainer:
	var plate := PanelContainer.new()
	var style := DarkRelay.inset_style()
	style.set_content_margin_all(pad)
	plate.add_theme_stylebox_override("panel", style)
	return plate


func _column(title: String, rows: Array) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2 - 2)
	col.add_child(DarkRelay.title_label(title, DarkRelay.FS_TITLE))
	for row: Control in rows:
		col.add_child(row)
	if rows.is_empty():
		col.add_child(DarkRelay.label("No Online Matches Yet.", DarkRelay.FS_BODY, DarkRelay.TEXT_2))
	return col


func _face(d: ChampionData, side: float) -> TextureRect:
	var face := TextureRect.new()
	face.texture = AbilityIcons.portrait(d) if d != null else null
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.custom_minimum_size = Vector2(side, side)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return face


## The Voyager with this name, or null for one this build doesn't have.
static func voyager_named(voyager: String) -> ChampionData:
	if _by_name.is_empty():
		for d: ChampionData in ChampionSelect.find_champions():
			_by_name[d.display_name] = d
	return _by_name.get(voyager)


func _played_row(entry: Dictionary) -> Control:
	var plate := _plate(DarkRelay.SP_2)
	plate.custom_minimum_size.y = 72
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	plate.add_child(row)
	var d := voyager_named(entry.voyager)
	row.add_child(_face(d, 54))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	words.add_child(_bold(entry.voyager, DarkRelay.SIGNAL))
	var n := int(entry.matches)
	words.add_child(DarkRelay.label("%d %s" % [n, "Match" if n == 1 else "Matches"], DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	var rank := int(profile.mastery.get(AccountProgress.voyager_id(d), 0)) if d != null else 0
	if rank > 0:
		var top := int(profile.get("mastery_ranks", 5))
		var side := VBoxContainer.new()
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_theme_constant_override("separation", DarkRelay.SP_1)
		var line := DarkRelay.label("Mastery %d" % rank, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		side.add_child(line)
		side.add_child(MasteryPips.make(rank, top))
		row.add_child(side)
	return plate


func _bold(text: String, color: Color) -> Label:
	var l := DarkRelay.label(text, DarkRelay.FS_BODY, color)
	l.add_theme_font_override("font", DarkRelay.ui_font(650))
	return l


func _match_row(m: Dictionary) -> Control:
	var plate := _plate(DarkRelay.SP_1)
	plate.custom_minimum_size.y = 52
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	plate.add_child(row)
	var tone := MatchHistory.result_color(m)
	var edge := ColorRect.new()
	edge.color = tone
	edge.custom_minimum_size.x = 3
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(edge)
	var d := MatchHistory.voyager(str(m.get("champion", "")))
	var face := _face(d if d != null else voyager_named(str(m.get("voyager", ""))), 40)
	row.add_child(face)
	plate.tooltip_text = str(m.get("voyager", ""))
	var result := HBoxContainer.new()
	result.custom_minimum_size.x = 140
	result.add_theme_constant_override("separation", DarkRelay.SP_2)
	result.add_child(_bold(MatchHistory.result_text(m), tone))
	var award := "MVP" if m.get("mvp", false) else "ACE" if m.get("ace", false) else ""
	if award != "":
		var tag := _bold(award, PostGameScreen.COL_GOLD if award == "MVP" else PostGameScreen.COL_ACE)
		tag.add_theme_font_size_override("font_size", DarkRelay.FS_MICRO)
		result.add_child(tag)
	row.add_child(result)
	var score := _bold("%d / %d / %d" % [m.kills, m.deaths, m.assists], DarkRelay.SIGNAL)
	score.custom_minimum_size.x = 110
	row.add_child(score)
	var mode := DarkRelay.label(MatchHistory.mode_text(m), DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mode)
	var seconds := int(m.get("duration_seconds", 0))
	row.add_child(DarkRelay.label("%d:%02d" % [seconds / 60, seconds % 60], DarkRelay.FS_BODY, DarkRelay.TEXT_2))
	var ago := DarkRelay.label(Social.title_case(MatchHistory.ago(float(m.get("finished_at", 0)), true)), DarkRelay.FS_BODY, DarkRelay.TEXT_3)
	ago.custom_minimum_size.x = 100
	ago.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(ago)
	return plate


# -------------------------------------------------------------- actions

func _has(list: Array) -> bool:
	return list.any(func(p: Dictionary) -> bool: return p.id == profile.id)


func _open_menu() -> void:
	_menu.clear()
	if _has(Social.friends):
		_menu.add_item("Remove Friend", 0)
	elif not _has(Social.blocked):
		_menu.add_item("Request Sent" if _has(Social.outgoing) else "Add Friend", 1)
		_menu.set_item_disabled(0, _has(Social.outgoing))
	if _has(Social.blocked):
		_menu.add_item("Unblock Player", 2)
	else:
		_menu.add_item("Block Player", 3)
	_menu.add_item("Report Player", 4)
	_menu.reset_size()
	var at := _more.get_screen_position() + Vector2(_more.size.x * _window.scale.x - _menu.size.x, _more.size.y * _window.scale.y + 2.0)
	_menu.popup(Rect2i(at, Vector2i.ZERO))


func _on_menu(id: int) -> void:
	if id == 4:
		Social.open_report({"id": profile.id, "name": profile.name, "messages": Social.messages.shared_with(profile.id)})
		return
	Audio.play_ui("ui_click")
	var why: String = await Social.act(["remove", "request", "unblock", "block"][id], {"id": profile.id})
	if is_inside_tree() and why != "":
		_flash(why)


## What went wrong with a menu action, for a moment beside the button.
func _flash(text: String) -> void:
	var note := DarkRelay.label(text, DarkRelay.FS_BODY, DarkRelay.BAD)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var actions := _more.get_parent()
	actions.add_child(note)
	actions.move_child(note, 0)
	note.create_tween().tween_callback(note.queue_free).set_delay(5.0)


## Becoming friends, or no longer being friends, can open or close a profile.
func _on_social() -> void:
	if not profile.is_empty() and _has(Social.friends) != bool(profile.get("friend", false)):
		profile.friend = _has(Social.friends)
		load_profile()


## Small diamonds: gold for each mastery rank reached.
class MasteryPips:
	extends Control

	const STEP := 15.0
	var rank := 0
	var top := 5

	static func make(reached: int, ranks: int) -> MasteryPips:
		var pips := MasteryPips.new()
		pips.rank = reached
		pips.top = ranks
		pips.custom_minimum_size = Vector2(STEP * ranks, 12)
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return pips

	func _draw() -> void:
		for i in top:
			var c := Vector2(STEP * (i + 0.5), size.y * 0.5)
			var points := PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)])
			draw_colored_polygon(points, DarkRelay.GOLD if i < rank else DarkRelay.HULL_EDGE)
