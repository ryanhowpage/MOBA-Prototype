class_name ChampionBrowser
extends Control
## The main menu's Voyagers screen: browse every Voyager outside a match.
##
## Left rail: a search box, filter chips (class, range, damage, faction, new)
## and a grid of portrait tiles for every ChampionData in res://data/ (found
## the same way as Voyager select, so a new Voyager appears as soon as its
## .tres file exists). Chips in one row are "any of"; rows combine, so
## Assassin + Mage + Melee lists melee assassins and melee mages. No chip on
## in a row means that row doesn't filter.
##
## Right: the Voyager picked. A hero banner shows its splash art
## (AbilityIcons.splash) behind the 3D pedestal (VoyagerPedestal, the same
## stage as Voyager select) with its name, title, tags and base stats; below
## it the kit: passive and Q / W / E / R with every rank's numbers
## (AbilityText, the same text the in-match tooltips use), its talents, bonds,
## lore and backstory.
##
## Click a tile or press Up / Down to change Voyager. Left / Right, the
## ability keys, or Shift + mouse wheel (as on the Voyager select hover card)
## step through the abilities. Ctrl + F (or /) jumps to the search box. Esc
## clears the search box first, then closes the screen (`closed`).
##
## Fits a 1280x720 window and grows with larger ones; long text scrolls
## inside the kit area. Read-only: it only displays Voyager data.

signal closed

const COL_DIM := DarkRelay.TEXT_2
const COL_KEY_OFF := DarkRelay.TEXT_3
## Rail width at 1280 px wide and the most it grows to.
const RAIL_MIN := 330.0
const RAIL_MAX := 430.0
## Smallest tile side; the grid fits as many columns as this allows.
const TILE_MIN := 64.0
const RANGES := ["Melee", "Ranged"]
const DAMAGES := ["Kinetic", "Energy", "Mixed"]
const FACTIONS := ["Halcyon", "Kestrel", "Drifter", "Home"]
const TABS := ["Abilities", "Talents", "Bonds", "Lore"]
## Width of the ability key column and the icon size in it.
const KEY_COL_W := 128.0
const KEY_ICON := 52
const KEY_ICON_SMALL := 40

var _champions: Array = []
## Indices into _champions of the tiles the filters show, in grid order.
var _shown: Array = []
## One tile per Voyager, in _champions order.
var _rows: Array = []
var _selected := 0
## Index into _entries() of the ability on show. Kept when the Voyager
## changes, so you can compare everyone's Q (or passive) quickly.
var _slot := 0
## Filter chips by row: {"class": {"Mage": Button, ...}, "range": ..., ...}.
var _chips := {}
var _new_chip: Button

var _rail: PanelContainer
var _search: LineEdit
var _count: Label
var _clear: Button
var _grid_scroll: ScrollContainer
var _grid: GridContainer
var _empty: Label
var _detail_panel: PanelContainer
var _hero: Control
var _splash: TextureRect
var _preview: VoyagerPedestal
var _art_toggle: Button
var _name: Label
var _title: Label
var _tags: HFlowContainer
var _stats: HFlowContainer
var _text_scroll: ScrollContainer
var _all_bonds: Array
var _bonds: VBoxContainer
var _lore: Label
var _backstory: Label
var _blurb: Label
var _keys: VBoxContainer
var _ability_panel: PanelContainer
var _ability_title: Label
var _ability_body: RichTextLabel
var _ability_cost: Label
var _hint: Label
## The ability on show's numbers by rank.
var _ranks: GridContainer
var _ability_talent_head: Label
## Cards for the talents that change the ability on show.
var _ability_talents: HFlowContainer
## The Talents tab: one row per talent level, its options side by side.
var _talents: GridContainer
var _tab := "Abilities"
## Key column icon size for the window (KEY_ICON, or KEY_ICON_SMALL under 900 px tall).
var _key_icon := KEY_ICON
var _tab_buttons := {}
var _tab_pages := {}
var _back: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_champions = ChampionSelect.find_champions()
	_all_bonds = Synergies.load_all()
	_build()
	_apply_filter()
	_layout.call_deferred()
	get_viewport().size_changed.connect(_layout)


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
	_build_detail(body)
	show_splash(false)


# ------------------------------------------------------------ rail

func _build_rail(parent: Control) -> void:
	_rail = PanelContainer.new()
	var rs := DarkRelay.window_style()
	rs.set_content_margin_all(DarkRelay.SP_4)
	_rail.add_theme_stylebox_override("panel", rs)
	parent.add_child(_rail)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	_rail.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	_back = Button.new()
	_back.text = "Back"
	_back.tooltip_text = "Back to the main menu (Esc)"
	_back.custom_minimum_size = Vector2(88, DarkRelay.H_MD)
	_back.focus_mode = Control.FOCUS_NONE
	_back.pressed.connect(close)
	head.add_child(_back)
	var title := DarkRelay.title_label("Voyagers", DarkRelay.FS_DISPLAY, DarkRelay.SIGNAL)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count = _label("", DarkRelay.FS_SMALL, COL_KEY_OFF)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count)

	_search = LineEdit.new()
	_search.placeholder_text = "Search Voyagers, abilities or factions"
	_search.clear_button_enabled = true
	# Click (or Ctrl + F, /) only: arrow keys with nothing focused must step
	# Voyagers and abilities, not focus the box.
	_search.focus_mode = Control.FOCUS_CLICK
	_search.custom_minimum_size.y = DarkRelay.H_MD
	_search.text_changed.connect(func(_t: String) -> void: _apply_filter())
	col.add_child(_search)

	_chip_row(col, "Class", "class", _classes())
	_chip_row(col, "Range", "range", RANGES)
	_chip_row(col, "Damage", "damage", DAMAGES)
	var fac_row := _chip_row(col, "Faction", "faction", FACTIONS)
	_new_chip = _chip("New")
	_new_chip.tooltip_text = "Only Voyagers added recently"
	fac_row.add_child(_new_chip)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(tools)
	var hint := _label("Up / Down to change Voyager", DarkRelay.FS_SMALL, COL_KEY_OFF)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.clip_text = true
	tools.add_child(hint)
	_clear = Button.new()
	_clear.text = "Clear Filters"
	_clear.focus_mode = Control.FOCUS_NONE
	_clear.custom_minimum_size.y = DarkRelay.H_SM
	_clear.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_clear.pressed.connect(clear_filters)
	tools.add_child(_clear)

	_grid_scroll = ScrollContainer.new()
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_grid_scroll)
	var grid_box := VBoxContainer.new()
	grid_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_scroll.add_child(grid_box)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	_grid.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	grid_box.add_child(_grid)
	for i in _champions.size():
		var tile := _make_tile(i, _champions[i])
		_grid.add_child(tile)
		_rows.append(tile)
	_empty = _label("No Voyager matches. Clear a filter or the search.", DarkRelay.FS_BODY, COL_DIM)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.visible = false
	grid_box.add_child(_empty)


## A labelled row of toggle chips, one per value; returns the chip flow.
func _chip_row(parent: Control, caption: String, group: String, values: Array) -> HFlowContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	parent.add_child(row)
	var cap := _label(caption, DarkRelay.FS_SMALL, COL_KEY_OFF)
	cap.custom_minimum_size = Vector2(58, DarkRelay.H_SM)
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(cap)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	row.add_child(flow)
	_chips[group] = {}
	for v in values:
		var b := _chip(v)
		flow.add_child(b)
		_chips[group][v] = b
	return flow


func _chip(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = DarkRelay.H_SM
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.add_theme_font_override("font", DarkRelay.ui_font(600))
	var off := _chip_box(DarkRelay.BUTTON_FILL, DarkRelay.HULL_EDGE)
	var on := _chip_box(DarkRelay.UI_LINE, Color("9BE2FF"))
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", _chip_box(DarkRelay.BUTTON_HOVER, Color(DarkRelay.UI_LINE, 0.6)))
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", COL_DIM)
	b.add_theme_color_override("font_hover_color", DarkRelay.SIGNAL)
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color("06121E"))
	b.toggled.connect(func(_on: bool) -> void: _apply_filter())
	return b


func _chip_box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(DarkRelay.R_CHIP)
	box.corner_detail = 1
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


## Every Voyager class in the roster, sorted.
func _classes() -> Array:
	var out := []
	for d in _champions:
		if not out.has(d.champion_class):
			out.append(d.champion_class)
	out.sort()
	return out


## A square portrait tile with the Voyager's name under it, its card color
## down the left edge and a NEW badge when it is new.
func _make_tile(i: int, d: ChampionData) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.name = "Tile_" + d.display_name
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.gui_input.connect(_on_row_input.bind(i))
	tile.tooltip_text = NewContent.tag_voyager("%s\n%s · %s" % [d.display_name, d.class_and_style(), d.faction], d)
	var stack := VBoxContainer.new()
	stack.name = "Stack"
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(stack)
	var art := Control.new()
	art.name = "Art"
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.custom_minimum_size = Vector2(TILE_MIN, TILE_MIN)
	stack.add_child(art)
	var pic := TextureRect.new()
	pic.texture = AbilityIcons.portrait(d)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(pic)
	var swatch := ColorRect.new()
	swatch.color = d.color_tint
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.anchor_bottom = 1.0
	swatch.offset_right = 3
	art.add_child(swatch)
	if NewContent.is_new_voyager(d):
		var pill := NewContent.badge(10)
		pill.anchor_left = 1.0
		pill.anchor_right = 1.0
		pill.offset_left = -38
		pill.offset_right = -4
		pill.offset_top = 4
		pill.offset_bottom = 20
		art.add_child(pill)
	var name_box := PanelContainer.new()
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nb := StyleBoxFlat.new()
	nb.bg_color = Color(DarkRelay.VOID, 0.92)
	nb.content_margin_top = 3
	nb.content_margin_bottom = 4
	name_box.add_theme_stylebox_override("panel", nb)
	stack.add_child(name_box)
	var nm := _label(d.display_name, DarkRelay.FS_SMALL)
	nm.add_theme_font_override("font", DarkRelay.ui_font(600))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	name_box.add_child(nm)
	return tile


# ------------------------------------------------------------ detail

func _build_detail(parent: Control) -> void:
	_detail_panel = PanelContainer.new()
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.clip_contents = true
	parent.add_child(_detail_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_detail_panel.add_child(col)

	# Hero banner: splash art, a dark fade for the text, the pedestal on the
	# right and the identity block bottom-left.
	_hero = Control.new()
	_hero.name = "Hero"
	_hero.clip_contents = true
	_hero.custom_minimum_size.y = 300
	col.add_child(_hero)
	_splash = TextureRect.new()
	_splash.name = "Splash"
	_splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.add_child(_splash)
	_hero.add_child(_fade(Vector2(0, 0), Vector2(1, 0), [0.0, 0.42, 0.75], [0.97, 0.8, 0.25]))
	_hero.add_child(_fade(Vector2(0, 1), Vector2(0, 0), [0.0, 0.4], [1.0, 0.0]))
	_preview = VoyagerPedestal.new()
	_preview.name = "Pedestal"
	_preview.anchor_left = 0.52
	_preview.anchor_right = 1.0
	_preview.anchor_bottom = 1.0
	_preview.offset_top = DarkRelay.SP_7
	_preview.offset_bottom = -DarkRelay.SP_2
	_hero.add_child(_preview)
	_art_toggle = Button.new()
	_art_toggle.name = "ArtToggle"
	_art_toggle.text = "Splash Art"
	_art_toggle.tooltip_text = "Show the splash art instead of the 3D model"
	_art_toggle.toggle_mode = true
	_art_toggle.focus_mode = Control.FOCUS_NONE
	_art_toggle.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_art_toggle.anchor_left = 1.0
	_art_toggle.anchor_right = 1.0
	_art_toggle.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_art_toggle.offset_right = -DarkRelay.SP_4
	_art_toggle.offset_top = DarkRelay.SP_4
	_art_toggle.custom_minimum_size = Vector2(0, DarkRelay.H_SM)
	_art_toggle.toggled.connect(show_splash)
	_hero.add_child(_art_toggle)

	var ident := VBoxContainer.new()
	ident.name = "Identity"
	ident.add_theme_constant_override("separation", DarkRelay.SP_1)
	ident.anchor_top = 1.0
	ident.anchor_bottom = 1.0
	ident.anchor_right = 0.62
	ident.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ident.offset_left = DarkRelay.SP_6
	ident.offset_bottom = -DarkRelay.SP_5
	ident.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.add_child(ident)
	_name = DarkRelay.title_label("", 56, DarkRelay.SIGNAL)
	_name.add_theme_font_override("font", DarkRelay.display_font(true))
	ident.add_child(_name)
	_title = _label("", DarkRelay.FS_SUB, COL_DIM)
	ident.add_child(_title)
	var gap := Control.new()
	gap.custom_minimum_size.y = DarkRelay.SP_1
	ident.add_child(gap)
	_tags = HFlowContainer.new()
	_tags.add_theme_constant_override("h_separation", 6)
	_tags.add_theme_constant_override("v_separation", 6)
	ident.add_child(_tags)
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = DarkRelay.SP_2
	ident.add_child(gap2)
	_stats = HFlowContainer.new()
	_stats.add_theme_constant_override("h_separation", DarkRelay.SP_5)
	_stats.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	ident.add_child(_stats)

	# Kit: scrolls when lore and ability text outgrow a short window.
	_text_scroll = ScrollContainer.new()
	_text_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_text_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_6)
	pad.add_theme_constant_override("margin_top", DarkRelay.SP_3)
	pad.add_theme_constant_override("margin_bottom", DarkRelay.SP_5)
	_text_scroll.add_child(pad)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 6)
	pad.add_child(text)
	_build_kit(text)


## The kit area under the hero banner: Abilities, Talents, Bonds and Lore
## tabs. Abilities shows one ability at a time, large: the key column on the
## left, then its name, cost, text, a table of its numbers by rank and the
## talents that change it.
func _build_kit(text: VBoxContainer) -> void:
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", DarkRelay.SP_5)
	text.add_child(tabs)
	for t in TABS:
		var b := Button.new()
		b.text = t
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		b.add_theme_font_override("font", DarkRelay.ui_font(600))
		var off := StyleBoxFlat.new()
		off.bg_color = Color(0, 0, 0, 0)
		off.content_margin_top = DarkRelay.SP_2
		off.content_margin_bottom = DarkRelay.SP_2
		var on := off.duplicate()
		on.border_color = DarkRelay.UI_LINE
		on.border_width_bottom = 2
		for s in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(s, off)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_color_override("font_color", COL_KEY_OFF)
		b.add_theme_color_override("font_hover_color", COL_DIM)
		for c in ["font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, DarkRelay.SIGNAL)
		b.pressed.connect(show_tab.bind(t))
		tabs.add_child(b)
		_tab_buttons[t] = b
	var rule := ColorRect.new()
	rule.color = DarkRelay.HULL_EDGE
	rule.custom_minimum_size.y = 1
	text.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size.y = DarkRelay.SP_3
	text.add_child(gap)

	# Abilities.
	var abilities := HBoxContainer.new()
	abilities.add_theme_constant_override("separation", DarkRelay.SP_5)
	text.add_child(abilities)
	_tab_pages["Abilities"] = abilities
	var key_col := VBoxContainer.new()
	key_col.add_theme_constant_override("separation", DarkRelay.SP_2)
	abilities.add_child(key_col)
	_keys = VBoxContainer.new()
	_keys.add_theme_constant_override("separation", DarkRelay.SP_2)
	key_col.add_child(_keys)
	_hint = _label("Left / Right or\nShift + scroll", DarkRelay.FS_SMALL, COL_KEY_OFF)
	key_col.add_child(_hint)
	_ability_panel = PanelContainer.new()
	_ability_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abilities.add_child(_ability_panel)
	var ab := VBoxContainer.new()
	ab.add_theme_constant_override("separation", DarkRelay.SP_3)
	_ability_panel.add_child(ab)
	var ability_head := HFlowContainer.new()
	ability_head.add_theme_constant_override("h_separation", DarkRelay.SP_4)
	ab.add_child(ability_head)
	_ability_title = DarkRelay.title_label("", DarkRelay.FS_DISPLAY, DarkRelay.SIGNAL)
	ability_head.add_child(_ability_title)
	_ability_cost = _label("", DarkRelay.FS_BODY, COL_DIM)
	_ability_cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ability_head.add_child(_ability_cost)
	_ability_body = RichTextLabel.new()
	_ability_body.bbcode_enabled = true
	_ability_body.fit_content = true
	_ability_body.scroll_active = false
	_ability_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ability_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_body.add_theme_font_size_override("normal_font_size", 17)
	_ability_body.add_theme_font_size_override("bold_font_size", 17)
	_ability_body.add_theme_font_override("bold_font", DarkRelay.ui_font(650))
	_ability_body.add_theme_color_override("default_color", DarkRelay.SIGNAL)
	_ability_body.add_theme_constant_override("line_separation", 4)
	ab.add_child(_ability_body)
	_ranks = GridContainer.new()
	_ranks.name = "Ranks"
	_ranks.add_theme_constant_override("h_separation", 3)
	_ranks.add_theme_constant_override("v_separation", 3)
	ab.add_child(_ranks)
	_ability_talent_head = _heading("")
	ab.add_child(_ability_talent_head)
	_ability_talents = HFlowContainer.new()
	_ability_talents.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	_ability_talents.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	ab.add_child(_ability_talents)

	# Talents: one row per talent level, its options side by side.
	_talents = GridContainer.new()
	_talents.columns = 3
	_talents.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	_talents.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	text.add_child(_talents)
	_tab_pages["Talents"] = _talents

	# Bonds.
	_bonds = VBoxContainer.new()
	_bonds.add_theme_constant_override("separation", DarkRelay.SP_3)
	text.add_child(_bonds)
	_tab_pages["Bonds"] = _bonds

	# Lore.
	var lore := VBoxContainer.new()
	lore.add_theme_constant_override("separation", 6)
	text.add_child(lore)
	_tab_pages["Lore"] = lore
	lore.add_child(_heading("How It Plays"))
	_blurb = _wrapped(DarkRelay.FS_BODY, COL_DIM)
	lore.add_child(_blurb)
	lore.add_child(_heading("Lore"))
	_lore = _wrapped(DarkRelay.FS_BODY)
	lore.add_child(_lore)
	lore.add_child(_heading("Backstory"))
	_backstory = _wrapped(DarkRelay.FS_BODY, COL_DIM)
	lore.add_child(_backstory)
	show_tab("Abilities")


## Shows one kit tab ("Abilities", "Talents", "Bonds" or "Lore").
func show_tab(tab: String) -> void:
	if not _tab_pages.has(tab):
		return
	_tab = tab
	for t in _tab_pages:
		_tab_pages[t].visible = t == tab
	for t in _tab_buttons:
		_tab_buttons[t].set_pressed_no_signal(t == tab)
	if _text_scroll != null:
		_text_scroll.scroll_vertical = 0


## The kit tab on show.
func current_tab() -> String:
	return _tab


## A full-size gradient overlay in the void color: `alphas` at `offsets`
## along the line from `from` to `to` (fractions of the rect).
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


func _label(text: String, font_size: int, col := DarkRelay.SIGNAL) -> Label:
	return DarkRelay.label(text, font_size, col)


func _wrapped(font_size: int, col := DarkRelay.SIGNAL) -> Label:
	var l := _label("", font_size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _heading(text: String) -> Label:
	var l := DarkRelay.caps_label(text, DarkRelay.UI_LINE)
	l.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	return l


## A small tag chip for the hero (class, range, damage, faction).
func _tag(text: String, border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _chip_box(Color(DarkRelay.INSET, 0.85), border)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var l := _label(text, DarkRelay.FS_SMALL, border.lerp(DarkRelay.SIGNAL, 0.55))
	l.add_theme_font_override("font", DarkRelay.ui_font(600))
	p.add_child(l)
	return p


## "Main character" -> "Main Character" (data text shown as a label).
static func _title_case(t: String) -> String:
	var words := t.split(" ")
	for i in words.size():
		if words[i] != "":
			words[i] = words[i][0].to_upper() + words[i].substr(1)
	return " ".join(words)


## Shows the splash art at full strength with the 3D model hidden (`on`), or
## the model on its pedestal over a dimmed splash.
func show_splash(on: bool) -> void:
	if _art_toggle.button_pressed != on:
		_art_toggle.set_pressed_no_signal(on)
	_art_toggle.text = "3D Model" if on else "Splash Art"
	_art_toggle.tooltip_text = "Show the 3D model on its pedestal" if on else "Show the splash art instead of the 3D model"
	_preview.visible = not on
	_splash.self_modulate = Color.WHITE if on else Color(0.55, 0.55, 0.6, 1.0)


## Sizes the rail, the grid's columns and the hero to the window.
func _layout() -> void:
	if _rail == null:
		return
	var win: Vector2 = get_viewport().get_visible_rect().size
	var rail_w := clampf(win.x * 0.22, RAIL_MIN, RAIL_MAX)
	_rail.custom_minimum_size.x = rail_w
	var inner := rail_w - 2.0 * DarkRelay.SP_4 - 12.0
	var cols := maxi(3, int((inner + DarkRelay.SP_2) / (TILE_MIN + DarkRelay.SP_2)))
	_grid.columns = cols
	var side := floorf((inner - DarkRelay.SP_2 * (cols - 1)) / cols)
	for t in _rows:
		t.get_node("Stack/Art").custom_minimum_size = Vector2(side, side)
	_hero.custom_minimum_size.y = clampf(win.y * 0.42, 260.0, 520.0)
	var icon := KEY_ICON if win.y >= 900.0 else KEY_ICON_SMALL
	if icon != _key_icon:
		_key_icon = icon
		_draw_ability()
	_name.add_theme_font_size_override("font_size", 44 if win.y < 900.0 else 60)
	_stats.add_theme_constant_override("h_separation", DarkRelay.SP_4 if win.x < 1600.0 else DarkRelay.SP_5)


# ------------------------------------------------------------ filters

## The Voyager matches every chip row and the search text.
func matches(d: ChampionData) -> bool:
	if _any_on("class") and not (_on("class", d.champion_class) or _on("class", d.secondary_class)):
		return false
	if not _row_ok("range", d.attack_style()):
		return false
	if not _row_ok("damage", damage_profile(d)):
		return false
	if not _row_ok("faction", d.faction):
		return false
	if _new_chip.button_pressed and not NewContent.is_new_voyager(d):
		return false
	var q := _search.text.strip_edges().to_lower()
	if q == "":
		return true
	var hay := [d.display_name, d.title, d.faction, d.champion_class, d.secondary_class, d.story_role]
	for e in d.inspection_entries():
		hay.append(e.display_name)
	for h in hay:
		if q in String(h).to_lower():
			return true
	return false


func _any_on(group: String) -> bool:
	for b in _chips[group].values():
		if b.button_pressed:
			return true
	return false


func _on(group: String, value: String) -> bool:
	var b: Button = _chips[group].get(value)
	return b != null and b.button_pressed


## True when no chip in `group` is on, or the one for `value` is.
func _row_ok(group: String, value: String) -> bool:
	return not _any_on(group) or _on(group, value)


## Turns `value`'s chip in `group` on or off ("class", "range", "damage",
## "faction"; or group "new").
func set_chip(group: String, value: String, on: bool) -> void:
	var b: Button = _new_chip if group == "new" else _chips[group].get(value)
	if b != null:
		b.button_pressed = on


## Clears the search box and every chip.
func clear_filters() -> void:
	for group in _chips:
		for b in _chips[group].values():
			b.set_pressed_no_signal(false)
	_new_chip.set_pressed_no_signal(false)
	_search.text = ""
	_apply_filter()


## Shows the tiles that pass the filters and search, keeping the Voyager on
## show if it is still listed.
func _apply_filter() -> void:
	if _new_chip == null:
		return
	_shown.clear()
	for i in _champions.size():
		var ok := matches(_champions[i])
		_rows[i].visible = ok
		if ok:
			_shown.append(i)
	_count.text = "%d Shown" % _shown.size() if _shown.size() != _champions.size() else "%d Voyagers" % _champions.size()
	var filtered := _search.text != "" or _new_chip.button_pressed
	for group in _chips:
		filtered = filtered or _any_on(group)
	_clear.disabled = not filtered
	_empty.visible = _shown.is_empty()
	if _shown.is_empty():
		return
	select(_selected if _shown.has(_selected) else _shown[0])


# ------------------------------------------------------------ selection

## Shows Voyager `i` (an index into champions()).
func select(i: int) -> void:
	if i < 0 or i >= _champions.size():
		return
	_selected = i
	for r in _rows.size():
		_style_row(r, r == i)
	var d: ChampionData = _champions[i]
	var cls_col := VoyagerSelectLayout.class_color(d)
	_preview.show_voyager(d, cls_col)
	_splash.texture = AbilityIcons.splash(d)
	_name.text = d.display_name.to_upper()
	var sub := PackedStringArray()
	if d.title != "":
		sub.append(_title_case(d.title))
	if d.story_role != "":
		sub.append(_title_case(d.story_role))
	_title.text = "  ·  ".join(sub)
	_title.visible = not sub.is_empty()
	for c in _tags.get_children():
		_tags.remove_child(c)
		c.queue_free()
	_tags.add_child(_tag(d.champion_class, cls_col))
	if d.secondary_class != "":
		_tags.add_child(_tag(d.secondary_class, VoyagerSelectLayout.CLASS_COLORS.get(d.secondary_class, DarkRelay.HULL_EDGE)))
	_tags.add_child(_tag(d.attack_style(), DarkRelay.HULL_EDGE))
	var dmg := damage_profile(d)
	var dmg_col: Color = {"Kinetic": DarkRelay.KINETIC_TEXT, "Energy": DarkRelay.ENERGY_TEXT}.get(dmg, DarkRelay.HULL_EDGE)
	_tags.add_child(_tag("%s Damage" % dmg, dmg_col))
	_tags.add_child(_tag(d.faction, ChampionSelect.FACTION_COLORS.get(d.faction, DarkRelay.HULL_EDGE)))
	if NewContent.is_new_voyager(d):
		_tags.add_child(NewContent.badge(DarkRelay.FS_SMALL))
	_lore.text = d.lore if d.lore != "" else "No records on file."
	_backstory.text = d.backstory if d.backstory != "" else "No records on file."
	_blurb.text = d.description
	_fill_stats(d)
	var sb := DarkRelay.window_style()
	sb.border_color = Color(d.color_tint, 0.55)
	sb.bg_color = DarkRelay.HULL.darkened(0.55)
	sb.set_content_margin_all(0)
	_detail_panel.add_theme_stylebox_override("panel", sb)
	_draw_ability()
	_grid_scroll.ensure_control_visible.call_deferred(_rows[i])


func _style_row(r: int, on: bool) -> void:
	var d: ChampionData = _champions[r]
	var sb := StyleBoxFlat.new()
	sb.bg_color = DarkRelay.INSET
	sb.border_color = d.color_tint if on else Color(DarkRelay.HULL_EDGE, 0.8)
	sb.set_border_width_all(2 if on else 1)
	sb.set_corner_radius_all(DarkRelay.R_CTL)
	sb.corner_detail = 1
	sb.set_content_margin_all(2 if on else 1)
	if on:
		sb.shadow_color = Color(d.color_tint, 0.45)
		sb.shadow_size = 8
	_rows[r].add_theme_stylebox_override("panel", sb)


## Base stats as value-over-label pairs in the hero.
func _fill_stats(d: ChampionData) -> void:
	for c in _stats.get_children():
		_stats.remove_child(c)
		c.queue_free()
	var ranged := "Melee" if d.attack_style() == "Melee" else "%s m" % AbilityText._n(d.attack_range)
	var resource := "Mana"
	var res_value := str(int(d.max_mana)) if d.max_mana > 0.0 else "None"
	if d.resource_kind == "shark_bar":
		resource = "Shark Bar"
		res_value = str(int(d.max_mana))
	var pairs := [
		["Health", str(int(d.max_hp))], [resource, res_value],
		["Attack", str(int(d.attack_damage))], ["Range", ranged],
		["K.Res", str(int(d.armor))], ["E.Res", str(int(d.energy_resist))],
		["Speed", AbilityText._n(d.move_speed)], ["Attack Speed", AbilityText._n(d.attack_speed)],
	]
	for p in pairs:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := DarkRelay.title_label(p[1], DarkRelay.FS_SUB, DarkRelay.SIGNAL)
		cell.add_child(v)
		cell.add_child(_label(p[0], DarkRelay.FS_SMALL, COL_KEY_OFF))
		_stats.add_child(cell)


## "Kinetic", "Energy" or "Mixed": what the Voyager's abilities mostly deal
## (auto-attacks are kinetic), so players know whether Kinetic Resist or
## Energy Resist stops them.
static func damage_profile(d: ChampionData) -> String:
	var share := d.energy_damage_share()
	if share >= 0.55:
		return "Energy"
	if share <= 0.3:
		return "Kinetic"
	return "Mixed"


## The portrait on tile `i` (for tests).
func _tile_portrait(i: int) -> TextureRect:
	return _rows[i].get_node("Stack/Art").get_child(0)


## The hero's subtitle and tag texts in one string, for tests.
func identity_text() -> String:
	var parts := [_title.text]
	for t in _tags.get_children():
		var l := t.get_child(0)
		if l is Label:
			parts.append(l.text)
	return "  ".join(parts)


## The Voyager on show.
func champion() -> ChampionData:
	return _champions[_selected] if _selected < _champions.size() else null


## Every Voyager the screen lists, sorted by name.
func champions() -> Array:
	return _champions


## Steps to the next (+1) or previous (-1) listed Voyager, wrapping around.
func step_champion(step: int) -> void:
	if _shown.is_empty():
		return
	var at := _shown.find(_selected)
	select(_shown[wrapi(at + step, 0, _shown.size())])


# ------------------------------------------------------------ abilities

## The passive (when the Voyager has one) then the abilities in key order.
func _entries() -> Array:
	var d := champion()
	return d.inspection_entries() if d != null else []


## Steps to the next (+1) or previous (-1) ability, wrapping around.
func cycle(step: int) -> void:
	var n := _entries().size()
	if n == 0:
		return
	_slot = wrapi(_slot + step, 0, n)
	if _tab != "Abilities":
		show_tab("Abilities")
	_draw_ability()


## The ability (AbilityData) or passive (PassiveData) on show.
func shown_entry():
	var entries := _entries()
	return entries[_slot] if _slot < entries.size() else null


func _show_slot(i: int) -> void:
	_slot = i
	_draw_ability()


func _free_children(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _draw_ability() -> void:
	var entries := _entries()
	_free_children(_keys)
	_free_children(_ranks)
	_free_children(_ability_talents)
	if entries.is_empty():
		_ability_title.text = ""
		_ability_body.text = ""
		_ability_cost.text = ""
		return
	_slot = clampi(_slot, 0, entries.size() - 1)
	var d := champion()
	var tint: Color = d.color_tint.lerp(DarkRelay.SIGNAL, 0.25)
	for i in entries.size():
		var b := Button.new()
		b.text = _key_of(entries[i])
		b.toggle_mode = true
		b.button_pressed = i == _slot
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(KEY_COL_W, _key_icon + 8)
		var icon := AbilityIcons.champion(d, entries[i])
		if icon != null:
			b.icon = icon
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", _key_icon)
		b.add_theme_constant_override("h_separation", DarkRelay.SP_3)
		b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		b.add_theme_font_override("font", DarkRelay.ui_font(700))
		b.add_theme_color_override("font_color", COL_KEY_OFF)
		b.add_theme_color_override("font_hover_color", COL_DIM)
		b.add_theme_color_override("font_pressed_color", tint)
		b.add_theme_color_override("font_hover_pressed_color", tint)
		b.add_theme_color_override("icon_normal_color", Color(1, 1, 1, 0.55))
		b.add_theme_color_override("icon_hover_color", Color(1, 1, 1, 0.85))
		var off := _chip_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0))
		off.set_content_margin_all(4)
		var on := _chip_box(Color(tint, 0.14), tint)
		on.set_border_width_all(2)
		on.set_content_margin_all(4)
		on.set_corner_radius_all(DarkRelay.R_CTL)
		b.add_theme_stylebox_override("normal", off)
		b.add_theme_stylebox_override("hover", _chip_box(Color(DarkRelay.BUTTON_HOVER, 0.6), Color(0, 0, 0, 0)))
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.tooltip_text = entries[i].display_name
		b.pressed.connect(_show_slot.bind(i))
		_keys.add_child(b)
	var e = entries[_slot]
	var body := ""
	var talent_key := ""
	if e is AbilityData:
		var a: AbilityData = e
		_ability_title.text = "%s  %s%s" % [_key_of(a), a.display_name, "  (Ultimate)" if a.key == "R" else ""]
		body = AbilityText.effect(a)
		var uses_mana := d.resource_kind == "mana" and d.max_mana > 0.0
		_ability_cost.text = AbilityText.cost_text(a, 0, uses_mana).replace("    ", "  ·  ")
		_fill_ranks(rank_rows(body, AbilityText.cost_text(a, 0, uses_mana)), tint)
		talent_key = _talent_key(a)
	else:
		_ability_title.text = "Passive  %s" % e.display_name
		var dmg_line := AbilityText.passive_damage_line(e)
		body = AbilityText.passive_text(e) + ("\n" + dmg_line if dmg_line != "" else "")
		_ability_cost.text = "Cooldown %s s" % AbilityText._n(e.cooldown) if e.cooldown > 0.0 else ""
		_fill_ranks(rank_rows(body, ""), tint)
		talent_key = "P"
	_ability_body.text = colored_numbers(body)
	_ability_title.add_theme_color_override("font_color", tint)
	var sb := StyleBoxEmpty.new()
	_ability_panel.add_theme_stylebox_override("panel", sb)
	var changes := _talents_for(talent_key)
	_ability_talent_head.text = ("Talents That Change " + e.display_name).to_upper()
	_ability_talent_head.visible = not changes.is_empty()
	for pair in changes:
		_ability_talents.add_child(_talent_card(pair[0], pair[1], tint, true))
	_fill_talents(tint)
	_fill_bonds(d)


## The talent tiers (the Voyager's own, or the default tree in
## data/leveling.tres), lowest level first.
func talent_tiers() -> Array:
	var d := champion()
	if d == null:
		return []
	return d.talents if not d.talents.is_empty() else LevelingRules.get_rules().default_talents


## [level, option] for each talent that changes the ability with `key`.
func _talents_for(key: String) -> Array:
	var out := []
	for t in talent_tiers():
		for opt in t.options:
			if key in opt.ability_keys():
				out.append([t.level, opt])
	return out


## "Name: what it does" for each talent that changes `key` (also read by
## tests and the hover card's wording checks).
func _talent_lines_for(key: String) -> PackedStringArray:
	var out := PackedStringArray()
	for pair in _talents_for(key):
		out.append("Talent (level %d) %s: %s" % [pair[0], pair[1].display_name, pair[1].text()])
	return out


## The names of the talents listed under the ability on show.
func shown_talent_names() -> PackedStringArray:
	var out := PackedStringArray()
	for card in _ability_talents.get_children():
		out.append(String(card.get_meta("talent", "")))
	return out


## A talent card: name, level (when `with_level`), what it does and, on the
## Talents tab, which ability it changes.
func _talent_card(level: int, opt, tint: Color, with_level: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.set_meta("talent", opt.display_name)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 240
	var sb := DarkRelay.inset_style()
	sb.set_content_margin_all(DarkRelay.SP_3)
	card.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_2)
	v.add_child(head)
	var nm := _label(opt.display_name, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	nm.add_theme_font_override("font", DarkRelay.ui_font(700))
	head.add_child(nm)
	var meta := PackedStringArray()
	if with_level:
		meta.append("Level %d" % level)
	else:
		var keys: Array = opt.ability_keys()
		if not keys.is_empty():
			meta.append("Changes " + ", ".join(keys.map(func(k): return "Passive" if k == "P" else String(k))))
	if not meta.is_empty():
		head.add_child(_label("·  " + "  ·  ".join(meta), DarkRelay.FS_SMALL, tint if not with_level else COL_KEY_OFF))
	var body := _wrapped(DarkRelay.FS_SMALL, COL_DIM)
	body.text = opt.text() if opt.has_method("text") else opt.description
	v.add_child(body)
	return card


## One row per talent level: the level, then each option's card.
func _fill_talents(tint: Color) -> void:
	_free_children(_talents)
	var tiers := talent_tiers()
	var most := 1
	for t in tiers:
		most = maxi(most, t.options.size())
	_talents.columns = 1 + most
	for t in tiers:
		var lv := DarkRelay.title_label("Level %d" % t.level, DarkRelay.FS_SUB, tint)
		lv.custom_minimum_size.x = 90
		lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_talents.add_child(lv)
		for i in most:
			if i < t.options.size():
				_talents.add_child(_talent_card(t.level, t.options[i], tint, false))
			else:
				_talents.add_child(Control.new())


## Each bond: the partner's portrait, the bond's name and partner, and what it does.
func _fill_bonds(d: ChampionData) -> void:
	_free_children(_bonds)
	var rows := []
	for bond in _all_bonds:
		if SynergyData._same(d, bond.champion_a) or SynergyData._same(d, bond.champion_b):
			rows.append(bond)
	rows.sort_custom(func(x, y) -> bool: return x.display_name < y.display_name)
	if rows.is_empty():
		_bonds.add_child(_label("No bonds yet.", DarkRelay.FS_BODY, COL_DIM))
		return
	for bond in rows:
		var partner: ChampionData = bond.champion_b if SynergyData._same(d, bond.champion_a) else bond.champion_a
		var row := HBoxContainer.new()
		row.set_meta("bond", "%s (with %s)" % [bond.display_name, partner.display_name])
		row.add_theme_constant_override("separation", DarkRelay.SP_3)
		var pic := AbilityIcons.rect(AbilityIcons.portrait(partner), 56)
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(pic)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2)
		row.add_child(v)
		var nm := _label("%s  ·  With %s" % [bond.display_name, partner.display_name], DarkRelay.FS_BODY, DarkRelay.SIGNAL)
		nm.add_theme_font_override("font", DarkRelay.ui_font(700))
		v.add_child(nm)
		var what := _wrapped(DarkRelay.FS_SMALL, COL_DIM)
		what.text = bond.description
		v.add_child(what)
		_bonds.add_child(row)


## "Name (with Partner)" for every bond listed, for tests.
func bonds_text() -> String:
	var out := PackedStringArray()
	for r in _bonds.get_children():
		if r.has_meta("bond"):
			out.append(r.get_meta("bond"))
	return "\n".join(out)


## Rank lists in ability text ("50 / 70 / 90 / 110 (+50% KIN) kinetic
## damage") turned into table rows: [label, values], plus the cost line's
## Mana and Cooldown. Rows with one value on a multi-rank table repeat it.
static func rank_rows(body: String, cost: String) -> Array:
	var rows := []
	var re := RegEx.new()
	re.compile("(\\d+(?:\\.\\d+)?%?(?: ?/ ?\\d+(?:\\.\\d+)?%?)+)( (?:s|m)\\b)?(?: \\(([^)]*)\\))?((?: [A-Za-z]+){0,4})")
	var used := {}
	for m in re.search_all(body):
		var values := PackedStringArray()
		for v in m.get_string(1).split("/"):
			values.append(v.strip_edges())
		# "20 / 25 / 30 / 35%": the % written once belongs to every rank.
		if values[-1].ends_with("%"):
			for i in values.size():
				if not values[i].ends_with("%"):
					values[i] += "%"
		var unit := m.get_string(2).strip_edges()
		var label := _rank_label(body, m.get_start(), m.get_string(4), unit)
		var ratio := m.get_string(3)
		if ratio.begins_with("+"):
			label += " (" + ratio + ")"
		var n := 2
		var base := label
		while used.has(label):
			label = "%s %d" % [base, n]
			n += 1
		used[label] = true
		if unit != "":
			for i in values.size():
				values[i] += " " + unit
		rows.append([label, Array(values)])
	for part in cost.split("    ", false):
		var words := part.strip_edges().split(" ", false, 1)
		if words.size() < 2:
			continue
		var vals: String = words[1]
		var unit := ""
		if vals.ends_with(" s"):
			vals = vals.trim_suffix(" s")
			unit = " s"
		var list := Array(vals.split(" / "))
		for i in list.size():
			list[i] = String(list[i]) + unit
		rows.append([words[0], list])
	var most := 1
	for r in rows:
		most = maxi(most, r[1].size())
	if most < 2:
		return []
	for r in rows:
		if r[1].size() == 1:
			var one = r[1][0]
			r[1] = []
			for i in most:
				r[1].append(one)
	return rows


const _STOP := ["and", "to", "for", "the", "of", "a", "an", "in", "on", "at", "by", "or", "if", "while", "as", "per", "that", "each", "with", "every", "from", "into", "after", "then", "its", "your", "you", "them", "it", "is", "are", "be", "this"]


## A row label from the words after a rank list ("bonus kinetic damage"),
## else the unit ("Duration" for s, "Distance" for m), else the word before it.
static func _rank_label(body: String, at: int, after: String, unit: String) -> String:
	var words := PackedStringArray()
	for w in after.strip_edges().split(" ", false):
		if w in _STOP:
			break
		words.append(w)
	if not words.is_empty():
		return _title_case(" ".join(words))
	if unit == "s":
		return "Duration"
	if unit == "m":
		return "Distance"
	var before := body.substr(0, at).strip_edges().split(" ", false)
	for i in range(before.size() - 1, -1, -1):
		var w := before[i].to_lower().trim_suffix(",")
		if w not in _STOP and w.is_valid_identifier():
			return _title_case(w)
	return "Value"


## The rank table: a header row (Rank 1 ...), then each row's label and values.
func _fill_ranks(rows: Array, tint: Color) -> void:
	_free_children(_ranks)
	_ranks.visible = not rows.is_empty()
	if rows.is_empty():
		return
	var n: int = rows[0][1].size()
	_ranks.columns = 1 + n
	_ranks.add_child(Control.new())
	for i in n:
		var h := DarkRelay.caps_label("Rank %d" % (i + 1))
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_ranks.add_child(h)
	for r in rows:
		var l := _label(r[0], DarkRelay.FS_SMALL, COL_DIM)
		l.custom_minimum_size.x = 150
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_ranks.add_child(l)
		for v in r[1]:
			var cell := PanelContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var sb := DarkRelay.inset_style(DarkRelay.R_CHIP)
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
			cell.add_theme_stylebox_override("panel", sb)
			var t := _label(String(v), DarkRelay.FS_BODY, DarkRelay.SIGNAL)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(t)
			_ranks.add_child(cell)


## Ability text as BBCode with rank lists and their ratios colored by what
## they scale with (KIN orange, NRG violet) and true damage in white.
static func colored_numbers(text: String) -> String:
	var safe := text.replace("[", "[lb]")
	var re := RegEx.new()
	re.compile("\\d+(?:\\.\\d+)?%?(?: ?/ ?\\d+(?:\\.\\d+)?%?)*(?: \\(\\+[^)]*\\))")
	var out := ""
	var last := 0
	for m in re.search_all(safe):
		var s := m.get_string()
		var col := DarkRelay.SIGNAL
		if "KIN" in s:
			col = DarkRelay.KINETIC_TEXT
		elif "NRG" in s:
			col = DarkRelay.ENERGY_TEXT
		var tail := safe.substr(m.get_end(), 14)
		if tail.begins_with(" true damage"):
			col = DarkRelay.TRUE_TEXT
		out += safe.substr(last, m.get_start() - last) + "[b][color=#%s]%s[/color][/b]" % [col.to_html(false), s]
		last = m.get_end()
	return out + safe.substr(last)


func _talent_key(a: AbilityData) -> String:
	for base in champion().abilities:
		if base != null and base.form_variant == a:
			return "C" + a.key
	return a.key


func _key_of(e) -> String:
	if not e is AbilityData:
		return "Passive"
	if e.brood_slot > 0:
		return e.key + str(e.brood_slot)
	var key := _talent_key(e)
	if key != e.key and e.kind in SharkbiteKit.KINDS:
		return "Jarvis " + e.key
	return key


# ------------------------------------------------------------ input

## Closes the screen (the main menu shows its buttons again).
func close() -> void:
	closed.emit()


func _on_row_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_search.release_focus()
		select(i)


## Shift + mouse wheel steps through abilities anywhere on the screen (the
## plain wheel scrolls the grid and the text). Esc and the search keys are
## read here, before the search box can swallow them.
func _input(event: InputEvent) -> void:
	# Settings opens over this screen without hiding it: leave its input alone.
	if not is_visible_in_tree() or Audio.settings_open():
		return
	if event is InputEventMouseButton and event.pressed and event.shift_pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle(-1)
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if _search.has_focus():
		if event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER:
			# First Esc leaves the box (a second one closes the screen).
			if event.physical_keycode == KEY_ESCAPE and _search.text != "":
				_search.text = ""
				_apply_filter()
			_search.release_focus()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode in [KEY_UP, KEY_DOWN]:
			step_champion(-1 if event.physical_keycode == KEY_UP else 1)
			get_viewport().set_input_as_handled()
		return
	if (event.physical_keycode == KEY_F and event.ctrl_pressed) or event.physical_keycode == KEY_SLASH:
		_search.grab_focus()
		_search.select_all()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("main_menu"):
		close()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed):
		return
	match event.physical_keycode:
		KEY_UP:
			step_champion(-1)
		KEY_DOWN:
			step_champion(1)
		KEY_LEFT:
			cycle(-1)
		KEY_RIGHT:
			cycle(1)
		_:
			return
	get_viewport().set_input_as_handled()
