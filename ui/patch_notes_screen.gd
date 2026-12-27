class_name PatchNotesScreen
extends Control
## "Patch notes", opened from the main menu, laid out like the Voyagers screen.
## Fits 1280x720 and up.
##
## Left rail: one card per day, newest first (DEV days, then main), with the
## patch number, date and how many changes it has; Up / Down steps through them.
## Right: the open day. A hero banner shows the splash art of the first Voyager
## it changes, the patch and date, counts per section and the portraits of every
## Voyager it touches; under it the notes grouped New, Voyagers, Items and
## Systems, each Voyager and item with its portrait or icon. A day's notes are
## built the first time it opens; one day is open at a time.

signal closed

const MAIN_FILE := "res://data/patch_notes.json"
const BETA_FILE := "res://data/patch_notes_beta.json"
const MAX_WIDTH := 1100
const NAV_WIDTH := 340
const HERO_H := 236.0
const SUBJECT_ICON := 40.0
const HERO_FACES := 14
const FACE := 36.0
const FACE_GAP := 4
const MONTHS := ["January", "February", "March", "April", "May", "June", "July",
	"August", "September", "October", "November", "December"]
const COL_DIM := DarkRelay.TEXT_2
const COL_BETA := Color(1.0, 0.7, 0.42)

## The open day's scroll box (tests scroll it).
var scroll: ScrollContainer
## Days in display order: {section, date, entries, title, header (its rail
## card, a toggle Button), body (its notes, built on first open)}.
var shown: Array = []
var _subjects := {}
var _names_by_prefix := {}
var _pr_marker := RegEx.new()
## "Lead-in: rest of the note" with a lead of at most five words.
var _lead := RegEx.new()
var _list: VBoxContainer
## Left rail: one card per day, newest first; a click opens that day.
var _nav: VBoxContainer
var _nav_scroll: ScrollContainer
var _back: Button
var _voyager_by_name := {}
var _item_by_name := {}
var _open_card = null
# Hero banner parts.
var _splash: TextureRect
var _hero_kicker: Label
var _hero_title: Label
var _hero_sub: Label
var _hero_counts: HFlowContainer
var _hero_faces: HBoxContainer
var _featured_faces: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_pr_marker.compile(r"(?i)\s*\((?:PR\s*)?#\d+\)|\b(?:through|PR)\s+#\d+")
	_lead.compile(r"^([A-Z0-9][^:.!?]{0,40}?(?: [^ :.!?]+){0,4}): (.+)$")
	_build()
	# Only the DEV client shows the DEV notes; the main client's own notes
	# already sum up what DEV brought to main.
	var beta := load_entries(BETA_FILE).filter(_has_dev_notes) if BuildChannel.is_dev() else []
	var main := load_entries(MAIN_FILE)
	if not beta.is_empty():
		_section("DEV BUILD", COL_BETA)
		_add_entries(beta, "beta")
		_section("Main game", DarkRelay.UI_LINE)
	_add_entries(main, "main")
	if beta.is_empty() and main.is_empty():
		_list.add_child(DarkRelay.label("No patch notes in this build.", DarkRelay.FS_SUB, COL_DIM))
		_hero_title.text = "Patch Notes"
	# The menu behind stays focusable: drop its focus so arrow keys and Enter
	# never move to or press a hidden menu button.
	get_viewport().gui_release_focus.call_deferred()


## Handled before GUI focus navigation, so Up / Down change the day and Esc
## closes even while a menu button behind this screen had focus.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		step_day(1 if event.is_action_pressed("ui_down") else -1)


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
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_5)
	add_child(margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", DarkRelay.SP_4)
	margin.add_child(body)
	_build_rail(body)
	_build_reader(body)


func _build_rail(parent: Control) -> void:
	var rail := PanelContainer.new()
	rail.name = "Rail"
	var rs := DarkRelay.window_style()
	rs.set_content_margin_all(DarkRelay.SP_4)
	rail.add_theme_stylebox_override("panel", rs)
	rail.custom_minimum_size.x = NAV_WIDTH
	parent.add_child(rail)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	rail.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	_back = Button.new()
	_back.text = "Back"
	_back.tooltip_text = "Back to the menu (Esc)"
	_back.custom_minimum_size = Vector2(86, DarkRelay.H_MD)
	_back.focus_mode = Control.FOCUS_NONE
	_back.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	_back.pressed.connect(close)
	head.add_child(_back)
	var title := DarkRelay.title_label("Patch Notes", DarkRelay.FS_DISPLAY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var build := DarkRelay.label("This build: %s" % BuildInfo.player_label(), DarkRelay.FS_SMALL, COL_DIM)
	build.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(build)
	col.add_child(DarkRelay.label("Up / Down to change day", DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	_nav_scroll = ScrollContainer.new()
	_nav_scroll.name = "Days"
	_nav_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_nav_scroll)
	_nav = VBoxContainer.new()
	_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nav.add_theme_constant_override("separation", DarkRelay.SP_2)
	_nav_scroll.add_child(_nav)


func _build_reader(parent: Control) -> void:
	var panel := PanelContainer.new()
	panel.name = "Reader"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ps := DarkRelay.window_style()
	ps.set_content_margin_all(0)
	panel.add_theme_stylebox_override("panel", ps)
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	panel.add_child(col)

	# Hero banner: the featured Voyager's splash art under two dark fades, the
	# day's identity bottom-left and the faces of every Voyager it changes.
	var hero := Control.new()
	hero.name = "Hero"
	hero.clip_contents = true
	hero.custom_minimum_size.y = HERO_H
	col.add_child(hero)
	_splash = TextureRect.new()
	_splash.name = "Splash"
	_splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash.self_modulate = Color(0.6, 0.6, 0.66)
	hero.add_child(_splash)
	hero.add_child(_fade(Vector2(0, 0), Vector2(1, 0), [0.0, 0.45, 0.85], [0.97, 0.75, 0.2]))
	hero.add_child(_fade(Vector2(0, 1), Vector2(0, 0), [0.0, 0.45], [1.0, 0.0]))
	var ident := VBoxContainer.new()
	ident.name = "Identity"
	ident.add_theme_constant_override("separation", DarkRelay.SP_1)
	ident.anchor_top = 1.0
	ident.anchor_bottom = 1.0
	ident.anchor_right = 1.0
	ident.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ident.offset_left = DarkRelay.SP_6
	ident.offset_right = -DarkRelay.SP_6
	ident.offset_bottom = -DarkRelay.SP_4
	ident.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(ident)
	_hero_kicker = DarkRelay.caps_label("", DarkRelay.UI_LINE)
	ident.add_child(_hero_kicker)
	_hero_title = DarkRelay.title_label("", 48, DarkRelay.SIGNAL)
	_hero_title.add_theme_font_override("font", DarkRelay.display_font(true))
	_hero_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ident.add_child(_hero_title)
	_hero_sub = DarkRelay.label("", DarkRelay.FS_BODY, COL_DIM)
	_hero_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_sub.max_lines_visible = 2
	_hero_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ident.add_child(_hero_sub)
	# Allow counts to wrap above the changed Voyagers' faces (capped to
	# what fits the banner's width, then "+N").
	_hero_counts = HFlowContainer.new()
	_hero_counts.add_theme_constant_override("h_separation", 6)
	ident.add_child(_hero_counts)
	_hero_faces = HBoxContainer.new()
	_hero_faces.name = "Faces"
	_hero_faces.add_theme_constant_override("separation", FACE_GAP)
	ident.add_child(_hero_faces)
	hero.resized.connect(_fill_faces)

	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_6)
	pad.add_theme_constant_override("margin_top", DarkRelay.SP_4)
	pad.add_theme_constant_override("margin_bottom", DarkRelay.SP_5)
	scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 0)
	pad.add_child(_list)


func _fade(from: Vector2, to: Vector2, offsets: Array, alphas: Array) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	var cols := PackedColorArray()
	for a in alphas:
		cols.append(Color(DarkRelay.VOID, a))
	g.colors = cols
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = from
	gt.fill_to = to
	gt.width = 64
	gt.height = 64
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A section label in the rail ("DEV BUILD", "MAIN GAME").
func _section(text: String, col: Color) -> void:
	var tag := DarkRelay.caps_label(text, col)
	if _nav.get_child_count() > 0:
		tag.custom_minimum_size.y = 26
		tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_nav.add_child(tag)


func _add_entries(entries: Array, section: String) -> void:
	var days := {}
	for entry in entries:
		var date := str(entry.get("date", ""))
		if not days.has(date):
			days[date] = []
		days[date].append(entry)
	for date in days:
		var title := day_title(date, days[date])
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", DarkRelay.SP_1)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.hide()
		_list.add_child(body)
		var card := {"section": section, "date": date, "entries": days[date], "title": title, "body": body}
		card.header = _day_card(card)
		card.header.toggled.connect(_toggle_day.bind(card))
		_nav.add_child(card.header)
		shown.append(card)
		if shown.size() == 1:
			card.header.button_pressed = true


## A rail card for one day: patch number (or date) big, then date, channel and
## how many changes it lists.
func _day_card(card: Dictionary) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = card.title
	b.custom_minimum_size.y = 58
	var accent := COL_BETA if card.section == "beta" else DarkRelay.UI_LINE
	var off := _card_box(DarkRelay.INSET, DarkRelay.HULL_EDGE, accent)
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", _card_box(DarkRelay.BUTTON_HOVER, Color(accent, 0.5), accent))
	var on := _card_box(Color(DarkRelay.GOLD, 0.1), DarkRelay.GOLD, DarkRelay.GOLD)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 14
	col.offset_right = -10
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(col)
	var patch := _patch_of(card.entries)
	var big := DarkRelay.title_label(("Patch " + patch) if patch != "" else nice_date(card.date), DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(big)
	var n := _change_count(card.entries, card.section == "beta")
	var line := "%s%s · %d change%s" % [(nice_date(card.date) + " · ") if patch != "" else "", "DEV" if card.section == "beta" else "Main", n, "" if n == 1 else "s"]
	var small := DarkRelay.label(line, DarkRelay.FS_SMALL, COL_DIM)
	small.clip_text = true
	small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(small)
	return b


## A rail card style; `accent` colors the thicker left edge (DEV orange,
## main cyan, gold when selected).
func _card_box(fill: Color, border: Color, accent: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border.lerp(accent, 0.35)
	box.set_border_width_all(1)
	box.border_width_left = 3
	box.set_corner_radius_all(DarkRelay.R_CTL)
	box.corner_detail = 1
	return box


static func _patch_of(entries: Array) -> String:
	for entry in entries:
		var patch := str((entry as Dictionary).get("patch", "")).strip_edges()
		if patch != "":
			return patch
	return ""


func _change_count(entries: Array, dev: bool) -> int:
	var n := 0
	for group in _day_sections(entries, dev).values():
		for notes in group.values():
			n += notes.size()
	return n


## Opens the day `step` cards below (or above, negative) the open one.
func step_day(step: int) -> void:
	if shown.is_empty():
		return
	var i := shown.find(_open_card)
	i = clampi(i + step if i >= 0 else 0, 0, shown.size() - 1)
	_jump_to(shown[i])


## Opens a day from the rail and scrolls the notes and rail to it.
func _jump_to(card: Dictionary) -> void:
	var header: Button = card.header
	header.button_pressed = true
	await get_tree().process_frame
	if is_instance_valid(header):
		_nav_scroll.ensure_control_visible(header)


func _toggle_day(open: bool, card: Dictionary) -> void:
	var body: VBoxContainer = card.body
	if open and not body.has_meta("built"):
		body.set_meta("built", true)
		_build_day(body, card.entries, card.section == "beta")
	body.visible = open
	if not open:
		if _open_card == card:
			_open_card = null
		return
	# One day open at a time.
	for other in shown:
		if other != card and other.header.button_pressed:
			other.header.set_pressed_no_signal(false)
			other.body.visible = false
	_open_card = card
	if card.has("header"):
		_show_hero(card)
	if scroll != null:
		scroll.scroll_vertical = 0


## The notes of one day, grouped New, Voyagers, Items, Systems; each Voyager or
## item heading shows its portrait or icon next to its notes.
func _build_day(body: VBoxContainer, entries: Array, dev: bool) -> void:
	var sections := _day_sections(entries, dev)
	for group in ["New", "Voyagers", "Items", "Systems"]:
		var headings: Dictionary = sections[group]
		if headings.is_empty():
			continue
		var gap := Control.new()
		gap.custom_minimum_size.y = DarkRelay.SP_3 if body.get_child_count() > 0 else 0
		body.add_child(gap)
		var g := _bold(group, DarkRelay.FS_SUB, DarkRelay.UI_LINE)
		g.set_meta("pn_heading", true)
		body.add_child(g)
		var rule := ColorRect.new()
		rule.color = Color(DarkRelay.UI_LINE, 0.25)
		rule.custom_minimum_size.y = 1
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(rule)
		var ordered := headings.keys()
		if ordered.has(""):
			ordered.erase("")
			ordered.push_front("")
		for heading in ordered:
			body.add_child(_subject_block(heading, headings[heading]))


## One heading's notes: a row with its portrait or icon, name and bullets.
## Notes with no heading are plain bullets.
func _subject_block(heading: String, notes: Array) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", DarkRelay.SP_2)
	pad.add_child(row)
	var icon := _subject_icon(heading)
	if heading != "":
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", DarkRelay.inset_style(DarkRelay.R_CHIP))
		frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(AbilityIcons.rect(icon, SUBJECT_ICON))
		# Headings without a picture keep the column so names line up.
		if icon == null:
			frame.modulate.a = 0.0
		row.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_1 + 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	if heading != "":
		var h := _bold(heading, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
		h.set_meta("pn_heading", true)
		col.add_child(h)
	for note in notes:
		col.add_child(_bullet(note))
	return pad


## One note as a bullet. A short lead-in before a colon ("Map atmosphere: ...")
## is drawn bold, so long DEV days scan like headed lists.
func _bullet(note: String) -> Control:
	var m := _lead.search(note)
	if m == null:
		var plain := DarkRelay.label("•  " + note, DarkRelay.FS_BODY, COL_DIM)
		plain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return plain
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_theme_font_override("normal_font", DarkRelay.ui_font())
	r.add_theme_font_override("bold_font", DarkRelay.ui_font(700))
	r.add_theme_font_size_override("normal_font_size", DarkRelay.FS_BODY)
	r.add_theme_font_size_override("bold_font_size", DarkRelay.FS_BODY)
	r.add_theme_color_override("default_color", COL_DIM)
	var esc := func(t: String) -> String: return t.replace("[", "[lb]")
	r.text = "•  [b][color=#%s]%s:[/color][/b] %s" % [DarkRelay.SIGNAL.to_html(false), esc.call(m.get_string(1)), esc.call(m.get_string(2))]
	return r


## The portrait of the Voyager or the icon of the item `heading` names, or null.
func _subject_icon(heading: String) -> Texture2D:
	if heading == "":
		return null
	_index_subjects()
	if _voyager_by_name.has(heading):
		return AbilityIcons.portrait(_voyager_by_name[heading])
	if _item_by_name.has(heading):
		return (_item_by_name[heading] as ItemData).icon
	return null


func _index_subjects() -> void:
	if not _voyager_by_name.is_empty():
		return
	for d in ChampionSelect.find_champions():
		_voyager_by_name[d.display_name] = d
		# Older release notes still use the original headings.
		if d.resource_path == "res://data/drone_druid.tres":
			_voyager_by_name["The Drone Druid"] = d
			_voyager_by_name["Drone Druid"] = d
	for it in Shop.all_items():
		_item_by_name[it.display_name] = it


## Fills the hero banner for `card`: splash of the first Voyager it changes,
## kicker (channel), patch or date, the day's title line, counts and faces.
func _show_hero(card: Dictionary) -> void:
	_index_subjects()
	var sections := _day_sections(card.entries, card.section == "beta")
	var faces: Array = []
	for group in ["New", "Voyagers"]:
		for heading in sections[group]:
			if _voyager_by_name.has(heading) and not faces.has(_voyager_by_name[heading]):
				faces.append(_voyager_by_name[heading])
	var featured: ChampionData = faces[0] if not faces.is_empty() else _first_named(sections)
	_splash.texture = AbilityIcons.splash(featured) if featured != null else null
	var patch := _patch_of(card.entries)
	_hero_kicker.text = ("DEV build" if card.section == "beta" else "Main game").to_upper()
	_hero_title.text = ("Patch " + patch) if patch != "" else nice_date(card.date)
	# Released patches name what they touch; DEV days carry a summary title.
	var titles: Array = []
	for group in ["New", "Voyagers", "Items"]:
		for heading in sections[group]:
			if heading != "" and not titles.has(heading):
				titles.append(heading)
	var joiner := ", "
	if titles.is_empty():
		joiner = "; "
		for e in card.entries:
			var t := _clean_note(e.get("title", ""))
			if t != "" and not titles.has(t) and not t.begins_with("Build #"):
				titles.append(t)
	_hero_sub.text = ((nice_date(card.date) + " · ") if patch != "" else "") + joiner.join(titles)
	for c in _hero_counts.get_children():
		_hero_counts.remove_child(c)
		c.queue_free()
	for group in ["New", "Voyagers", "Items", "Systems"]:
		var n := 0
		for notes in sections[group].values():
			n += notes.size()
		if n > 0:
			_hero_counts.add_child(_count_chip("%s %d" % [group, n], group == "New"))
	_featured_faces = faces
	_fill_faces()


func _fill_faces() -> void:
	var faces := _featured_faces
	for c in _hero_faces.get_children():
		_hero_faces.remove_child(c)
		c.queue_free()
	var cap := _face_cap(faces.size())
	for i in mini(faces.size(), cap):
		var face := AbilityIcons.rect(AbilityIcons.portrait(faces[i]), FACE)
		face.mouse_filter = Control.MOUSE_FILTER_PASS
		face.tooltip_text = faces[i].display_name
		_hero_faces.add_child(face)
	if faces.size() > cap:
		var more := DarkRelay.label("+%d" % (faces.size() - cap), DarkRelay.FS_SMALL, COL_DIM)
		more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_hero_faces.add_child(more)


## How many faces fit the banner row (room kept for a "+N" label when some
## are left out), at most HERO_FACES.
func _face_cap(count: int) -> int:
	var hero := _splash.get_parent() as Control
	var width := hero.size.x - 2.0 * DarkRelay.SP_6
	var fits := int((width + FACE_GAP) / (FACE + FACE_GAP))
	if count > fits:
		fits -= 1  # the "+N" label
	return clampi(fits, 1, HERO_FACES)


## The first Voyager a day's notes name (for the banner art of days with no
## Voyager headings), or null.
func _first_named(sections: Dictionary) -> ChampionData:
	for group in sections.values():
		for notes in group.values():
			for note in notes:
				for word in String(note).split(" ", false):
					var w: String = word.strip_edges().trim_suffix(",").trim_suffix(".").trim_suffix("'s").trim_suffix(":")
					if _voyager_by_name.has(w):
						return _voyager_by_name[w]
	return null


func _count_chip(text: String, gold: bool) -> Label:
	var l := DarkRelay.label(text, DarkRelay.FS_SMALL, DarkRelay.GOLD if gold else DarkRelay.SIGNAL)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(DarkRelay.INSET, 0.85)
	box.border_color = Color(DarkRelay.GOLD, 0.7) if gold else DarkRelay.HULL_EDGE
	box.set_border_width_all(1)
	box.set_corner_radius_all(DarkRelay.R_CHIP)
	box.corner_detail = 1
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	l.add_theme_stylebox_override("normal", box)
	return l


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
		_index_subjects()
		for heading in _voyager_by_name:
			_subjects[heading] = "Voyagers"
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
	l.add_theme_font_override("font", DarkRelay.ui_font(700))
	return l
