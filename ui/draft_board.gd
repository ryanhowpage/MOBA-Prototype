class_name DraftBoard
extends VBoxContainer
## The draft board the Draft Tool's planner and mock draft share
## (ui/draft_tool.gd): the step strip across the top (every ban and pick of
## the tournament order, grouped by phase), a column per team with its bans,
## picks and team shape, and the Voyager grid in the middle with search,
## class chips and tier badges from a tier list.
##
## The board only shows state; the owner sets `steps`, `fill` (an id or ""
## per step), `cursor` (the step being filled, -1 none) and `hover` (an id
## shown faintly in the cursor step), then calls refresh(). Clicks come back
## as step_clicked / voyager_clicked / voyager_activated (double-click).
##
## A live captain draft (ui/captain_draft_screen.gd) sets `live`: its columns
## show extra time and the Voyagers a captain can't pick again instead of the
## team shape, and the hovered Voyager waits in its row until it is locked in.

signal step_clicked(step: int)
signal voyager_clicked(id: String)
signal voyager_activated(id: String)
signal badge_list_changed(name: String)

const CLASSES := ["Assassin", "Enchanter", "Engage", "Fighter", "Mage", "Marksman", "Tank", "Warden"]
const TILE := 80

var store: DraftToolStore
var format := "t5"
var steps: Array = []
var fill: Array = []
var cursor := -1
var hover := ""
## Team names and subtitles shown on each column.
var team_titles: Array = Game.TEAMS.map(func(t: int) -> String: return Game.side_name(t) + " Team")
var team_subs: Array = ["", "", ""]
## Extra panel under one team's picks (the Draft AI's shortlist), or null.
var extra_team := -1
var extra_panel: Control = null
## The tier list the badges come from ("" for none).
var badge_list := ""
## True once the player picked a badge list here (then it stops following
## the Draft AI's list).
var badge_chosen := false
## Fearless series locks: locks[team] = {id: game number} of Voyagers that
## team already played earlier in the series (team-only fearless, as in the
## Delta Cup rulebook). That team can't pick them again; bans are not limited.
var locks: Array = [{}, {}, {}]
var live := false
## Live: whose locks the grid marks (their side, -1 for someone watching), how
## many steps are finished, and the text beside each team's name.
var viewer := -1
var done := 0
var asides: Array = ["", "", ""]

var _strip: HBoxContainer
var _step_nodes: Array = []
var _cols: Array = []          # per team: {panel, title, sub, bans, picks, shape, bar_k, bar_e, bonds}
var _left: VBoxContainer
var _right: VBoxContainer
var _grid: HFlowContainer
var _tiles := {}               # id -> {root, pic, badge, over, name}
var _search: LineEdit
var _chips := {}
var _class_filter := ""
var _badge_pick: OptionButton
var _compact := false


func _init(tool_store: DraftToolStore) -> void:
	store = tool_store
	add_theme_constant_override("separation", DarkRelay.SP_3)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	_build()


# ------------------------------------------------------------ build

func _build() -> void:
	var strip_panel := PanelContainer.new()
	var ss := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	ss.content_margin_left = DarkRelay.SP_4
	ss.content_margin_right = DarkRelay.SP_4
	ss.content_margin_top = DarkRelay.SP_2
	ss.content_margin_bottom = DarkRelay.SP_2
	strip_panel.add_theme_stylebox_override("panel", ss)
	add_child(strip_panel)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = 92
	sc.name = "StripScroll"
	strip_panel.add_child(sc)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(center)
	_strip = HBoxContainer.new()
	_strip.name = "Strip"
	_strip.add_theme_constant_override("separation", DarkRelay.SP_5)
	center.add_child(_strip)

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", DarkRelay.SP_4)
	add_child(mid)
	# Team columns scroll on their own so a short window never pushes the
	# board taller than the screen.
	_left = _team_scroll(mid)
	mid.add_child(_build_grid())
	_right = _team_scroll(mid)
	set_format(format)


func _team_scroll(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", DarkRelay.SP_3)
	sc.add_child(box)
	return box


func _build_grid() -> Control:
	var panel := PanelContainer.new()
	panel.name = "GridPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ps := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	ps.set_content_margin_all(DarkRelay.SP_4)
	panel.add_theme_stylebox_override("panel", ps)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	panel.add_child(col)
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	bar.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	col.add_child(bar)
	_search = LineEdit.new()
	_search.name = "Search"
	_search.placeholder_text = "Search Voyagers"
	_search.clear_button_enabled = true
	_search.focus_mode = Control.FOCUS_CLICK
	_search.custom_minimum_size = Vector2(180, DarkRelay.H_SM)
	_search.text_changed.connect(func(_t: String) -> void: _apply_filter())
	bar.add_child(_search)
	for c in ["All"] + CLASSES:
		var b := Button.new()
		b.text = c
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = DarkRelay.H_SM
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		b.button_pressed = c == "All"
		b.pressed.connect(_on_chip.bind(c))
		bar.add_child(b)
		_chips[c] = b
	var badge_box := HBoxContainer.new()
	badge_box.add_theme_constant_override("separation", DarkRelay.SP_2)
	bar.add_child(badge_box)
	badge_box.add_child(DarkRelay.label("Tier Badges", DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	_badge_pick = OptionButton.new()
	_badge_pick.name = "BadgeList"
	_badge_pick.focus_mode = Control.FOCUS_NONE
	_badge_pick.custom_minimum_size.y = DarkRelay.H_SM
	_badge_pick.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_badge_pick.item_selected.connect(func(i: int) -> void:
		badge_list = "" if i == 0 else _badge_pick.get_item_text(i)
		badge_chosen = true
		badge_list_changed.emit(badge_list)
		refresh())
	badge_box.add_child(_badge_pick)
	var scroll := ScrollContainer.new()
	scroll.name = "GridScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_grid = HFlowContainer.new()
	_grid.name = "Grid"
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", DarkRelay.SP_3)
	_grid.add_theme_constant_override("v_separation", DarkRelay.SP_3)
	scroll.add_child(_grid)
	for c in store.champions:
		var id := DraftToolStore.id_of(c)
		var t := make_tile(c, TILE)
		t.root.gui_input.connect(_on_tile_input.bind(id))
		_grid.add_child(t.root)
		_tiles[id] = t
	refresh_badge_lists()
	return panel


## A portrait tile: {root, pic, badge, over, name}. Shared with the tier
## list page.
static func make_tile(c: ChampionData, side: int) -> Dictionary:
	var root := VBoxContainer.new()
	root.name = "Tile_" + DraftToolStore.id_of(c)
	root.add_theme_constant_override("separation", 2)
	root.custom_minimum_size.x = side
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.tooltip_text = "%s\n%s" % [c.display_name, c.class_and_style()]
	var art := PanelContainer.new()
	art.name = "Art"
	art.custom_minimum_size = Vector2(side, side)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_theme_stylebox_override("panel", _frame(DarkRelay.HULL_EDGE, 1))
	root.add_child(art)
	var pic := TextureRect.new()
	pic.texture = AbilityIcons.portrait(c)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(pic)
	var over := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.BAD)
	over.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	over.add_theme_font_override("font", DarkRelay.ui_font(700))
	over.add_theme_color_override("font_outline_color", Color.BLACK)
	over.add_theme_constant_override("outline_size", 4)
	art.add_child(over)
	var badge_wrap := Control.new()
	badge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(badge_wrap)
	var badge := Label.new()
	badge.name = "Badge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.position = Vector2(3, 3)
	badge.size = Vector2(22, 20)
	badge.add_theme_font_override("font", DarkRelay.display_font(true))
	badge.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	badge.add_theme_color_override("font_color", DarkRelay.VOID)
	badge.visible = false
	badge_wrap.add_child(badge)
	var nm := DarkRelay.label(c.display_name, DarkRelay.FS_MICRO + 1)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.custom_minimum_size.x = side
	nm.add_theme_font_override("font", DarkRelay.ui_font(600))
	root.add_child(nm)
	return {"root": root, "art": art, "pic": pic, "badge": badge, "over": over, "name": nm}


## A red diagonal stroke over a banned portrait.
static func _ban_slash() -> Control:
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.clip_contents = true
	wrap.visible = false
	var bar := ColorRect.new()
	bar.color = DarkRelay.BAD
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bar)
	wrap.resized.connect(func() -> void:
		var d := wrap.size.length()
		bar.size = Vector2(d, 2)
		bar.pivot_offset = Vector2(d * 0.5, 1)
		bar.position = wrap.size * 0.5 - bar.pivot_offset
		bar.rotation = -atan2(wrap.size.y, wrap.size.x))
	return wrap


static func _frame(col: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = DarkRelay.INSET
	s.border_color = col
	s.set_border_width_all(width)
	s.set_corner_radius_all(DarkRelay.R_CTL)
	s.corner_detail = 1
	return s


## Sets a tile's tier badge from `list` (hidden when unranked or no list).
static func set_badge(t: Dictionary, list: Dictionary, id: String) -> void:
	var badge: Label = t.badge
	var at := DraftToolStore.tier_of(list, id) if not list.is_empty() else Vector2i(-1, -1)
	badge.visible = at.x >= 0
	if at.x < 0:
		return
	var row: Dictionary = list.rows[at.x]
	badge.text = str(row.label).substr(0, 2)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(str(row.color))
	sb.set_corner_radius_all(DarkRelay.R_CHIP)
	sb.corner_detail = 1
	badge.add_theme_stylebox_override("normal", sb)


## Refills the tier badge dropdown from the store's lists.
func refresh_badge_lists() -> void:
	if _badge_pick == null:
		return
	_badge_pick.clear()
	_badge_pick.add_item("None")
	var sel := 0
	for n in store.list_names():
		_badge_pick.add_item(n)
		if n == badge_list:
			sel = _badge_pick.item_count - 1
	if sel == 0 and badge_list != "":
		badge_list = ""
	_badge_pick.select(sel)


## Rebuilds the strip and team columns for `fmt`, with its own steps if given
## (default: Blue drafts first).
func set_format(fmt: String, order: Array = []) -> void:
	format = fmt
	steps = order if not order.is_empty() else DraftToolStore.steps_for(format, store.champions)
	fill.resize(steps.size())
	fill.fill("")
	if _strip == null:
		return
	for c in _strip.get_children():
		c.queue_free()
	_step_nodes.clear()
	# Group consecutive steps of the same kind into phases.
	var groups: Array = []
	for i in steps.size():
		if groups.is_empty() or groups[-1].ban != steps[i].ban:
			groups.append({"ban": steps[i].ban, "from": i, "to": i})
		groups[-1].to = i
	var counts := {true: 0, false: 0}
	for g in groups:
		counts[g.ban] += 1
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", DarkRelay.SP_1)
		_strip.add_child(box)
		box.add_child(DarkRelay.label("%s Phase %d" % ["Ban" if g.ban else "Pick", counts[g.ban]], DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", DarkRelay.SP_1 + 2)
		box.add_child(row)
		for i in range(g.from, g.to + 1):
			row.add_child(_make_step(i))
	# The owner's extra panel lives in a team column: take it out first so
	# freeing the old columns doesn't free it too.
	if extra_panel != null and extra_panel.get_parent() != null:
		extra_panel.get_parent().remove_child(extra_panel)
	for c in _left.get_children() + _right.get_children():
		c.queue_free()
	_cols.clear()
	var teams := DraftToolStore.format_teams(format)
	for t in teams:
		var col := _make_team(t)
		_cols.append(col)
		(_left if t == 0 else _right).add_child(col.panel)
	_apply_compact()
	refresh()


func _make_step(i: int) -> Control:
	var s: Dictionary = steps[i]
	var root := VBoxContainer.new()
	root.name = "Step%d" % i
	root.add_theme_constant_override("separation", 2)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.mouse_default_cursor_shape = Control.CURSOR_ARROW if live else Control.CURSOR_POINTING_HAND
	root.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			step_clicked.emit(i))
	root.tooltip_text = "Step %d: %s %s" % [i + 1, Game.side_name(s.team), "Ban" if s.ban else "Pick"]
	var sq := PanelContainer.new()
	sq.custom_minimum_size = Vector2(50, 50)
	sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sq)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sq.add_child(pic)
	var slash := _ban_slash()
	sq.add_child(slash)
	var lb := DarkRelay.label("%d %s" % [i + 1, "Ban" if s.ban else "Pick"], DarkRelay.FS_MICRO, Game.team_color(s.team).lightened(0.2))
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(lb)
	_step_nodes.append({"root": root, "sq": sq, "pic": pic, "label": lb, "slash": slash})
	return root


func _make_team(t: int) -> Dictionary:
	var c := Game.team_color(t)
	var panel := PanelContainer.new()
	panel.name = "Team%d" % t
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ps := DarkRelay.panel_style(Color(c, 0.4), 1, DarkRelay.R_PANEL)
	ps.border_width_top = 3
	ps.border_color = Color(c, 0.4)
	ps.set_content_margin_all(DarkRelay.SP_3)
	panel.add_theme_stylebox_override("panel", ps)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(col)
	var title := DarkRelay.title_label(team_titles[t], DarkRelay.FS_TITLE, c)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var head := HBoxContainer.new()
	head.add_child(title)
	var aside := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	head.add_child(aside)
	col.add_child(head)
	var sub := DarkRelay.label(team_subs[t], DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
	col.add_child(sub)
	# The owner's extra panel (the Draft AI's shortlist) sits high up so it
	# is always in view.
	var extra_slot := VBoxContainer.new()
	col.add_child(extra_slot)
	var bans := HBoxContainer.new()
	bans.add_theme_constant_override("separation", DarkRelay.SP_1 + 2)
	col.add_child(bans)
	var size := DraftToolStore.format_size(format)
	var n_bans := 0
	for s in steps:
		if s.team == t and s.ban:
			n_bans += 1
	for b in n_bans:
		var sq := PanelContainer.new()
		sq.custom_minimum_size = Vector2(40, 40)
		sq.add_theme_stylebox_override("panel", _frame(DarkRelay.HULL_EDGE, 1))
		var pic := TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.modulate = Color(0.5, 0.5, 0.55)
		sq.add_child(pic)
		sq.add_child(_ban_slash())
		bans.add_child(sq)
	var picks: Array = []
	for p in size:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", DarkRelay.inset_style())
		col.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", DarkRelay.SP_3)
		row.add_child(h)
		var pic := TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(52, 52)
		h.add_child(pic)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		var nm := DarkRelay.label("Pick %d" % (p + 1), DarkRelay.FS_BODY + 1, DarkRelay.TEXT_3)
		nm.add_theme_font_override("font", DarkRelay.ui_font(600))
		v.add_child(nm)
		var cls := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
		v.add_child(cls)
		picks.append({"row": row, "pic": pic, "name": nm, "cls": cls})
	var shape := VBoxContainer.new()
	shape.add_theme_constant_override("separation", DarkRelay.SP_1)
	col.add_child(shape)
	shape.add_child(DarkRelay.caps_label("Team Shape"))
	var classes := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	classes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shape.add_child(classes)
	var bar_row := HBoxContainer.new()
	bar_row.add_child(DarkRelay.label("Kinetic", DarkRelay.FS_MICRO, DarkRelay.KINETIC_TEXT))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(sp)
	bar_row.add_child(DarkRelay.label("Energy", DarkRelay.FS_MICRO, DarkRelay.ENERGY_TEXT))
	shape.add_child(bar_row)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	bar.max_value = 1.0
	var fg := StyleBoxFlat.new()
	fg.bg_color = DarkRelay.KINETIC_TEXT
	fg.set_corner_radius_all(3)
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = DarkRelay.ENERGY_TEXT
	bgs.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fg)
	bar.add_theme_stylebox_override("background", bgs)
	shape.add_child(bar)
	var bonds := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.GOOD)
	bonds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shape.add_child(bonds)
	var used := VBoxContainer.new()
	used.add_theme_constant_override("separation", DarkRelay.SP_1 + 2)
	used.visible = false
	col.add_child(used)
	used.add_child(DarkRelay.label("Can't Pick Again (Fearless)", DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	var used_row := HFlowContainer.new()
	used_row.add_theme_constant_override("h_separation", DarkRelay.SP_1 + 2)
	used_row.add_theme_constant_override("v_separation", DarkRelay.SP_1 + 2)
	used.add_child(used_row)
	return {"panel": panel, "title": title, "aside": aside, "used": used, "used_row": used_row, "sub": sub, "bans": bans, "picks": picks,
		"shape": shape, "classes": classes, "bar": bar, "bonds": bonds, "extra": extra_slot}


# ------------------------------------------------------------ layout

## Narrow team columns and small rows below 1080p height.
func apply_size(view: Vector2) -> void:
	var compact := view.y < 900 or view.x < 1500
	if compact == _compact and not _cols.is_empty():
		_apply_widths(view)
		return
	_compact = compact
	_apply_compact()
	_apply_widths(view)


func _apply_widths(view: Vector2) -> void:
	var w := clampf(view.x * 0.17, 230.0, 330.0)
	_left.get_parent().custom_minimum_size.x = w
	_right.get_parent().custom_minimum_size.x = w


func _apply_compact() -> void:
	var three := DraftToolStore.format_teams(format) > 2
	var tight := _compact or three
	for col in _cols:
		for p in col.picks:
			p.pic.custom_minimum_size = Vector2(36, 36) if tight else Vector2(52, 52)
		for b in col.bans.get_children():
			b.custom_minimum_size = Vector2(30, 30) if tight else Vector2(40, 40)
		col.shape.visible = not (live or three or (_compact and size.y < 560))
	for s in _step_nodes:
		s.sq.custom_minimum_size = Vector2(38, 38) if _compact else Vector2(50, 50)
	var side := 64 if _compact else TILE
	for id in _tiles:
		var t: Dictionary = _tiles[id]
		t.root.custom_minimum_size.x = side
		t.art.custom_minimum_size = Vector2(side, side)
		t.name.custom_minimum_size.x = side
	if _strip != null:
		_strip.get_parent().get_parent().custom_minimum_size.y = 76 if _compact else 92


# ------------------------------------------------------------ state

func _on_chip(c: String) -> void:
	_class_filter = "" if c == "All" else c
	for k in _chips:
		_chips[k].set_pressed_no_signal(k == c)
	_apply_filter()


func _apply_filter() -> void:
	var q := _search.text.strip_edges().to_lower()
	for id in _tiles:
		var d: ChampionData = store.by_id[id]
		var ok := (_class_filter == "" or d.champion_class == _class_filter)
		ok = ok and (q == "" or d.display_name.to_lower().contains(q) or d.champion_class.to_lower().contains(q))
		_tiles[id].root.visible = ok


func _on_tile_input(e: InputEvent, id: String) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_search.release_focus()
		if e.double_click:
			voyager_activated.emit(id)
		else:
			voyager_clicked.emit(id)


## Where `id` is used: "" free, else "ban" or "pick".
func used_as(id: String) -> String:
	var i := fill.find(id)
	if i < 0:
		return ""
	return "ban" if steps[i].ban else "pick"


## The step holding `id`, or -1.
func step_of(id: String) -> int:
	return fill.find(id)


## The team with the first pick in this format (Red in 3v3v3).
func first_pick_team() -> int:
	for st in steps:
		if not st.ban:
			return st.team
	return 0


## Ids picked by team `t`, in seat order.
func picks_of(t: int) -> Array:
	var out: Array = []
	for i in steps.size():
		if steps[i].team == t and not steps[i].ban and fill[i] != "":
			out.append(fill[i])
	return out


func bans_of(t: int) -> Array:
	var out: Array = []
	for i in steps.size():
		if steps[i].team == t and steps[i].ban:
			out.append(fill[i])
	return out


## Every id not yet banned or picked. With `team` >= 0 and `pick`, also
## leaves out what that team already played in the series (fearless).
func free_ids(team := -1, pick := false) -> Array:
	var out: Array = []
	for c in store.champions:
		var id := DraftToolStore.id_of(c)
		if fill.has(id):
			continue
		if pick and team >= 0 and team < locks.size() and locks[team].has(id):
			continue
		out.append(id)
	return out


## True when the step `i` may take `id` (fearless: a team can't pick a
## Voyager it played earlier in the series).
func allowed(i: int, id: String) -> bool:
	if i < 0 or i >= steps.size():
		return false
	var s: Dictionary = steps[i]
	return s.ban or not locks[s.team].has(id)


## A short "Blue Used G1" style tag for a fearless-locked Voyager, or "".
func lock_text(id: String) -> String:
	if live and viewer >= 0:
		return "Game %d" % locks[viewer][id] if locks[viewer].has(id) else ""
	var who: Array = []
	var game := 0
	for t in DraftToolStore.format_teams(format):
		if locks[t].has(id):
			who.append(Game.side_name(t))
			game = int(locks[t][id])
	if who.is_empty():
		return ""
	if who.size() > 1:
		return "All Used" if who.size() >= DraftToolStore.format_teams(format) else " + ".join(who) + " Used"
	return "%s G%d" % [who[0], game]


func refresh() -> void:
	if _strip == null:
		return
	var list := store.get_list(badge_list) if badge_list != "" else {}
	for id in _tiles:
		var t: Dictionary = _tiles[id]
		set_badge(t, list, id)
		var use := used_as(id)
		var locked := lock_text(id) if use == "" else ""
		var blocked := locked != "" and cursor >= 0 and not allowed(cursor, id)
		if live and viewer >= 0:
			# Yours to pick or not, also while the other captain is choosing.
			blocked = locked != "" and not (cursor >= 0 and steps[cursor].team == viewer and steps[cursor].ban)
		t.pic.modulate = Color(0.32, 0.32, 0.36) if use != "" or blocked else (Color(0.62, 0.62, 0.66) if locked != "" else Color.WHITE)
		t.over.text = "Banned" if use == "ban" else ("Picked" if use == "pick" else locked)
		t.over.add_theme_color_override("font_color", DarkRelay.BAD if use == "ban" else (DarkRelay.WARN if locked != "" else DarkRelay.TEXT_2))
		t.name.add_theme_color_override("font_color", DarkRelay.TEXT_3 if use != "" else DarkRelay.SIGNAL)
		var on: bool = id == hover and use == ""
		t.art.add_theme_stylebox_override("panel", _frame(DarkRelay.UI_LINE if on else DarkRelay.HULL_EDGE, 2 if on else 1))
	for i in _step_nodes.size():
		var n: Dictionary = _step_nodes[i]
		var s: Dictionary = steps[i]
		var id: String = fill[i]
		var showing := id if id != "" else (hover if i == cursor else "")
		n.pic.texture = AbilityIcons.portrait(store.by_id.get(showing)) if showing != "" else null
		var dim := 0.45 if s.ban and id != "" else (0.55 if id == "" else 1.0)
		n.pic.modulate = Color(dim, dim, dim + 0.03)
		n.slash.visible = s.ban and (id != "" or (live and i < done))
		var tc := Game.team_color(s.team)
		var st := _frame(DarkRelay.UI_LINE if i == cursor else Color(tc, 0.55), 2 if i == cursor else 1)
		st.border_width_bottom = 3
		if i != cursor:
			st.border_color = Color(tc, 0.55)
		st.shadow_color = Color(DarkRelay.UI_LINE, 0.5) if i == cursor else Color(0, 0, 0, 0)
		st.shadow_size = 8 if i == cursor else 0
		n.sq.add_theme_stylebox_override("panel", st)
		n.label.add_theme_color_override("font_color", DarkRelay.UI_LINE if i == cursor else tc.lightened(0.2))
	for t in _cols.size():
		_refresh_team(t)


func _refresh_team(t: int) -> void:
	var col: Dictionary = _cols[t]
	col.title.text = team_titles[t]
	col.sub.text = team_subs[t]
	col.sub.visible = team_subs[t] != ""
	col.aside.text = asides[t]
	if live:
		_refresh_used(col, locks[t].keys())
	var bans := bans_of(t)
	var bs: Array = col.bans.get_children()
	for b in bs.size():
		var id: String = bans[b] if b < bans.size() else ""
		bs[b].get_child(0).texture = AbilityIcons.portrait(store.by_id.get(id)) if id != "" else null
		bs[b].get_child(1).visible = id != ""
	var picks := picks_of(t)
	var cls := {}
	var energy := 0.0
	var champs: Array = []
	var waiting: bool = live and cursor >= 0 and steps[cursor].team == t and not steps[cursor].ban and hover != "" and used_as(hover) == ""
	for p in col.picks.size():
		var row: Dictionary = col.picks[p]
		row.pic.modulate = Color.WHITE
		var here: bool = waiting and p == picks.size()
		if live:
			var box := DarkRelay.inset_style()
			if here:
				box.border_color = DarkRelay.UI_LINE
				box.set_border_width_all(1)
			row.row.add_theme_stylebox_override("panel", box)
			row.cls.add_theme_color_override("font_color", DarkRelay.UI_LINE if here else DarkRelay.TEXT_2)
		if p < picks.size():
			var d: ChampionData = store.by_id[picks[p]]
			champs.append(d)
			row.pic.texture = AbilityIcons.portrait(d)
			row.name.text = d.display_name
			row.name.add_theme_color_override("font_color", DarkRelay.SIGNAL)
			row.cls.text = d.champion_class
			cls[d.champion_class] = cls.get(d.champion_class, 0) + 1
			energy += d.energy_damage_share()
		elif waiting and p == picks.size():
			var d: ChampionData = store.by_id[hover]
			row.pic.texture = AbilityIcons.portrait(d)
			row.pic.modulate = Color(1, 1, 1, 0.6)
			row.name.text = d.display_name
			row.name.add_theme_color_override("font_color", DarkRelay.SIGNAL)
			row.cls.text = "Not Locked In Yet"
		else:
			row.pic.texture = null
			row.name.text = "Pick %d" % (p + 1)
			row.name.add_theme_color_override("font_color", DarkRelay.TEXT_3)
			row.cls.text = ""
	var parts: Array = []
	for k in cls:
		parts.append(k + (" ×%d" % cls[k] if cls[k] > 1 else ""))
	col.classes.text = ", ".join(parts) if not parts.is_empty() else "Nothing picked yet"
	col.bar.value = 1.0 - energy / maxf(1.0, picks.size()) if not picks.is_empty() else 0.5
	var bond_names: Array = []
	for s in Synergies.bonds_for(champs):
		if s.trigger != "rival":
			bond_names.append(s.display_name)
	col.bonds.text = ("Bonds: " + ", ".join(bond_names)) if not bond_names.is_empty() else ""
	var slot: VBoxContainer = col.extra
	if t == extra_team and extra_panel != null:
		if extra_panel.get_parent() != slot:
			if extra_panel.get_parent() != null:
				extra_panel.get_parent().remove_child(extra_panel)
			slot.add_child(extra_panel)
	elif extra_panel != null and extra_panel.get_parent() == slot:
		slot.remove_child(extra_panel)


func _refresh_used(col: Dictionary, ids: Array) -> void:
	col.used.visible = not ids.is_empty()
	if col.used_row.get_meta("ids", []) == ids:
		return
	col.used_row.set_meta("ids", ids)
	for c in col.used_row.get_children():
		c.queue_free()
	for id: String in ids:
		if store.by_id.has(id):
			var pic := small_portrait(store.by_id[id], 30)
			pic.modulate = Color(0.6, 0.6, 0.64)
			col.used_row.add_child(pic)


## A portrait `side` pixels wide, or an empty box for null.
static func small_portrait(c: ChampionData, side: int) -> Control:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(side, side)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_theme_stylebox_override("panel", _frame(DarkRelay.HULL_EDGE, 1))
	if c != null:
		var pic := TextureRect.new()
		pic.texture = AbilityIcons.portrait(c)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pic)
		box.tooltip_text = c.display_name
	return box


## The tile node for `id` (for tests).
func tile_of(id: String) -> Control:
	return _tiles[id].root if _tiles.has(id) else null


func step_node(i: int) -> Control:
	return _step_nodes[i].root if i < _step_nodes.size() else null
