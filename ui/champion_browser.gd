class_name ChampionBrowser
extends AccountPage
## The Collection's Voyagers tab, in two views.
##
## The card wall: every ChampionData in res://data/ (found the same way as
## Voyager select, so a new Voyager appears as soon as its .tres file exists)
## as a big art card. While some are locked they sit in three parts: Owned,
## Free and Unowned. Picking a card shows that Voyager in the drawer at the
## bottom, with its abilities and the Key button that opens it.
##
## A Voyager's own page (Open Full Page, Enter, or a second click on the card):
## the 3D pedestal (VoyagerPedestal, the same stage as Voyager select) in the
## middle; its name, tags, base stats, mastery and Key button on the left; its
## passive and Q / W / E / R with every rank's numbers (AbilityText, the same
## text the in-match tooltips use), talents, bonds and skins on the right; and
## the others in a strip along the bottom. A skin picked there shows on the
## model before it is worn.
##
## One bar goes with both views: a search box, the Owned / Free / Unowned chips
## and more chips (class, range, damage, faction, new) behind Filters. Chips in
## one row are "any of"; rows combine, so Assassin + Mage + Melee lists melee
## assassins and melee mages. No chip on in a row means that row doesn't filter.
##
## On the wall the arrow keys move between cards. On a page Left / Right change
## Voyager, and Up / Down, the ability rows or Shift + mouse wheel (as on the
## Voyager select hover card) step through the abilities. Ctrl + F (or /) jumps
## to the search box. Esc clears the search box first, then goes back to the
## wall, then closes the Collection.
##
## Fits a 1280x720 window and grows with larger ones; long text scrolls. What
## is owned comes from the account service (AccountProgress); without an answer
## every Voyager shows as open.

const COL_DIM := DarkRelay.TEXT_2
const COL_KEY_OFF := DarkRelay.TEXT_3
## Smallest width of a card on the wall; as many fit in a row as this allows.
const CARD_MIN := 138.0
const RANGES := ["Melee", "Ranged"]
const DAMAGES := ["Kinetic", "Energy", "Mixed"]
const FACTIONS := ["Halcyon", "Kestrel", "Drifter", "Home"]
## Lore tab left out until every Voyager's lore is fleshed out (Ryan 12/20).
const TABS := ["Abilities", "Talents", "Bonds"]
## The wall's parts, and which part each AccountProgress.access() goes in.
const PARTS := ["Owned", "Free", "Unowned"]
const PART_OF := {"owned": "Owned", "rotation": "Free", "new": "Free", "locked": "Unowned"}
## Pages at least this tall get the bigger name, icons and strip.
const ROOMY_FROM := 720.0
const NAME_SIZE := 72
const NAME_SIZE_SMALL := 48
## From this width on the filter bar and the drawer have room for big words.
const WIDE_FROM := 1300.0
## Below it the drawer's ability icons take the place of the Voyager's title.
const FOLD_UNDER := 1400.0
const KEY_ICON := 44
const KEY_ICON_SMALL := 32
const STRIP_W := 92.0
const STRIP_W_SMALL := 78.0

var _champions: Array = []
## Indices into _champions of the cards the filters show, in wall order.
var _shown: Array = []
## One big card and one strip tile per Voyager, in _champions order.
var _cards: Array[VoyagerCard] = []
var _tiles: Array[VoyagerCard] = []
## Each Voyager's part of the wall (PARTS), in _champions order.
var _part: Array = []
var _selected := 0
## The player picked it. Until then the first one listed shows.
var _chosen := false
## Counts _scroll_to_pick calls.
var _scrolls := 0
## Index into _entries() of the ability on show. Kept when the Voyager
## changes, so you can compare everyone's Q (or passive) quickly.
var _slot := 0
## Filter chips by row: {"class": {"Mage": Button, ...}, "range": ..., ...}.
var _chips := {}
var _new_chip: Button
var _all_chip: Button

## What stands behind a Voyager's page. The Collection moves it behind its top
## bar, so it fills the window.
var backdrop: Control
var _glow: GradientTexture2D
var _splash: TextureRect
var _stats_shade: TextureRect

var _bar: VBoxContainer
var _to_wall: Button
var _search: LineEdit
var _count: Label
var _clear: Button
var _filters: HFlowContainer
var _filters_button: Button
var _own_row: HBoxContainer

var _wall: VBoxContainer
var _grid_scroll: ScrollContainer
## By part (PARTS): its heading and its cards.
var _heads := {}
var _grids := {}
var _empty: Label
var _drawer: PanelContainer
var _drawer_face: TextureRect
var _drawer_name: Label
var _drawer_title: Label
var _drawer_tags: HBoxContainer
var _drawer_words: VBoxContainer
var _drawer_icons: HBoxContainer
var _drawer_side: HBoxContainer
var _to_page: Button

var _page: VBoxContainer
var _ident: VBoxContainer
var _preview: VoyagerPedestal
var _art_toggle: Button
var _name: Label
var _title: Label
var _tags: HFlowContainer
var _stats: GridContainer
var _kit: VBoxContainer
var _text_scroll: ScrollContainer
var _strip_scroll: ScrollContainer
var _strip: HBoxContainer
var _all_bonds: Array
var _bonds: VBoxContainer
## One row for each ability, and its button; the one on show holds `_ability`.
var _keys: VBoxContainer
var _key_buttons: Array[Button] = []
var _ability: VBoxContainer
var _ability_body: RichTextLabel
var _ability_cost: Label
## The ability on show's numbers by rank.
var _ranks: GridContainer
var _ability_talent_head: Label
## Cards for the talents that change the ability on show.
var _ability_talents: VBoxContainer
## The Talents tab: each talent level, then its options.
var _talents: VBoxContainer
var _tab := "Abilities"
var _tab_buttons := {}
var _tab_pages := {}
## Ability icon size for the window (KEY_ICON, or KEY_ICON_SMALL in a short one).
var _key_icon := KEY_ICON_SMALL
## Whether the Voyager is the player's, over its name.
var _own_tag: HBoxContainer
## The Key button and how the last change went, in whichever view is open.
var _deed: VBoxContainer
var _open: Button
## True after the first press on the Key button: the next one spends it.
var _asked := false
var _mastery: Label
var _mastery_bar: XpBar
## The look on the model, which can be one the player doesn't have.
var _look := ""
var _asked_look := false
## What the player wore on the Voyager on show when it was last drawn.
var _worn := ""
var _skin_scroll: ScrollContainer
var _skin_cards: HBoxContainer
var _skin_act: HBoxContainer
var _skin_action: Button
var _skin_hint: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_champions = ChampionSelect.find_champions()
	_all_bonds = Synergies.load_all()
	_build()
	_show_state()
	_layout.call_deferred()
	resized.connect(_layout)
	visibility_changed.connect(_show_backdrop)


func _build() -> void:
	_build_backdrop()
	_build_bar()
	_build_deed()
	_build_wall()
	_build_page()
	show_splash(false)
	show_wall()


## Opens the card wall.
func show_wall() -> void:
	_page.hide()
	_wall.show()
	_to_wall.hide()
	_move(_bar, _wall, 0)
	_move(_deed, _drawer_side, 0)
	_filters_button.button_pressed = false
	_show_backdrop()
	_scroll_to_pick()


## Opens the picked Voyager's own page.
func show_page() -> void:
	_chosen = true
	_wall.hide()
	_page.show()
	_to_wall.show()
	_move(_bar, _page, 1)
	_move(_deed, _ident, -1)
	_filters_button.button_pressed = false
	_show_backdrop()
	_draw_page()
	_scroll_to_pick()


## A Voyager's own page is open, not the wall.
func on_page() -> bool:
	return _page.visible


static func _move(what: Control, to: Control, at: int) -> void:
	if what.get_parent() != to:
		if what.get_parent() != null:
			what.get_parent().remove_child(what)
		to.add_child(what)
	to.move_child(what, at)


func _show_backdrop() -> void:
	if is_instance_valid(backdrop):
		backdrop.visible = _page.visible and is_visible_in_tree()


# ------------------------------------------------------------ both views

## A glow in the Voyager's color that fades to the dark at the edges, with the
## splash art over it when that is on.
func _build_backdrop() -> void:
	backdrop = Control.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.clip_contents = true
	add_child(backdrop)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_glow = GradientTexture2D.new()
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.42)
	_glow.fill_to = Vector2(1.0, 0.42)
	_glow.width = 256
	_glow.height = 256
	var glow := TextureRect.new()
	glow.texture = _glow
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(glow)
	_splash = TextureRect.new()
	_splash.name = "Splash"
	_splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(_splash)
	_stats_shade = _fade(Vector2.ZERO, Vector2.RIGHT, [0.0, 1.0], [0.78, 0.0])
	_stats_shade.name = "StatsShade"
	_stats_shade.anchor_right = 0.0
	_splash.add_child(_stats_shade)
	# Dark where the words are: both sides, the top bar and the strip.
	backdrop.add_child(_fade(Vector2(0, 0), Vector2(1, 0), [0.0, 0.34, 0.64, 0.74, 1.0], [0.85, 0.0, 0.0, 0.55, 0.85]))
	backdrop.add_child(_fade(Vector2(0, 0), Vector2(0, 1), [0.0, 0.05, 0.16, 0.66, 0.84, 1.0], [0.9, 0.7, 0.0, 0.0, 0.92, 1.0]))


## The search box, the Owned / Free / Unowned chips and the other filters.
func _build_bar() -> void:
	_bar = VBoxContainer.new()
	_bar.name = "Bar"
	_bar.add_theme_constant_override("separation", DarkRelay.SP_2)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", DarkRelay.SP_2)
	_bar.add_child(line)
	_to_wall = _button("All Voyagers", show_wall)
	_to_wall.name = "AllVoyagers"
	_to_wall.custom_minimum_size.y = DarkRelay.H_LG
	_to_wall.focus_mode = Control.FOCUS_NONE
	_to_wall.tooltip_text = "Back to the cards (Esc)"
	line.add_child(_to_wall)
	_search = LineEdit.new()
	_search.clear_button_enabled = true
	# Click (or Ctrl + F, /) only: arrow keys with nothing focused must step
	# Voyagers and abilities, not focus the box.
	_search.focus_mode = Control.FOCUS_CLICK
	_search.custom_minimum_size.y = DarkRelay.H_LG
	_search.tooltip_text = "Ctrl + F or / to type here, Up / Down to change Voyager"
	_search.text_changed.connect(func(_t: String) -> void: _apply_filter())
	line.add_child(_search)
	_own_row = HBoxContainer.new()
	_own_row.add_theme_constant_override("separation", 6)
	line.add_child(_own_row)
	_all_chip = _chip("All", 14.0)
	_all_chip.toggled.disconnect(_on_chip)
	_all_chip.pressed.connect(_show_all_parts)
	_own_row.add_child(_all_chip)
	_chips["own"] = {}
	for part: String in PARTS:
		var b := _chip(part, 14.0)
		_own_row.add_child(b)
		_chips["own"][part] = b
	for b: Button in _own_row.get_children():
		b.custom_minimum_size = Vector2(DarkRelay.H_LG, DarkRelay.H_LG)
	_filters_button = Button.new()
	_filters_button.text = "Filters"
	_filters_button.toggle_mode = true
	_filters_button.focus_mode = Control.FOCUS_NONE
	_filters_button.custom_minimum_size.y = DarkRelay.H_LG
	_filters_button.toggled.connect(func(on: bool) -> void: _filters.visible = on)
	line.add_child(_filters_button)
	_clear = Button.new()
	_clear.text = "Clear Filters"
	_clear.focus_mode = Control.FOCUS_NONE
	_clear.custom_minimum_size.y = DarkRelay.H_LG
	_clear.pressed.connect(clear_filters)
	line.add_child(_clear)
	_count = _label("", DarkRelay.FS_BODY, COL_DIM)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.clip_text = true
	line.add_child(_count)
	_filters = HFlowContainer.new()
	_filters.add_theme_constant_override("h_separation", DarkRelay.SP_5)
	_filters.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	_filters.hide()
	_bar.add_child(_filters)
	_chip_row(_filters, "Class", "class", _classes())
	_chip_row(_filters, "Range", "range", RANGES)
	_chip_row(_filters, "Damage", "damage", DAMAGES)
	var fac_row := _chip_row(_filters, "Faction", "faction", FACTIONS)
	_new_chip = _chip("New")
	_new_chip.tooltip_text = "Only Voyagers added recently"
	fac_row.add_child(_new_chip)


## The Key button and the line under it.
func _build_deed() -> void:
	_deed = VBoxContainer.new()
	_deed.name = "Deed"
	_deed.alignment = BoxContainer.ALIGNMENT_CENTER
	_deed.add_theme_constant_override("separation", DarkRelay.SP_1)
	_open = _button("", _on_open)
	_open.name = "OpenVoyager"
	_open.focus_mode = Control.FOCUS_NONE
	_open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_open.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	DarkRelay.make_primary(_open)
	_deed.add_child(_open)
	_status = _wrapped(DarkRelay.FS_SMALL, DarkRelay.WARN)
	_status.custom_minimum_size.x = 250
	_status.hide()
	_deed.add_child(_status)


## A labelled row of toggle chips, one per value; returns the row.
func _chip_row(parent: Control, caption: String, group: String, values: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	row.add_child(_label(caption, DarkRelay.FS_SMALL, COL_DIM))
	_chips[group] = {}
	for v in values:
		var b := _chip(v)
		row.add_child(b)
		_chips[group][v] = b
	return row


func _chip(text: String, side := 10.0) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = DarkRelay.H_SM
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.add_theme_font_override("font", DarkRelay.ui_font(600))
	var off := _chip_box(DarkRelay.BUTTON_FILL, DarkRelay.HULL_EDGE, side)
	var on := _chip_box(DarkRelay.UI_LINE, Color("9BE2FF"), side)
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", _chip_box(DarkRelay.BUTTON_HOVER, Color(DarkRelay.UI_LINE, 0.6), side))
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", COL_DIM)
	b.add_theme_color_override("font_hover_color", DarkRelay.SIGNAL)
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color("06121E"))
	b.toggled.connect(_on_chip)
	return b


func _chip_box(fill: Color, border: Color, side := 10.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(DarkRelay.R_CHIP)
	box.corner_detail = 1
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


func _on_chip(_on: bool) -> void:
	_apply_filter()


## The All chip: every part of the wall again.
func _show_all_parts() -> void:
	for b: Button in _chips["own"].values():
		b.set_pressed_no_signal(false)
	_apply_filter()


## Every Voyager class in the roster, sorted.
func _classes() -> Array:
	var out := []
	for d in _champions:
		if not out.has(d.champion_class):
			out.append(d.champion_class)
	out.sort()
	return out


# ------------------------------------------------------------ the wall

func _build_wall() -> void:
	_wall = VBoxContainer.new()
	_wall.name = "Wall"
	_wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wall.add_theme_constant_override("separation", DarkRelay.SP_3)
	add_child(_wall)
	_grid_scroll = ScrollContainer.new()
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_wall.add_child(_grid_scroll)
	# Room for a picked card's glow, which the scroll area would cut off.
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	pad.add_theme_constant_override("margin_right", DarkRelay.SP_4)
	_grid_scroll.add_child(pad)
	var grid_box := VBoxContainer.new()
	grid_box.add_theme_constant_override("separation", DarkRelay.SP_2)
	pad.add_child(grid_box)
	for part: String in PARTS:
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", DarkRelay.SP_3)
		head.add_child(DarkRelay.title_label(part, DarkRelay.FS_TITLE, DarkRelay.SIGNAL))
		for font_size: int in [DarkRelay.FS_BODY, DarkRelay.FS_SMALL]:
			var l := _label("", font_size, COL_DIM)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(l)
		grid_box.add_child(head)
		_heads[part] = head
		var grid := GridContainer.new()
		grid.add_theme_constant_override("h_separation", DarkRelay.SP_3)
		grid.add_theme_constant_override("v_separation", DarkRelay.SP_3)
		grid_box.add_child(grid)
		_grids[part] = grid
	for i in _champions.size():
		var card := VoyagerCard.make(_champions[i], true)
		card.pressed.connect(_on_card.bind(i))
		_grids["Owned"].add_child(card)
		_cards.append(card)
		_part.append("Owned")
	_empty = _label("No Voyager matches. Clear a filter or the search.", DarkRelay.FS_BODY, COL_DIM)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.visible = false
	grid_box.add_child(_empty)
	_build_drawer()


## The picked Voyager along the bottom of the wall.
func _build_drawer() -> void:
	_drawer = PanelContainer.new()
	_drawer.name = "Drawer"
	_wall.add_child(_drawer)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", DarkRelay.SP_5)
	_drawer.add_child(line)
	_drawer_face = TextureRect.new()
	_drawer_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drawer_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_drawer_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_drawer_face)
	_drawer_words = VBoxContainer.new()
	_drawer_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_drawer_words.add_theme_constant_override("separation", 0)
	line.add_child(_drawer_words)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DarkRelay.SP_4)
	_drawer_words.add_child(top)
	_drawer_name = DarkRelay.title_label("", DarkRelay.FS_DISPLAY, DarkRelay.SIGNAL)
	_drawer_name.add_theme_font_override("font", DarkRelay.display_font(true))
	top.add_child(_drawer_name)
	_drawer_tags = HBoxContainer.new()
	_drawer_tags.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_drawer_tags.add_theme_constant_override("separation", 6)
	top.add_child(_drawer_tags)
	_drawer_title = _label("", DarkRelay.FS_BODY, COL_DIM)
	_drawer_words.add_child(_drawer_title)
	_drawer_icons = HBoxContainer.new()
	_drawer_icons.add_theme_constant_override("separation", DarkRelay.SP_2)
	line.add_child(_drawer_icons)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	_drawer_side = HBoxContainer.new()
	_drawer_side.add_theme_constant_override("separation", DarkRelay.SP_4)
	line.add_child(_drawer_side)
	_to_page = _button("Open Full Page", show_page)
	_to_page.name = "OpenPage"
	_to_page.focus_mode = Control.FOCUS_NONE
	_to_page.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_to_page.tooltip_text = "Its model, abilities, talents, bonds and skins (Enter, or click the card again)"
	_drawer_side.add_child(_to_page)
	var end := Control.new()
	_drawer_side.add_child(end)


func _draw_drawer() -> void:
	var d := champion()
	if d == null:
		return
	var style := DarkRelay.window_style()
	style.border_color = Color(d.color_tint, 0.8)
	# Square where the portrait touches the frame.
	style.corner_radius_top_left = 0
	style.corner_radius_bottom_left = 0
	style.set_content_margin_all(1)
	_drawer.add_theme_stylebox_override("panel", style)
	_drawer_face.texture = AbilityIcons.portrait(d)
	_drawer_name.text = d.display_name.to_upper()
	_drawer_title.text = _title_case(d.title)
	_free_children(_drawer_tags)
	_drawer_tags.add_child(_tag(d.champion_class, VoyagerSelectLayout.class_color(d)))
	if _own_row.visible:
		_drawer_tags.add_child(_access_tag(d))
	_free_children(_drawer_icons)
	for e in ([d.passive] if d.passive != null else []) + d.abilities:
		var pic := AbilityIcons.rect(AbilityIcons.champion(d, e), 32 if _drawer_icons.get_parent() == _drawer_words else 48)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_STOP
		pic.tooltip_text = "%s  %s\n%s" % [_key_of(e), e.display_name, AbilityText.effect(e) if e is AbilityData else AbilityText.passive_text(e)]
		_drawer_icons.add_child(pic)


## A second click on the picked card opens its page.
func _on_card(i: int) -> void:
	_search.release_focus()
	if _chosen and i == _selected:
		show_page()
	else:
		select(i)


## Loads the art of the cards on screen, one each frame, so opening the wall
## never waits for all of it.
func _process(_delta: float) -> void:
	if not _grid_scroll.is_visible_in_tree():
		return
	var window := _grid_scroll.get_global_rect().grow(140.0)
	for i: int in _shown:
		if _cards[i].art() == null and window.intersects(_cards[i].get_global_rect()):
			_cards[i].load_art()
			return


# ------------------------------------------------------------ a Voyager's page

func _build_page() -> void:
	_page = VBoxContainer.new()
	_page.name = "Page"
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_theme_constant_override("separation", DarkRelay.SP_2)
	add_child(_page)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", DarkRelay.SP_4)
	_page.add_child(body)
	_build_identity(body)
	var middle := Control.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(middle)
	_preview = VoyagerPedestal.new()
	_preview.name = "Pedestal"
	_preview.max_pixels = Vector2i(1600, 1300)
	_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.add_child(_preview)
	_art_toggle = Button.new()
	_art_toggle.name = "ArtToggle"
	_art_toggle.text = "Splash Art"
	_art_toggle.toggle_mode = true
	_art_toggle.focus_mode = Control.FOCUS_NONE
	_art_toggle.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_art_toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_art_toggle.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_art_toggle.custom_minimum_size.y = DarkRelay.H_SM
	_art_toggle.toggled.connect(show_splash)
	middle.add_child(_art_toggle)
	_kit = VBoxContainer.new()
	_kit.name = "Kit"
	_kit.add_theme_constant_override("separation", DarkRelay.SP_2)
	body.add_child(_kit)
	_build_kit()
	_build_skins()
	_strip_scroll = ScrollContainer.new()
	_strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(_strip_scroll)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	_strip_scroll.add_child(pad)
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", DarkRelay.SP_2)
	pad.add_child(_strip)
	for i in _champions.size():
		var tile := VoyagerCard.make(_champions[i], false)
		tile.pressed.connect(func() -> void:
			_search.release_focus()
			select(i))
		_strip.add_child(tile)
		_tiles.append(tile)


## The left side: lock or "Owned", name, title, tags, base stats and mastery.
## The Key button goes under them.
func _build_identity(parent: Control) -> void:
	_ident = VBoxContainer.new()
	_ident.name = "Identity"
	_ident.alignment = BoxContainer.ALIGNMENT_CENTER
	_ident.add_theme_constant_override("separation", DarkRelay.SP_3)
	parent.add_child(_ident)
	_ident.item_rect_changed.connect(_fit_stats_shade)
	item_rect_changed.connect(_fit_stats_shade)
	_own_tag = HBoxContainer.new()
	_ident.add_child(_own_tag)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	_ident.add_child(names)
	_name = DarkRelay.title_label("", NAME_SIZE, DarkRelay.SIGNAL)
	_name.add_theme_font_override("font", DarkRelay.display_font(true))
	names.add_child(_name)
	_title = _wrapped(DarkRelay.FS_SUB, COL_DIM)
	names.add_child(_title)
	_tags = HFlowContainer.new()
	_tags.add_theme_constant_override("h_separation", 6)
	_tags.add_theme_constant_override("v_separation", 6)
	_ident.add_child(_tags)
	_stats = GridContainer.new()
	_stats.columns = 4
	_stats.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	_stats.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	_ident.add_child(_stats)
	var mastery := VBoxContainer.new()
	mastery.add_theme_constant_override("separation", DarkRelay.SP_1)
	_ident.add_child(mastery)
	_mastery = _wrapped(DarkRelay.FS_SMALL, DarkRelay.CRIT_SPELL)
	mastery.add_child(_mastery)
	_mastery_bar = XpBar.new()
	mastery.add_child(_mastery_bar)


## The right side: Abilities, Talents and Bonds tabs. Abilities lists the
## passive and every key; the one picked opens with its cost, text, a table of
## its numbers by rank and the talents that change it.
func _build_kit() -> void:
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", DarkRelay.SP_5)
	_kit.add_child(tabs)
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
		b.add_theme_color_override("font_color", COL_DIM)
		b.add_theme_color_override("font_hover_color", DarkRelay.SIGNAL)
		for c in ["font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, DarkRelay.SIGNAL)
		b.pressed.connect(show_tab.bind(t))
		tabs.add_child(b)
		_tab_buttons[t] = b
	_text_scroll = ScrollContainer.new()
	_text_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_kit.add_child(_text_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", DarkRelay.SP_3)
	_text_scroll.add_child(pad)

	_keys = VBoxContainer.new()
	_keys.add_theme_constant_override("separation", 6)
	pad.add_child(_keys)
	_tab_pages["Abilities"] = _keys
	_ability = VBoxContainer.new()
	_ability.add_theme_constant_override("separation", DarkRelay.SP_2)
	_ability_cost = _wrapped(DarkRelay.FS_SMALL, COL_DIM)
	_ability.add_child(_ability_cost)
	_ability_body = RichTextLabel.new()
	_ability_body.bbcode_enabled = true
	_ability_body.fit_content = true
	_ability_body.scroll_active = false
	_ability_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_body.add_theme_font_size_override("normal_font_size", DarkRelay.FS_BODY)
	_ability_body.add_theme_font_size_override("bold_font_size", DarkRelay.FS_BODY)
	_ability_body.add_theme_font_override("bold_font", DarkRelay.ui_font(650))
	_ability_body.add_theme_color_override("default_color", DarkRelay.SIGNAL)
	_ability_body.add_theme_constant_override("line_separation", 3)
	_ability.add_child(_ability_body)
	_ranks = GridContainer.new()
	_ranks.name = "Ranks"
	_ranks.add_theme_constant_override("h_separation", 3)
	_ranks.add_theme_constant_override("v_separation", 3)
	_ability.add_child(_ranks)
	_ability_talent_head = _heading("")
	_ability_talent_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability.add_child(_ability_talent_head)
	_ability_talents = VBoxContainer.new()
	_ability_talents.add_theme_constant_override("separation", 6)
	_ability.add_child(_ability_talents)

	_talents = VBoxContainer.new()
	_talents.add_theme_constant_override("separation", DarkRelay.SP_2)
	pad.add_child(_talents)
	_tab_pages["Talents"] = _talents

	_bonds = VBoxContainer.new()
	_bonds.add_theme_constant_override("separation", DarkRelay.SP_3)
	pad.add_child(_bonds)
	_tab_pages["Bonds"] = _bonds
	show_tab("Abilities")


## Under the kit: a card for each look, then what to do with the one on the
## model when it isn't the one worn.
func _build_skins() -> void:
	var head := _heading("SKINS")
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	head.tooltip_text = "Skins change how a Voyager looks, never how strong they are."
	_kit.add_child(head)
	_skin_scroll = ScrollContainer.new()
	_skin_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_kit.add_child(_skin_scroll)
	_skin_cards = HBoxContainer.new()
	_skin_cards.add_theme_constant_override("separation", DarkRelay.SP_2)
	_skin_scroll.add_child(_skin_cards)
	_skin_act = HBoxContainer.new()
	_skin_act.add_theme_constant_override("separation", DarkRelay.SP_3)
	_kit.add_child(_skin_act)
	_skin_hint = _wrapped(DarkRelay.FS_SMALL, COL_DIM)
	_skin_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skin_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skin_act.add_child(_skin_hint)
	_skin_action = _button("", _on_skin_action)
	_skin_action.name = "SkinAction"
	_skin_action.focus_mode = Control.FOCUS_NONE
	_skin_action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skin_act.add_child(_skin_action)


## Shows one kit tab (TABS).
func show_tab(tab: String) -> void:
	if not _tab_pages.has(tab):
		return
	_tab = tab
	for t in _tab_pages:
		_tab_pages[t].visible = t == tab
	for t in _tab_buttons:
		_tab_buttons[t].set_pressed_no_signal(t == tab)
	_text_scroll.scroll_vertical = 0


## The kit tab on show.
func current_tab() -> String:
	return _tab


## The backdrop spans the whole screen, including the Collection sidebar.
func _fit_stats_shade() -> void:
	var edge := _ident.get_global_rect().end.x - _splash.global_position.x
	var width := maxf(1.0, edge + 96.0)
	_stats_shade.offset_right = width
	(_stats_shade.texture as GradientTexture2D).fill_from.x = edge / width


## Shows the splash art with the 3D model hidden (`on`), or the model on its
## pedestal in its color's glow.
func show_splash(on: bool) -> void:
	if _art_toggle.button_pressed != on:
		_art_toggle.set_pressed_no_signal(on)
	_art_toggle.text = "3D Model" if on else "Splash Art"
	_art_toggle.tooltip_text = "Show the 3D model on its pedestal" if on else "Show the splash art instead of the 3D model"
	_preview.visible = not on
	_splash.visible = on


## Sizes the cards, the drawer and the page's sides to the window.
func _layout() -> void:
	if _wall == null:
		return
	var inner := size.x - 6.0 - DarkRelay.SP_4 - 10.0
	var cols := maxi(3, int((inner + DarkRelay.SP_3) / (CARD_MIN + DarkRelay.SP_3)))
	for grid: GridContainer in _grids.values():
		grid.columns = cols
	var wide := floorf((inner - DarkRelay.SP_3 * (cols - 1)) / cols)
	for card in _cards:
		card.set_width(wide)
	var roomy := size.y >= ROOMY_FROM
	_drawer_face.custom_minimum_size = Vector2.ONE * (102.0 if roomy else 84.0)
	var big := size.x >= WIDE_FROM
	for b: Button in [_to_wall, _filters_button, _clear] + _own_row.get_children():
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB if big else DarkRelay.FS_BODY)
	_search.add_theme_font_size_override("font_size", DarkRelay.FS_SUB if big else DarkRelay.FS_BODY)
	_search.custom_minimum_size.x = clampf(size.x * 0.23, 180.0, 370.0)
	_search.placeholder_text = "Search Voyagers, abilities or factions" if _search.custom_minimum_size.x >= 350.0 else "Search Voyagers"
	_open.custom_minimum_size = Vector2(230, 60) if big else Vector2(180, 56)
	_to_page.custom_minimum_size = Vector2(260, 60) if big else Vector2(190, 56)
	_to_page.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE if big else DarkRelay.FS_SUB)
	var fold := size.x < FOLD_UNDER
	if fold != (_drawer_icons.get_parent() == _drawer_words):
		_move(_drawer_icons, _drawer_words if fold else _drawer_words.get_parent(), 2)
		_drawer_title.visible = not fold
		_draw_drawer()
	_ident.custom_minimum_size.x = clampf(size.x * 0.23, 296.0, 440.0)
	_kit.custom_minimum_size.x = clampf(size.x * 0.26, 372.0, 520.0)
	for tile in _tiles:
		tile.set_width(STRIP_W if roomy else STRIP_W_SMALL)
	var icon := KEY_ICON if roomy else KEY_ICON_SMALL
	if icon != _key_icon:
		_key_icon = icon
		_draw_ability()
	_fit_name()
	_fill_skins()
	_scroll_to_pick()


## The biggest name that fits over the stats.
func _fit_name() -> void:
	var font := _name.get_theme_font("font")
	var px := NAME_SIZE if size.y >= ROOMY_FROM else NAME_SIZE_SMALL
	while px > 24 and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > _ident.custom_minimum_size.x:
		px -= 2
	_name.add_theme_font_size_override("font_size", px)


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


func _heading(text: String) -> Label:
	var l := DarkRelay.caps_label(text, DarkRelay.UI_LINE)
	l.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	return l


## A small tag chip (class, range, damage, faction).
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


func _lock_mark() -> TextureRect:
	var lock := TextureRect.new()
	lock.texture = DarkRelay.glyph_icon("lock")
	lock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lock


## "Owned", "Unowned", "Free This Week" or "New · Free For Now" for Voyager `d`.
func _access_tag(d: ChampionData) -> PanelContainer:
	var access := AccountProgress.access(AccountProgress.voyager_id(d))
	var words: String = {"rotation": "Free This Week", "new": "New · Free For Now", "locked": "Unowned"}.get(access, "Owned")
	return _tag(words, {"locked": DarkRelay.WARN, "owned": DarkRelay.GOOD}.get(access, DarkRelay.UI_LINE))


# ------------------------------------------------------------ filters

## The Voyager matches every chip row and the search text.
func matches(d: ChampionData) -> bool:
	if _own_row.visible and not _row_ok("own", _part[_champions.find(d)]):
		return false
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


## Shows the cards that pass the filters and search, keeping the Voyager on
## show if it is still listed. `keep` leaves it on show even when it isn't: a
## Voyager opened with a Key while the Unowned chip is on.
func _apply_filter(keep := false) -> void:
	if _new_chip == null:
		return
	_shown.clear()
	for part: String in PARTS:
		var in_part := 0
		var listed := _shown.size()
		for i in _champions.size():
			if _part[i] != part:
				continue
			in_part += 1
			_cards[i].visible = matches(_champions[i])
			_tiles[i].visible = _cards[i].visible
			if _cards[i].visible:
				_shown.append(i)
		_heads[part].get_child(1).text = str(in_part)
		_heads[part].visible = _own_row.visible and _shown.size() > listed
		_grids[part].visible = _shown.size() > listed
	var open := _part.count("Owned") + _part.count("Free")
	if _shown.is_empty():
		_count.text = "No Voyager Matches"
	elif _shown.size() != _champions.size():
		_count.text = "%d Shown" % _shown.size()
	elif _own_row.visible:
		_count.text = "%d Of %d Open To You" % [open, _champions.size()]
	else:
		_count.text = "%d Voyagers" % _champions.size()
	var behind := int(_new_chip.button_pressed)
	for group in _chips:
		if group != "own":
			behind += _chips[group].values().filter(func(b: Button) -> bool: return b.button_pressed).size()
	_filters_button.text = "Filters" if behind == 0 else "Filters (%d)" % behind
	_all_chip.set_pressed_no_signal(not _any_on("own"))
	_clear.disabled = _search.text == "" and behind == 0 and not _any_on("own")
	_empty.visible = _shown.is_empty()
	_drawer.visible = not _shown.is_empty()
	if _shown.is_empty():
		return
	if not _chosen or not (keep or _shown.has(_selected)):
		_pick(_shown[0])
	else:
		_scroll_to_pick()


# ------------------------------------------------------------ selection

## Shows Voyager `i` (an index into champions()).
func select(i: int) -> void:
	_chosen = true
	_pick(i)


func _pick(i: int) -> void:
	if i < 0 or i >= _champions.size():
		return
	if _selected != i:
		_say("")
	_selected = i
	_asked = false
	_asked_look = false
	for c in _cards.size():
		_cards[c].show_picked(c == i)
		_tiles[c].show_picked(c == i)
	_worn = AccountProgress.worn_skin(_champions[i])
	_look = _worn
	_draw_drawer()
	_show_own()
	if on_page():
		_draw_page()
	_scroll_to_pick()


## Everything on the page that depends on which Voyager it is. Only drawn when
## the page is open: the model and splash art take a moment to load.
func _draw_page() -> void:
	var d := champion()
	if d == null:
		return
	_show_look()
	_glow.gradient.colors = PackedColorArray([d.color_tint.lerp(DarkRelay.VOID, 0.42), d.color_tint.lerp(DarkRelay.VOID, 0.78), DarkRelay.VOID])
	_name.text = d.display_name.to_upper()
	_fit_name()
	var sub := PackedStringArray()
	if d.title != "":
		sub.append(_title_case(d.title))
	if d.story_role != "":
		sub.append(_title_case(d.story_role))
	_title.text = "  ·  ".join(sub)
	_title.visible = not sub.is_empty()
	_free_children(_tags)
	_tags.add_child(_tag(d.champion_class, VoyagerSelectLayout.class_color(d)))
	if d.secondary_class != "":
		_tags.add_child(_tag(d.secondary_class, VoyagerSelectLayout.CLASS_COLORS.get(d.secondary_class, DarkRelay.HULL_EDGE)))
	_tags.add_child(_tag(d.attack_style(), DarkRelay.HULL_EDGE))
	var dmg := damage_profile(d)
	var dmg_col: Color = {"Kinetic": DarkRelay.KINETIC_TEXT, "Energy": DarkRelay.ENERGY_TEXT}.get(dmg, DarkRelay.HULL_EDGE)
	_tags.add_child(_tag("%s Damage" % dmg, dmg_col))
	_tags.add_child(_tag(d.faction, ChampionSelect.FACTION_COLORS.get(d.faction, DarkRelay.HULL_EDGE)))
	if NewContent.is_new_voyager(d):
		_tags.add_child(NewContent.badge(DarkRelay.FS_SMALL))
	_fill_stats(d)
	_draw_ability()
	_fill_skins()


## Brings the picked card or tile into view, and on a page the open ability.
## It waits for the layout to settle first, and only the last call of several
## acts: each would scroll again by a distance measured before the others.
func _scroll_to_pick() -> void:
	_scrolls += 1
	var mine := _scrolls
	for f in 2:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if mine != _scrolls or not is_inside_tree() or not _shown.has(_selected):
		return
	if on_page():
		# The picked one in the middle, so you see who comes next both ways.
		var tile := _tiles[_selected]
		_strip_scroll.scroll_horizontal = int(tile.position.x + tile.size.x * 0.5 - _strip_scroll.size.x * 0.5)
		for card: SkinCard in _skin_cards.get_children():
			if card.skin == _look:
				_skin_scroll.ensure_control_visible(card)
		if _tab == "Abilities" and _slot < _key_buttons.size():
			_text_scroll.scroll_vertical = int(_key_buttons[_slot].get_parent().get_parent().position.y) - _key_icon if _slot > 0 else 0
	elif not _shown.is_empty() and _selected == _shown[0]:
		_grid_scroll.scroll_vertical = 0
	else:
		_grid_scroll.ensure_control_visible(_cards[_selected])


## Base stats as value-over-label pairs.
func _fill_stats(d: ChampionData) -> void:
	_free_children(_stats)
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
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := DarkRelay.title_label(p[1], DarkRelay.FS_SUB, DarkRelay.SIGNAL)
		cell.add_child(v)
		cell.add_child(_label(p[0], DarkRelay.FS_SMALL, COL_DIM))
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


## The page's subtitle and tag texts in one string, for tests.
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


## Picks the card above (-1) or below (+1) on the wall, the nearest one when
## that row is shorter.
func step_row(step: int) -> void:
	var from := _cards[_selected].get_global_rect().get_center()
	var best := -1
	var least := INF
	for i: int in _shown:
		var gap := _cards[i].get_global_rect().get_center() - from
		if gap.y * step < 1.0:
			continue
		# Rows first, then how far to the side.
		var far := absf(gap.y) * 100.0 + absf(gap.x)
		if far < least:
			least = far
			best = i
	if best >= 0:
		select(best)


# ------------------------------------------------------------ yours

## Draws what the account has: the wall's parts, the locks, the Key button,
## mastery and the looks.
func _show_state() -> void:
	var before := _part.duplicate()
	for i in _champions.size():
		_part[i] = PART_OF.get(AccountProgress.access(AccountProgress.voyager_id(_champions[i])), "Owned")
		_cards[i].show_state(_part[i] == "Unowned")
		_tiles[i].show_state(_part[i] == "Unowned")
	_own_row.visible = _part.any(func(part: String) -> bool: return part != "Owned")
	_heads["Free"].get_child(2).text = _next_free()
	if before != _part:
		# Cards keep the name order inside each part, and the strip follows them.
		var at := 0
		for part: String in PARTS:
			for i in _champions.size():
				if _part[i] == part:
					_move(_cards[i], _grids[part], -1)
					_strip.move_child(_tiles[i], at)
					at += 1
	_apply_filter(true)
	# The model follows a change of what is worn, but not while another look is
	# being tried on.
	var worn := AccountProgress.worn_skin(champion())
	if worn != _worn:
		if _look == _worn:
			_look = worn
			if on_page():
				_show_look()
		_worn = worn
	_draw_drawer()
	_show_own()
	_fill_skins()


## When the free Voyagers change: "New ones in 3 days".
static func _next_free() -> String:
	var open = AccountProgress.current().get("open", {})
	var left := float(open.get("rotation_ends", 0)) - Time.get_unix_time_from_system()
	if left <= 0.0:
		return ""
	var days := ceili(left / 86400.0)
	return "New ones in %d days" % days if days > 1 else "New ones within a day"


func _show_own() -> void:
	var state := AccountProgress.current()
	var d := champion()
	var known := d != null and not state.is_empty()
	_deed.visible = known
	_own_tag.visible = known and _own_row.visible
	_mastery.get_parent().visible = known
	if not known:
		return
	var id := AccountProgress.voyager_id(d)
	var access := AccountProgress.access(id)
	_free_children(_own_tag)
	if access == "locked":
		_own_tag.add_child(_lock_mark())
	_own_tag.add_child(_access_tag(d))
	var keys := int(state.keys)
	_open.visible = access != "owned"
	_open.disabled = keys < 1 or _busy
	_open.text = "Open With 1 Key" if _part[_selected] == "Unowned" else "Keep With 1 Key"
	if keys < 1:
		_open.text = "No Voyager Keys"
	elif _asked:
		_open.text = "Spend 1 Key On %s?" % d.display_name
	_open.tooltip_text = "You get a Voyager Key each time your account levels up. A Key opens one Voyager for good."
	_mastery.text = ProfileScreen.mastery_text(state, id)
	_mastery.get_parent().visible = _mastery.text != ""
	if _mastery.text != "":
		var rank := ProfileScreen.mastery_rank(state, id)
		var ranks: Array = state.mastery.ranks
		_mastery_bar.ratio = 1.0 if rank >= ranks.size() else clampf(float(state.mastery.xp.get(id, 0)) / float(ranks[rank]), 0.0, 1.0)


## The first press asks, the second spends the Key.
func _on_open() -> void:
	_chosen = true
	if not _asked:
		_asked = true
		_show_own()
		return
	_asked = false
	var d := champion()
	if await _run(AccountProgress.unlock.bind(self, AccountProgress.voyager_id(d))):
		_say("%s is yours to play." % d.display_name)


## Puts a look on the model without wearing it yet.
func look_at_skin(skin: String) -> void:
	_chosen = true
	_look = skin
	_asked_look = false
	_show_look()
	_fill_skins()
	_scroll_to_pick()


## Opens Voyager `d`'s page wearing `skin` (from the Collection's Skins tab).
func open_skin(d: ChampionData, skin: String) -> void:
	clear_filters()
	select(_champions.find(d))
	show_page()
	look_at_skin(skin)


func _show_look() -> void:
	var d := champion()
	_preview.show_voyager(d, VoyagerSelectLayout.class_color(d), _look)
	_splash.texture = AbilityIcons.splash(d, _look)


func _fill_skins() -> void:
	var d := champion()
	if d == null or not on_page():
		return
	var state := AccountProgress.current()
	_free_children(_skin_cards)
	var signed_in := state.get("skins") is Dictionary
	var id := AccountProgress.voyager_id(d)
	# Two side by side, and a bit of the third when there is one.
	var looks: Array = [""] + (AccountProgress.skins_of(state, id) if signed_in else Array(VoyagerSkins.of(id)))
	var wide := floorf((_kit.custom_minimum_size.x - DarkRelay.SP_2) / 2.0) - (18.0 if looks.size() > 2 else 0.0)
	for look: String in looks:
		var card := SkinCard.make(d, look, wide, false, true)
		card.show_art(AbilityIcons.splash(d, look))
		card.show_picked(look == _look)
		card.show_state(state)
		card.picked.connect(look_at_skin.bind(look))
		_skin_cards.add_child(card)
	_skin_action.visible = signed_in
	if not signed_in:
		_skin_act.show()
		_skin_hint.text = _missing("Sign in with Discord in the launcher to earn and wear skins.")
		return
	var now := SkinCard.status(state, d, _look)
	_skin_act.visible = now.kind != "worn"
	_skin_hint.text = "How %s has always looked." % d.display_name if _look == "" else VoyagerSkins.line(_look)
	_skin_action.visible = now.kind != "later"
	_skin_action.disabled = _busy
	match now.kind:
		"later":
			_skin_action.disabled = true
			_skin_hint.text = now.text
		"worn":
			_skin_action.text = "Wearing"
			_skin_action.disabled = true
		"owned":
			_skin_action.text = "Wear"
		"season":
			_skin_action.text = now.text
			_skin_action.disabled = true
			_skin_hint.text = "Only the season gives this skin."
		_:
			var cost := int(state.skins.credits)
			_skin_action.text = "Spend %d Credits?" % cost if _asked_look else "Open With %d Credits" % cost
			_skin_action.disabled = _busy or int(state.credits) < cost
			_skin_hint.text = "Yours for free at Mastery %d with %s." % [state.mastery.skin_rank, d.display_name]


## Wears the look on the model, or opens it with Credits (second press).
func _on_skin_action() -> void:
	var d := champion()
	var skin := _look
	var kind: String = SkinCard.status(AccountProgress.current(), d, skin).kind
	if kind == "owned":
		await _run(AccountProgress.wear_skin.bind(self, AccountProgress.voyager_id(d), skin))
		return
	if kind != "buy":
		return
	if not _asked_look:
		_asked_look = true
		_fill_skins()
		return
	_asked_look = false
	if await _run(AccountProgress.buy_skin.bind(self, skin)):
		_say("%s is yours to wear." % VoyagerSkins.skin_name(skin))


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


func _draw_ability() -> void:
	if not on_page():
		return
	if _ability.get_parent() != null:
		_ability.get_parent().remove_child(_ability)
	_free_children(_keys)
	_free_children(_ranks)
	_free_children(_ability_talents)
	_key_buttons.clear()
	var entries := _entries()
	if entries.is_empty():
		return
	_slot = clampi(_slot, 0, entries.size() - 1)
	var d := champion()
	var tint: Color = d.color_tint.lerp(DarkRelay.SIGNAL, 0.45)
	for i in entries.size():
		_keys.add_child(_ability_row(d, entries[i], i, tint))
	var e = entries[_slot]
	var body := ""
	var talent_key := "P"
	if e is AbilityData:
		body = AbilityText.effect(e)
		var uses_mana := d.resource_kind == "mana" and d.max_mana > 0.0
		var cost := AbilityText.cost_text(e, 0, uses_mana)
		_ability_cost.text = cost.replace("    ", "\n")
		_fill_ranks(rank_rows(body, cost))
		talent_key = _talent_key(e)
	else:
		var dmg_line := AbilityText.passive_damage_line(e)
		body = AbilityText.passive_text(e) + ("\n" + dmg_line if dmg_line != "" else "")
		_ability_cost.text = "Cooldown %s s" % AbilityText._n(e.cooldown) if e.cooldown > 0.0 else ""
		_fill_ranks(rank_rows(body, ""))
	_ability_cost.visible = _ability_cost.text != ""
	_ability_body.text = colored_numbers(body)
	var changes := _talents_for(talent_key)
	_ability_talent_head.text = ("Talents That Change " + e.display_name).to_upper()
	_ability_talent_head.visible = not changes.is_empty()
	for pair in changes:
		_ability_talents.add_child(_talent_card(pair[0], pair[1], tint, true))
	_fill_talents(tint)
	_fill_bonds(d)
	_scroll_to_pick()


## One line of the ability list: icon, key and name, with `_ability` under it
## for the one on show.
func _ability_row(d: ChampionData, e, i: int, tint: Color) -> PanelContainer:
	var on := i == _slot
	var row := PanelContainer.new()
	var box := DarkRelay.inset_style()
	box.bg_color = Color(DarkRelay.HULL.darkened(0.55), 0.92) if on else Color(DarkRelay.INSET, 0.78)
	box.border_color = tint if on else DarkRelay.HULL_EDGE
	box.set_border_width_all(1)
	box.set_content_margin_all(1)
	row.add_theme_stylebox_override("panel", box)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	row.add_child(stack)
	var b := Button.new()
	b.text = ability_title(e)
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size.y = _key_icon + 12
	b.icon = AbilityIcons.champion(d, e)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", _key_icon)
	b.add_theme_constant_override("h_separation", DarkRelay.SP_3)
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB if _key_icon == KEY_ICON else DarkRelay.FS_BODY)
	b.add_theme_font_override("font", DarkRelay.display_font())
	for c in ["font_color", "font_hover_color"]:
		b.add_theme_color_override(c, DarkRelay.SIGNAL)
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, tint)
	var clear := _chip_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	clear.content_margin_left = DarkRelay.SP_2
	for state in ["normal", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, clear)
	var over := clear.duplicate()
	over.bg_color = Color(DarkRelay.BUTTON_HOVER, 0.6)
	b.add_theme_stylebox_override("hover", over)
	b.pressed.connect(_show_slot.bind(i))
	stack.add_child(b)
	_key_buttons.append(b)
	if on:
		var pad := MarginContainer.new()
		for side in ["left", "right", "bottom"]:
			pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_3)
		pad.add_theme_constant_override("margin_top", 2)
		pad.add_child(_ability)
		stack.add_child(pad)
	return row


## "Q  Second Hand", "R  Midnight  (Ultimate)" or "Passive  Strike the Hour".
func ability_title(e) -> String:
	return "%s  %s%s" % [_key_of(e), e.display_name, "  (Ultimate)" if e is AbilityData and e.key == "R" else ""]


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


## Each talent level, then its options.
func _fill_talents(tint: Color) -> void:
	_free_children(_talents)
	for t in talent_tiers():
		_talents.add_child(DarkRelay.title_label("Level %d" % t.level, DarkRelay.FS_BODY, tint))
		for opt in t.options:
			_talents.add_child(_talent_card(t.level, opt, tint, false))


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
func _fill_ranks(rows: Array) -> void:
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
		var l := _wrapped(DarkRelay.FS_SMALL, COL_DIM)
		l.text = r[0]
		l.custom_minimum_size.x = 86
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_ranks.add_child(l)
		for v in r[1]:
			var cell := PanelContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var sb := DarkRelay.inset_style(DarkRelay.R_CHIP)
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
			cell.add_theme_stylebox_override("panel", sb)
			var t := _label(String(v), DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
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

## Shift + mouse wheel steps through abilities anywhere on a page (the plain
## wheel scrolls the cards and the text). Esc and the search keys are
## read here, before the search box can swallow them.
func _input(event: InputEvent) -> void:
	# Settings opens over this screen without hiding it: leave its input alone.
	if not is_visible_in_tree() or Audio.settings_open():
		return
	if event is InputEventMouseButton and event.pressed and event.shift_pressed and on_page():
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
	if on_page() and event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		show_wall()
		return
	if not (event is InputEventKey and event.pressed):
		return
	match event.physical_keycode:
		KEY_LEFT:
			step_champion(-1)
		KEY_RIGHT:
			step_champion(1)
		KEY_UP when on_page():
			cycle(-1)
		KEY_DOWN when on_page():
			cycle(1)
		KEY_UP:
			step_row(-1)
		KEY_DOWN:
			step_row(1)
		KEY_ENTER, KEY_KP_ENTER when not on_page() and not _shown.is_empty():
			show_page()
		_:
			return
	get_viewport().set_input_as_handled()
