class_name PatchNotesScreen
extends Control
## "Patch notes", opened from the main menu: every change to the game in one
## scrolling list, newest at the top. Fits 1280x720 and up.
##
## The notes are data, not code: data/patch_notes.json holds one entry per
## merged pull request on main (rebuild it with
## tools/patch_notes_from_git.py). A BETA client also has
## data/patch_notes_beta.json, one entry per BETA build, shown first under
## its own DEV heading. Only the DEV client (BuildChannel.is_dev) shows them. Each entry is
## {"pr": 128, "build": "e5b0a01", "date": "2026-11-29", "commit": "a617d67",
##  "title": "...", "notes": ["...", ...]}; every key but "title" is optional.
## A release can be split into sections: "group" (shown once, bold, when it
## changes, e.g. "New Voyagers") and "heading" (a bold line above the entry's
## bullets, e.g. "Umbra"), kept in written order by "order".
## Entries are sorted newest first by date, then by PR number. Pure
## presentation: nothing here touches a match. Back or Esc closes it.

signal closed

const MAIN_FILE := "res://data/patch_notes.json"
const BETA_FILE := "res://data/patch_notes_beta.json"
const WIDTH := 860
const MONTHS := ["January", "February", "March", "April", "May", "June", "July",
	"August", "September", "October", "November", "December"]
const COL_DIM := Color(0.7, 0.72, 0.78)
const COL_BETA := Color(1.0, 0.7, 0.42)

## The list's scroll box (tests scroll it).
var scroll: ScrollContainer
## The entries shown, in order: [{section: "beta" | "main", entry: Dictionary}].
var shown: Array = []
var _list: VBoxContainer
var _back: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	# Only the DEV client shows the DEV notes; the main client's own notes
	# already sum up what DEV brought to main.
	var beta := load_entries(BETA_FILE) if BuildChannel.is_dev() else []
	var main := load_entries(MAIN_FILE)
	if not beta.is_empty():
		_section("DEV BUILD: Nebula-Touched test client", COL_BETA)
		_add_entries(beta, "beta")
		_section("Main game", DarkRelay.UI_LINE)
	_add_entries(main, "main")
	if beta.is_empty() and main.is_empty():
		_list.add_child(DarkRelay.label("No patch notes in this build.", 18, COL_DIM))
	_back.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


## The entries in a patch notes file, newest first. A missing or broken file
## gives an empty list.
static func load_entries(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.get("entries") is Array:
		push_warning("Patch notes: can't read %s" % path)
		return []
	var out: Array = []
	for e in data["entries"]:
		if e is Dictionary and str(e.get("title", "")) != "":
			out.append(e)
	# sort_custom isn't stable, so ties fall back to each entry's place in
	# the file (newest are written at the top).
	var order: Array = range(out.size())
	order.sort_custom(func(i: int, j: int) -> bool:
		if newer(out[i], out[j]):
			return true
		if newer(out[j], out[i]):
			return false
		return i < j)
	var sorted: Array = []
	for i in order:
		sorted.append(out[i])
	return sorted


## Sort order for entries: newest date first, then highest PR number, then
## lowest "order" (sections of one release keep their written order).
static func newer(a: Dictionary, b: Dictionary) -> bool:
	var da := str(a.get("date", ""))
	var db := str(b.get("date", ""))
	if da != db:
		return da > db
	var pa := int(a.get("pr", 0))
	var pb := int(b.get("pr", 0))
	if pa != pb:
		return pa > pb
	# Same date and PR (a release's sections): keep their written order.
	return int(a.get("order", 0)) < int(b.get("order", 0))


## "2026-11-29" -> "November 29, 2026" (anything else comes back unchanged).
static func nice_date(date: String) -> String:
	var parts := date.split("-")
	if parts.size() != 3 or not parts[1].is_valid_int():
		return date
	var m := int(parts[1])
	if m < 1 or m > 12:
		return date
	return "%s %d, %s" % [MONTHS[m - 1], int(parts[2]), parts[0]]


# ------------------------------------------------------------- layout

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := DarkRelay.label("Patch notes", 26)
	title.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	header.add_child(title)
	var sub := DarkRelay.label("   Newest first. This build: %s" % BuildInfo.label(), 14, COL_DIM)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(sub)
	_back = Button.new()
	_back.text = "Back (Esc)"
	_back.custom_minimum_size = Vector2(120, 34)
	_back.add_theme_font_size_override("font_size", 16)
	_back.pressed.connect(close)
	header.add_child(_back)

	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	# Centered column, at most WIDTH wide.
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.custom_minimum_size = Vector2(WIDTH, 0)
	_list.add_theme_constant_override("separation", 8)
	center.add_child(_list)


func _section(text: String, col: Color) -> void:
	var l := DarkRelay.label(text.to_upper(), 20, col)
	if _list.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 14)
		_list.add_child(gap)
	_list.add_child(l)


func _add_entries(entries: Array, section: String) -> void:
	var day := ""
	var box: VBoxContainer
	for e in entries:
		var date := str(e.get("date", ""))
		if box == null or date != day:
			day = date
			if date != "":
				var d := DarkRelay.label(nice_date(date), 16, COL_DIM)
				_list.add_child(d)
			box = _add_day_panel(section)
		# A release's sections: a bold group line ("New Voyagers") when the
		# group changes, then a bold heading ("Umbra") above its bullets.
		var group := str(e.get("group", ""))
		if group != "" and group != str(box.get_meta("group", "")):
			box.set_meta("group", group)
			box.add_child(_bold(group.to_upper(), 16, DarkRelay.UI_LINE))
		if str(e.get("heading", "")) != "":
			box.add_child(_bold(str(e["heading"]), 15, Color(0.92, 0.94, 1.0)))
		var notes: Array = e.get("notes", [])
		for note in ([e["title"]] if notes.is_empty() else notes):
			var bullet := DarkRelay.label("•  " + str(note), 15, COL_DIM)
			bullet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(bullet)
		shown.append({"section": section, "entry": e})


## A bold label for a group or heading line.
func _bold(text: String, font_size: int, col: Color) -> Label:
	var l := DarkRelay.label(text, font_size, col)
	var fv := FontVariation.new()
	fv.base_font = l.get_theme_font("font")
	fv.variation_embolden = 0.9
	l.add_theme_font_override("font", fv)
	return l


func _add_day_panel(section: String) -> VBoxContainer:
	var p := PanelContainer.new()
	var accent := COL_BETA if section == "beta" else DarkRelay.UI_LINE
	var style := DarkRelay.panel_style(Color(accent, 0.45), 1, 8)
	style.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)

	if section == "beta":
		box.add_child(DarkRelay.label("DEV BUILD", 12, Color(accent, 0.85)))
	_list.add_child(p)
	return box
