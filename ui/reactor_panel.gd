class_name ReactorPanel
extends Control
## The Reactor page editor (core/reactor_page.gd, data/reactor_page.tres),
## opened from the Reactor tile in Voyager select and from Items And Builds.
## A full-size overlay: a dim backdrop with one panel in the middle.
##
## Top: the page dropdown (Recommended for the Voyager's class, then up to
## ReactorPageRules.page_slots saved pages), New Page, Copy, Rename, Delete,
## the Strain dropdown and the points left. Middle: the three trees, four rows
## each; left-click a node to add a point (on a pick row: to pick it),
## right-click to take one off. Rows open in order, so taking points off a
## row clears the rows under it. Bottom: the Module row with one tab per
## class group (any Voyager may take any Module; it opens once one tree holds
## module_gate points), then Reset To Recommended and Done.
##
## Editing Recommended makes a new saved page from it (Recommended itself
## never changes). Saved pages go through PlayerProfile (unless
## `save_enabled` is off, as in tests); in Voyager select the page you leave
## on is remembered for that Voyager.

## Done (or Esc): the page in use and its slot (-1 = Recommended).
signal done(page: Dictionary, slot: int)
## Any edit or page switch.
signal changed(page: Dictionary, slot: int)

const PANEL_SIZE := Vector2(1180, 700)
const NODE_ICON := 52
## Width of one node (icon over name) in a tree row.
const NODE_CELL := 112
const MODULE_ICON := 46
const TREE_TITLES := {"weapons": "Weapons", "hull": "Hull", "systems": "Systems"}
const TREE_COLORS := {"weapons": Color("FF8F3F"), "hull": Color("6BF08A"), "systems": Color("4FC3F7")}
const ROW_HINTS := ["Up to 4 points", "Pick 1", "Up to 4 points", "Pick 1"]

## The Voyager the page is for (null in Items And Builds when none is picked:
## Recommended then follows `champion_class`).
var voyager: ChampionData = null
var champion_class := "Marksman"
## Saved pages, each {"name": String, "page": Dictionary}.
var pages: Array = []
## Page shown: index into `pages`, or -1 for Recommended.
var slot := -1
## Keep an invalid selection deletable while the active page falls back to Recommended.
var _selected_slot := -1
## The page being edited (always legal).
var page := {}
## Off in tests and headless runs: nothing is written to the profile.
var save_enabled := true

var _box: PanelContainer
var _page_pick: OptionButton
var _strain_pick: OptionButton
var _points: Label
var _hint: Label
var _name_edit: LineEdit
var _rename: Button
var _copy: Button
var _delete: Button
var _new: Button
var _tree_titles := {}
## Node id -> NodeButton.
var _node_buttons := {}
## [tree, row] -> Label (the row hint).
var _row_labels := {}
var _module_tabs := {}
var _module_cards: HBoxContainer
var _module_title: Label
var _group := ""


## A tree node, Module or Strain as a square icon with a points badge.
class NodeButton:
	extends Button
	var option: ReactorPageOption
	var points := 0
	var locked := false
	var tip := ""
	var side := 52

	func _init(o: ReactorPageOption, px: int) -> void:
		option = o
		side = px
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(px, px)
		flat = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _make_custom_tooltip(_for_text: String) -> Object:
		return DarkRelay.tooltip(tip, ReactorPanel.icon(option))

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var lit := points > 0
		var edge: Color = ReactorPanel.option_color(option)
		var bg := DarkRelay.INSET
		draw_rect(r, bg)
		var tex := ReactorPanel.icon(option)
		if tex != null:
			draw_texture_rect(tex, r.grow(-3), false, Color(1, 1, 1, 1.0 if lit else (0.25 if locked else 0.55)))
		var border := edge if lit else (Color(DarkRelay.HULL_EDGE, 0.8) if locked else DarkRelay.HULL_EDGE.lightened(0.25))
		if is_hovered() and not locked:
			border = DarkRelay.SIGNAL
		draw_rect(r, border, false, 2.0 if lit else 1.0)
		if option.is_node():
			var badge := "%d/%d" % [points, option.max_points] if option.max_points > 1 else ""
			if badge != "":
				var font := ThemeDB.fallback_font
				var fs := DarkRelay.FS_MICRO
				var w := font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6
				var br := Rect2(size.x - w - 1, size.y - 15, w, 14)
				draw_rect(br, Color(DarkRelay.VOID, 0.92))
				draw_string(font, br.position + Vector2(3, 11), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DarkRelay.GOLD if lit else DarkRelay.TEXT_2)


## Icon for an option: art/reactor/<id>.png, else a badge in its color
## (a diamond for Modules).
static func icon(o: ReactorPageOption) -> Texture2D:
	return AbilityIcons.reactor(o)


## Line color of an option: its tree, its class group, or warning for Strains.
static func option_color(o: ReactorPageOption) -> Color:
	if o == null:
		return DarkRelay.HULL_EDGE
	if o.is_node():
		return TREE_COLORS.get(o.tree, DarkRelay.UI_LINE)
	if o.is_module():
		return VoyagerSelectLayout.CLASS_COLORS.get(o.group, DarkRelay.GOLD)
	return DarkRelay.WARN


## Tooltip text for an option at `points` points.
static func describe(o: ReactorPageOption, points := 0) -> String:
	var lines := [o.display_name]
	if o.is_node():
		var where := "%s, %s" % [TREE_TITLES.get(o.tree, o.tree), ROW_HINTS[clampi(o.row, 0, 3)]]
		lines.append(where)
		lines.append(o.description)
		if o.max_points > 1:
			lines.append("Points: %d/%d. Left-click adds a point, right-click takes one off." % [points, o.max_points])
		else:
			lines.append("Left-click to pick, right-click to take it off.")
	elif o.is_module():
		lines.append("%s Module" % o.group)
		lines.append(o.description)
		if o.cooldown > 0.0:
			lines.append("Cooldown: %s s" % String.num(o.cooldown, 1).trim_suffix(".0"))
	else:
		lines.append("Strain: +%d points" % ReactorPage.rules().strain_points)
		lines.append(o.description)
	return "\n".join(lines)


# --- Page edits (pure; return "" or why the edit was refused) ---

## Adds a point to node `id` on `p` (in place). On a pick row it picks the
## node instead (the row's other pick is dropped).
static func add_point(p: Dictionary, id: String, data = null) -> String:
	var r := ReactorPage.rules()
	var o := r.find(id)
	if o == null or not o.is_node():
		return "Unknown node."
	if not ReactorPage.row_open(p, o.tree, o.row):
		return "Fill the row above first."
	var have := int(p.nodes.get(id, 0))
	var cap: int = r.row_caps[o.row]
	if cap == 1:
		if have > 0:
			return ""
		var swap := false
		for other in r.row_nodes(o.tree, o.row):
			if int(p.nodes.get(other.id, 0)) > 0:
				p.nodes.erase(other.id)
				swap = true
		if not swap and ReactorPage.spent(p) >= ReactorPage.budget(p):
			return "No points left."
		p.nodes[id] = 1
		return ""
	if have >= o.max_points or ReactorPage.row_points(p, o.tree, o.row) >= cap:
		return "This row is full."
	if ReactorPage.spent(p) >= ReactorPage.budget(p):
		return "No points left."
	p.nodes[id] = have + 1
	return ""


## Takes a point off node `id` on `p` (in place), then clears rows that are
## no longer open and the Module if no tree reaches the gate.
static func remove_point(p: Dictionary, id: String) -> String:
	var have := int(p.nodes.get(id, 0))
	if have <= 0:
		return ""
	if have == 1:
		p.nodes.erase(id)
	else:
		p.nodes[id] = have - 1
	trim(p)
	return ""


## Drops points on rows that are not open, then the Module if it lost its
## gate (in place).
static func trim(p: Dictionary) -> void:
	var r := ReactorPage.rules()
	for t in ReactorPageRules.TREES:
		for row in r.row_caps.size():
			if not ReactorPage.row_open(p, t, row):
				for o in r.row_nodes(t, row):
					p.nodes.erase(o.id)
	if String(p.get("module", "")) != "" and not ReactorPage.module_open(p):
		p.module = ""


## Sets the Module (in place). "" clears it; picking the one already set
## clears it too.
static func set_module(p: Dictionary, id: String, data = null) -> String:
	if id == "" or p.module == id:
		p.module = ""
		return ""
	var r := ReactorPage.rules()
	if not ReactorPage.module_open(p):
		return "A Module needs %d points in one tree." % r.module_gate
	if p.module == "" and ReactorPage.spent(p) + r.module_cost > ReactorPage.budget(p):
		return "No points left for a Module."
	var old: String = p.module
	p.module = id
	var why := ReactorPage.problem(p, data)
	if why != "":
		p.module = old
		return why
	return ""


## Sets the Strain (in place; "" for none). Dropping it refuses while the
## page spends more than the points left without it.
static func set_strain(p: Dictionary, id: String, data = null) -> String:
	var old: String = p.strain
	p.strain = id
	if ReactorPage.spent(p) > ReactorPage.budget(p):
		var excess := ReactorPage.spent(p) - ReactorPage.budget(p)
		p.strain = old
		return "Take 1 point off first." if excess == 1 else "Take %d points off first." % excess
	var why := ReactorPage.problem(p, data)
	if why != "":
		p.strain = old
		return why
	return ""


# --- Building ---

func _ready() -> void:
	add_to_group(SettingsSync.EDITORS)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if voyager != null:
		champion_class = voyager.champion_class
	if save_enabled:
		pages = PlayerProfile.reactor_pages()
		if voyager != null:
			slot = PlayerProfile.reactor_page_for(voyager_id(voyager))
	if slot >= pages.size():
		slot = -1
	_group = champion_class
	_build()
	_load_slot(slot)


## The id pages are remembered under for a Voyager (its file name).
static func voyager_id(d: ChampionData) -> String:
	if d == null:
		return ""
	return d.resource_path.get_file().get_basename()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(DarkRelay.VOID, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_box = PanelContainer.new()
	var style := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.7), 1, DarkRelay.R_PANEL)
	style.bg_color = Color(DarkRelay.HULL.darkened(0.35), 0.98)
	style.set_content_margin_all(DarkRelay.SP_4)
	_box.add_theme_stylebox_override("panel", style)
	_box.custom_minimum_size = PANEL_SIZE
	add_child(_box)
	resized.connect(_center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	_box.add_child(col)

	# Header: title, page tools, Strain, points left.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(head)
	var title := DarkRelay.title_label("Reactor", DarkRelay.FS_TITLE, DarkRelay.UI_LINE)
	head.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(DarkRelay.SP_3, 0)
	head.add_child(spacer)
	_page_pick = _option(230, "Your Reactor pages. Recommended follows your class.")
	_page_pick.item_selected.connect(func(i: int) -> void: _load_slot(int(_page_pick.get_item_metadata(i))))
	head.add_child(_page_pick)
	_name_edit = LineEdit.new()
	_name_edit.custom_minimum_size = Vector2(230, 0)
	_name_edit.max_length = 24
	_name_edit.visible = false
	_name_edit.text_submitted.connect(func(_t: String) -> void: _finish_rename())
	_name_edit.focus_exited.connect(_finish_rename)
	head.add_child(_name_edit)
	_new = _button("New Page")
	_new.tooltip_text = "A new page from Recommended."
	_new.pressed.connect(_new_page)
	head.add_child(_new)
	_copy = _button("Copy")
	_copy.tooltip_text = "A new page from this one."
	_copy.pressed.connect(_copy_page)
	head.add_child(_copy)
	_rename = _button("Rename")
	_rename.tooltip_text = "Rename this page."
	_rename.pressed.connect(_start_rename)
	head.add_child(_rename)
	_delete = _button("Delete")
	_delete.tooltip_text = "Delete this page."
	_delete.pressed.connect(_delete_page)
	head.add_child(_delete)
	var grow := Control.new()
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(grow)
	head.add_child(DarkRelay.label("Strain", DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	_strain_pick = _option(190, "Optional: a drawback for +%d points." % ReactorPage.rules().strain_points)
	_strain_pick.add_item("No Strain")
	_strain_pick.set_item_metadata(0, "")
	for s in ReactorPage.rules().strains():
		_strain_pick.add_icon_item(icon(s), s.display_name)
		var at := _strain_pick.item_count - 1
		_strain_pick.set_item_metadata(at, s.id)
		_strain_pick.get_popup().set_item_tooltip(at, describe(s))
	_strain_pick.item_selected.connect(func(i: int) -> void: _edit(func(p): return set_strain(p, String(_strain_pick.get_item_metadata(i)), voyager)))
	head.add_child(_strain_pick)
	_points = DarkRelay.label("", DarkRelay.FS_SUB, DarkRelay.GOLD)
	_points.custom_minimum_size = Vector2(150, 0)
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_points)

	_hint = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	col.add_child(_hint)

	# The three trees.
	var trees := HBoxContainer.new()
	trees.add_theme_constant_override("separation", DarkRelay.SP_3)
	trees.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(trees)
	var r := ReactorPage.rules()
	for t in ReactorPageRules.TREES:
		var tree_box := PanelContainer.new()
		tree_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ts := DarkRelay.inset_style(DarkRelay.R_CTL)
		ts.border_color = Color(TREE_COLORS[t], 0.45)
		ts.set_border_width_all(1)
		ts.set_content_margin_all(DarkRelay.SP_3)
		tree_box.add_theme_stylebox_override("panel", ts)
		trees.add_child(tree_box)
		var tc := VBoxContainer.new()
		tc.add_theme_constant_override("separation", DarkRelay.SP_1)
		tree_box.add_child(tc)
		var tt := DarkRelay.label(TREE_TITLES[t], DarkRelay.FS_SUB, TREE_COLORS[t])
		tc.add_child(tt)
		_tree_titles[t] = tt
		for row in r.row_caps.size():
			var hint := DarkRelay.label(ROW_HINTS[row], DarkRelay.FS_MICRO, DarkRelay.TEXT_3)
			tc.add_child(hint)
			_row_labels[[t, row]] = hint
			var nodes := HBoxContainer.new()
			nodes.add_theme_constant_override("separation", DarkRelay.SP_2)
			nodes.alignment = BoxContainer.ALIGNMENT_CENTER
			tc.add_child(nodes)
			for o in r.row_nodes(t, row):
				# Icon over its name, one cell per node.
				var cell := VBoxContainer.new()
				cell.add_theme_constant_override("separation", 2)
				cell.custom_minimum_size = Vector2(NODE_CELL, 0)
				nodes.add_child(cell)
				var b := NodeButton.new(o, NODE_ICON)
				b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				b.gui_input.connect(_node_input.bind(o.id))
				cell.add_child(b)
				_node_buttons[o.id] = b
				var name_l := DarkRelay.label(o.display_name, DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
				name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				name_l.autowrap_mode = TextServer.AUTOWRAP_WORD
				name_l.custom_minimum_size = Vector2(NODE_CELL, 0)
				cell.add_child(name_l)

	# Modules: class tabs, then the three Modules of the open tab.
	var mod_head := HBoxContainer.new()
	mod_head.add_theme_constant_override("separation", DarkRelay.SP_1)
	col.add_child(mod_head)
	_module_title = DarkRelay.label("Module", DarkRelay.FS_SUB, DarkRelay.GOLD)
	_module_title.custom_minimum_size = Vector2(250, 0)
	mod_head.add_child(_module_title)
	for g in r.groups():
		var tab := Button.new()
		tab.text = g
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		tab.add_theme_color_override("font_pressed_color", VoyagerSelectLayout.CLASS_COLORS.get(g, DarkRelay.GOLD))
		tab.pressed.connect(_show_group.bind(g))
		mod_head.add_child(tab)
		_module_tabs[g] = tab
	_module_cards = HBoxContainer.new()
	_module_cards.add_theme_constant_override("separation", DarkRelay.SP_3)
	_module_cards.custom_minimum_size = Vector2(0, 84)
	col.add_child(_module_cards)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(foot)
	var reset := _button("Reset To Recommended")
	reset.tooltip_text = "Put this page back to the Recommended page for %s." % champion_class
	reset.pressed.connect(_reset)
	foot.add_child(reset)
	var help := DarkRelay.label("Left-click adds a point. Right-click takes one off.", DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(help)
	var ok := _button("Done")
	ok.tooltip_text = "Close the Reactor."
	ok.custom_minimum_size = Vector2(140, DarkRelay.H_MD)
	DarkRelay.make_primary(ok)
	ok.pressed.connect(close)
	foot.add_child(ok)
	_show_group(_group if r.groups().has(_group) else (r.groups()[0] if not r.groups().is_empty() else ""))


func _center() -> void:
	if _box == null:
		return
	var s := _box.get_combined_minimum_size()
	_box.size = s
	var fit := minf(1.0, minf(size.x / s.x, size.y / s.y))
	_box.scale = Vector2.ONE * fit
	_box.position = ((size - s * fit) * 0.5).floor()


func _option(width: float, tip: String) -> OptionButton:
	var b := OptionButton.new()
	b.focus_mode = Control.FOCUS_NONE
	b.fit_to_longest_item = false
	b.clip_text = true
	b.custom_minimum_size = Vector2(width, DarkRelay.H_SM)
	b.tooltip_text = tip
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.add_theme_constant_override("icon_max_width", 22)
	b.get_popup().add_theme_constant_override("icon_max_width", 22)
	return b


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, DarkRelay.H_SM)
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	return b


# --- Page slots ---

func _load_slot(s: int) -> void:
	_finish_rename()
	slot = s if s >= 0 and s < pages.size() else -1
	_selected_slot = slot
	if slot < 0:
		page = ReactorPage.recommended(champion_class)
	else:
		var saved = pages[slot].get("page", {})
		if ReactorPage.problem(saved, voyager) != "":
			# Never edit over the saved page: show Recommended instead.
			_hint_text("%s breaks the rules for this Voyager, so it plays as Recommended." % String(pages[slot].get("name", "That page")), true)
			slot = -1
			page = ReactorPage.recommended(champion_class)
		else:
			page = ReactorPage.normalized(saved)
	_remember()
	_refresh()
	changed.emit(page.duplicate(true), slot)


## A name for a new page ("Page 3"), not already used.
func _free_name() -> String:
	var used := {}
	for e in pages:
		used[String(e.get("name", ""))] = true
	var n := pages.size() + 1
	while used.has("Page %d" % n):
		n += 1
	return "Page %d" % n


func _add_page(from: Dictionary, name: String) -> bool:
	_finish_rename()
	if pages.size() >= ReactorPage.rules().page_slots:
		_hint_text("You have %d pages already. Delete one to make another." % ReactorPage.rules().page_slots, true)
		return false
	pages.append({"name": name, "page": ReactorPage.normalized(from)})
	_save_pages()
	_load_slot(pages.size() - 1)
	return true


func _new_page() -> void:
	_finish_rename()
	_add_page(ReactorPage.recommended(champion_class), _free_name())


func _copy_page() -> void:
	_finish_rename()
	var base := "Recommended" if slot < 0 else String(pages[slot].get("name", "Page"))
	_add_page(page, (base + " Copy").left(24))


func _delete_page() -> void:
	_finish_rename()
	if _selected_slot < 0:
		return
	pages.remove_at(_selected_slot)
	if save_enabled:
		PlayerProfile.delete_reactor_page(_selected_slot, pages)
	_load_slot(-1)


func _start_rename() -> void:
	if slot < 0:
		return
	_name_edit.text = String(pages[slot].get("name", ""))
	_name_edit.visible = true
	_page_pick.visible = false
	_name_edit.grab_focus()
	_name_edit.select_all()


func _finish_rename() -> void:
	if not _name_edit.visible:
		return
	_name_edit.visible = false
	_page_pick.visible = true
	var t := _name_edit.text.strip_edges()
	if slot >= 0 and t != "":
		pages[slot]["name"] = t.left(24)
		_save_pages()
	_refresh()


func _reset() -> void:
	if slot < 0:
		return
	page = ReactorPage.recommended(champion_class)
	_store()


func _save_pages() -> void:
	if save_enabled:
		PlayerProfile.save_reactor_pages(pages)


func _remember() -> void:
	if save_enabled and voyager != null:
		PlayerProfile.set_reactor_page_for(voyager_id(voyager), slot)


## Saves the edited page into its slot.
func _store() -> void:
	if slot >= 0:
		pages[slot]["page"] = page.duplicate(true)
		_save_pages()
	_refresh()
	changed.emit(page.duplicate(true), slot)


# --- Editing ---

## Runs `edit` (page -> "" or why not) on a copy; keeps it if it worked.
## Editing Recommended first makes a new saved page.
func _edit(edit: Callable) -> void:
	var p := page.duplicate(true)
	var why: String = edit.call(p)
	if why != "":
		_hint_text(why, true)
		_refresh_controls()
		return
	if p == page:
		_refresh_controls()
		return
	if slot < 0:
		if not _add_page(p, _free_name()):
			_refresh_controls()
			return
		_hint_text("Saved as a new page. Recommended stays as it is.", false)
		return
	page = p
	_hint_text("", false)
	_store()


func _node_input(event: InputEvent, id: String) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		_edit(func(p): return add_point(p, id, voyager))
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_edit(func(p): return remove_point(p, id))
	else:
		return
	accept_event()


func _pick_module(id: String) -> void:
	_edit(func(p): return set_module(p, id, voyager))


func _show_group(g: String) -> void:
	_group = g
	for k in _module_tabs:
		(_module_tabs[k] as Button).set_pressed_no_signal(k == g)
	for c in _module_cards.get_children():
		c.queue_free()
	for m in ReactorPage.rules().modules_in(g):
		var card := HBoxContainer.new()
		card.add_theme_constant_override("separation", DarkRelay.SP_2)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := NodeButton.new(m, MODULE_ICON)
		b.name = "Module_" + m.id
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(_pick_module.bind(m.id))
		card.add_child(b)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		var n := DarkRelay.label(m.display_name, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
		text.add_child(n)
		var d := DarkRelay.label(m.description, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(250, 0)
		text.add_child(d)
		card.add_child(text)
		_module_cards.add_child(card)
	_refresh_controls()


func _hint_text(t: String, bad: bool) -> void:
	if _hint == null:
		return
	_hint.text = t
	_hint.add_theme_color_override("font_color", DarkRelay.BAD if bad else DarkRelay.TEXT_2)


func _refresh() -> void:
	if _page_pick == null:
		return
	_page_pick.clear()
	_page_pick.add_item("Recommended (%s)" % champion_class)
	_page_pick.set_item_metadata(0, -1)
	for i in pages.size():
		_page_pick.add_item(String(pages[i].get("name", "Page %d" % (i + 1))))
		_page_pick.set_item_metadata(_page_pick.item_count - 1, i)
	_page_pick.select(_selected_slot + 1)
	var full := pages.size() >= ReactorPage.rules().page_slots
	_new.disabled = full
	_copy.disabled = full
	_rename.disabled = slot < 0
	_delete.disabled = _selected_slot < 0
	_refresh_controls()


## Node points, row locks, tree totals, Module cards, Strain and points left.
func _refresh_controls() -> void:
	if _points == null or page.is_empty():
		return
	var r := ReactorPage.rules()
	var left := ReactorPage.budget(page) - ReactorPage.spent(page)
	_points.text = "%d Points Left" % left
	_points.add_theme_color_override("font_color", DarkRelay.GOLD if left > 0 else DarkRelay.TEXT_2)
	for t in ReactorPageRules.TREES:
		var n := ReactorPage.tree_points(page, t)
		(_tree_titles[t] as Label).text = "%s  %d/%d" % [TREE_TITLES[t], n, r.module_gate]
		for row in r.row_caps.size():
			var open := ReactorPage.row_open(page, t, row)
			var hint: Label = _row_labels[[t, row]]
			var pts := ReactorPage.row_points(page, t, row)
			hint.text = ROW_HINTS[row] if open else ROW_HINTS[row] + " (fill the row above)"
			if r.row_caps[row] > 1 and open:
				hint.text = "%s  %d/%d" % [ROW_HINTS[row], pts, r.row_caps[row]]
			hint.add_theme_color_override("font_color", DarkRelay.TEXT_2 if open else DarkRelay.TEXT_3)
			for o in r.row_nodes(t, row):
				var b: NodeButton = _node_buttons[o.id]
				b.points = int(page.nodes.get(o.id, 0))
				b.locked = not open
				b.tip = describe(o, b.points)
				b.tooltip_text = b.tip
				b.queue_redraw()
	var gate := ReactorPage.module_open(page)
	var m := r.find(String(page.module))
	_module_title.text = ("Module: " + m.display_name) if m != null else ("Module (pick 1)" if gate else "Module (needs %d in a tree)" % r.module_gate)
	for card in _module_cards.get_children():
		if card.is_queued_for_deletion() or card.get_child_count() == 0:
			continue
		var b = card.get_child(0)
		if not (b is NodeButton):
			continue
		b.points = 1 if page.module == b.option.id else 0
		var mana_ok: bool = not (b.option.values.has("mana_per_charge") and voyager != null and not ReactorPage._uses_mana(voyager))
		b.locked = not gate or not mana_ok
		b.tip = describe(b.option) + ("" if mana_ok else "\nNeeds a Voyager that uses mana.")
		b.tooltip_text = b.tip
		b.queue_redraw()
	for i in _strain_pick.item_count:
		if String(_strain_pick.get_item_metadata(i)) == String(page.strain):
			_strain_pick.select(i)


## Closes the panel and reports the page in use.
func close() -> void:
	_finish_rename()
	done.emit(page.duplicate(true), slot)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
