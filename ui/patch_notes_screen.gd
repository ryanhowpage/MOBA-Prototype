class_name PatchNotesScreen
extends Control
## "Patch notes", opened from the main menu: every change to the game in one
## scrolling list, newest at the top. Fits 1280x720 and up.
##
## Main and DEV keep their own histories. Each date has one collapsible card;
## its note labels are built the first time the card opens.

signal closed

const MAIN_FILE := "res://data/patch_notes.json"
const BETA_FILE := "res://data/patch_notes_beta.json"
const WIDTH := 860
const MAX_WIDTH := 1100
const NAV_WIDTH := 230
const MONTHS := ["January", "February", "March", "April", "May", "June", "July",
	"August", "September", "October", "November", "December"]
const COL_DIM := Color(0.7, 0.72, 0.78)
const COL_BETA := Color(1.0, 0.7, 0.42)

## The list's scroll box (tests scroll it).
var scroll: ScrollContainer
## Cards in display order, with the source entries and controls for each day.
var shown: Array = []
var _subjects := {}
var _names_by_prefix := {}
var _pr_marker := RegEx.new()
var _list: VBoxContainer
## Left column: one button per day, newest first; a click opens that day
## and scrolls to it.
var _nav: VBoxContainer
var _back: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_pr_marker.compile(r"(?i)\s*\((?:PR\s*)?#\d+\)|\b(?:through|PR)\s+#\d+")
	_build()
	# Only the DEV client shows the DEV notes; the main client's own notes
	# already sum up what DEV brought to main.
	var beta := load_entries(BETA_FILE).filter(_has_dev_notes) if BuildChannel.is_dev() else []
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


## A day card's title: "Patch 0.15 · December 14, 2026" when the day's notes carry a patch
## number (LIVE notes; see docs/ops/patch-numbers.md), else just the date.
static func day_title(date: String, entries: Array) -> String:
	var when := nice_date(date) if date != "" else "Undated Changes"
	for entry in entries:
		var patch := str((entry as Dictionary).get("patch", "")).strip_edges()
		if patch != "":
			return "Patch %s · %s" % [patch, when]
	return when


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
	var title := DarkRelay.label("Patch Notes", 26)
	title.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	header.add_child(title)
	var sub := DarkRelay.label("   Newest first. This build: %s" % BuildInfo.player_label(), 14, COL_DIM)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(sub)
	_back = Button.new()
	_back.text = "Back (Esc)"
	_back.custom_minimum_size = Vector2(120, 34)
	_back.add_theme_font_size_override("font_size", 16)
	_back.pressed.connect(close)
	header.add_child(_back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root.add_child(body)
	var nav_scroll := ScrollContainer.new()
	nav_scroll.name = "Days"
	nav_scroll.custom_minimum_size = Vector2(NAV_WIDTH, 0)
	nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(nav_scroll)
	_nav = VBoxContainer.new()
	_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nav.add_theme_constant_override("separation", 4)
	nav_scroll.add_child(_nav)

	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	# Centered column, at least WIDTH and at most MAX_WIDTH wide.
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.custom_minimum_size = Vector2(WIDTH, 0)
	scroll.resized.connect(func() -> void:
		_list.custom_minimum_size.x = clampf(scroll.size.x - 24.0, minf(WIDTH, scroll.size.x - 24.0), MAX_WIDTH))
	_list.add_theme_constant_override("separation", 8)
	center.add_child(_list)


func _section(text: String, col: Color) -> void:
	var tag := DarkRelay.label(text.to_upper(), 13, col)
	if _nav.get_child_count() > 0:
		tag.custom_minimum_size.y = 26
		tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_nav.add_child(tag)
	var l := DarkRelay.label(text.to_upper(), 20, col)
	if _list.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 14)
		_list.add_child(gap)
	_list.add_child(l)


func _add_entries(entries: Array, section: String) -> void:
	var days := {}
	for entry in entries:
		var date := str(entry.get("date", ""))
		if not days.has(date):
			days[date] = []
		days[date].append(entry)
	for date in days:
		var box := _add_day_panel(section)
		var header := Button.new()
		header.toggle_mode = true
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT
		header.text = day_title(date, days[date])
		header.custom_minimum_size.y = 36
		box.add_child(header)
		var body := VBoxContainer.new()
		box.add_child(body)
		body.hide()
		var card := {"section": section, "date": date, "entries": days[date], "header": header, "body": body}
		header.toggled.connect(_toggle_day.bind(card))
		shown.append(card)
		var jump := Button.new()
		jump.text = day_title(date, days[date])
		jump.alignment = HORIZONTAL_ALIGNMENT_LEFT
		jump.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		jump.tooltip_text = jump.text
		jump.add_theme_font_size_override("font_size", 14)
		jump.pressed.connect(_jump_to.bind(card))
		_nav.add_child(jump)
		if shown.size() == 1:
			header.button_pressed = true


## Opens a day from the left column and scrolls its card to the top.
func _jump_to(card: Dictionary) -> void:
	var header: Button = card.header
	header.button_pressed = true
	await get_tree().process_frame
	if is_instance_valid(header):
		var panel := header.get_parent().get_parent() as Control
		scroll.scroll_vertical = int(panel.position.y)


func _toggle_day(open: bool, card: Dictionary) -> void:
	var body: VBoxContainer = card.body
	if open and not body.has_meta("built"):
		body.set_meta("built", true)
		var sections := _day_sections(card.entries, card.section == "beta")
		for group in ["New", "Voyagers", "Items", "Systems"]:
			var headings: Dictionary = sections[group]
			if headings.is_empty():
				continue
			body.add_child(_bold(group, 17, DarkRelay.UI_LINE))
			var ordered := headings.keys()
			if ordered.has(""):
				ordered.erase("")
				ordered.push_front("")
			for heading in ordered:
				if heading != "":
					body.add_child(_bold(heading, 15, Color(0.92, 0.94, 1.0)))
				for note in headings[heading]:
					var bullet := DarkRelay.label("•  " + note, 15, COL_DIM)
					bullet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					body.add_child(bullet)
	body.visible = open


func _clean_note(raw: Variant) -> String:
	return _pr_marker.sub(str(raw), "", true).strip_edges().replace("  ", " ").replace(" :", ":")


func _has_dev_notes(entry: Dictionary) -> bool:
	for raw in entry.get("notes", []):
		if not _clean_note(raw).is_empty():
			return true
	return false


## Structured release headings win. For older per-build notes only use an
## identifiable subject at the beginning of the line or a single-subject title.
func _day_sections(entries: Array, dev: bool) -> Dictionary:
	var sections := {"New": {}, "Voyagers": {}, "Items": {}, "Systems": {}}
	var seen := {}
	for entry in entries:
		var group := str(entry.get("group", ""))
		var heading := str(entry.get("heading", ""))
		var title := str(entry.get("title", ""))
		var notes: Array = entry.get("notes", [])
		if notes.is_empty() and not dev:
			notes = [title]
		for raw in notes:
			var note := _clean_note(raw)
			if note.is_empty() or seen.has(note):
				continue
			seen[note] = true
			var section := "New" if group.begins_with("New") else group
			var subject := heading
			if group.is_empty():
				subject = _legacy_subject(note)
				if subject.is_empty() and not title.contains(",") and not title.contains(" and "):
					subject = _legacy_subject(title)
				section = _subjects.get(subject, "Systems")
				if note.to_lower().begins_with("new voyager:") or note.to_lower().begins_with("new item:") or note.to_lower().begins_with("new mechanic:"):
					section = "New"
			if not sections.has(section):
				section = "Systems"
			if not sections[section].has(subject):
				sections[section][subject] = []
			sections[section][subject].append(note)
	return sections


func _legacy_subject(line: String) -> String:
	if _subjects.is_empty():
		for data in ChampionSelect.find_champions():
			_subjects[data.display_name] = "Voyagers"
		for item in Shop.all_items():
			_subjects[item.display_name] = "Items"
		for name: String in _subjects:
			var first := name.left(1).to_lower()
			if not _names_by_prefix.has(first):
				_names_by_prefix[first] = []
			_names_by_prefix[first].append(name)
	var lower := line.to_lower()
	var found := ""
	for subject: String in _names_by_prefix.get(lower.left(1), []):
		if subject.length() <= found.length() or not lower.begins_with(subject.to_lower()):
			continue
		if lower.substr(subject.length(), 1) in ["", " ", ":", "'", "’", ","]:
			found = subject
	return found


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

	_list.add_child(p)
	return box
