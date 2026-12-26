class_name StylesPage
extends AccountPage
## The Collection's Styles tab: titles, banners, ward looks and map looks, with
## the ones the player wears lit up. Pressing one they have wears it.

const HEADS := {"title": "Titles", "banner": "Banners", "ward": "Ward Looks", "map": "Map Looks"}
const ABOUT := {"title": "Under your name in the lobby and on the loading screen.", "banner": "Behind your name on the loading screen and in your Profile.",
	"ward": "How the wards you place look. Their lens and ring keep your team's color.",
	"map": "The light on every map, on your screen only. Nobody else sees it."}

## What the page was built from, so a change elsewhere doesn't build its
## pictures again.
var _styles_key := ""
var _styles: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _panel()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(col)
	_status = _wrapped(DarkRelay.FS_SMALL, DarkRelay.WARN)
	_status.hide()
	col.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_styles = VBoxContainer.new()
	_styles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_styles.add_theme_constant_override("separation", DarkRelay.SP_3)
	scroll.add_child(_styles)
	_show_state()


func _show_state() -> void:
	_show_styles(AccountProgress.current())


## "ward/lighthouse" -> the season tier that gives it, or minus the chapter.
static func season_sources(state: Dictionary) -> Dictionary:
	var out := ProfileScreen._season_tiers(state)
	if state.get("season") is Dictionary:
		var chapters: Array = state.season.get("chapters", [])
		for i in chapters.size():
			out["%s/%s" % [chapters[i].reward.kind, chapters[i].reward.get("id", "")]] = -i - 1
	return out


static func source_text(tier: int) -> String:
	return "Season Tier %d" % tier if tier > 0 else "Season Chapter %d" % -tier if tier < 0 else ""


## What the player doesn't have yet says which season tier gives it.
func _show_styles(state: Dictionary) -> void:
	var styles = state.get("styles")
	var key := str([styles, _busy, state.is_empty(), _missing("")])
	if key == _styles_key:
		return
	_styles_key = key
	_free_children(_styles)
	if not styles is Dictionary:
		_styles.add_child(DarkRelay.label(_missing("Sign in with Discord in the launcher to wear titles, banners, ward looks and map looks."), DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		return
	var tiers := season_sources(state)
	for kind: String in Cosmetics.KINDS:
		var mine: Dictionary = styles[kind]
		var known: Array = mine.all.filter(func(id: String) -> bool: return Cosmetics.item_name(kind, id) != "")
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", DarkRelay.SP_2)
		head.add_child(DarkRelay.title_label(HEADS[kind], DarkRelay.FS_SUB))
		head.add_child(DarkRelay.label("%d of %d" % [known.filter(func(id: String) -> bool: return id in mine.owned).size(), known.size()], DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
		_styles.add_child(head)
		var about := _wrapped(DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
		about.text = ABOUT[kind]
		_styles.add_child(about)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", DarkRelay.SP_2)
		row.add_theme_constant_override("v_separation", DarkRelay.SP_2)
		_styles.add_child(row)
		row.add_child(_style_choice(kind, "", mine.worn == "", true, 0))
		for id: String in known:
			row.add_child(_style_choice(kind, id, mine.worn == id, id in mine.owned, tiers.get("%s/%s" % [kind, id], 0)))
		if kind == "title":
			row.add_child(_voyager_titles(mine))


## The titles mastery gives ("Rivet Ace"), in a list of their own because
## there can be two for each Voyager.
func _voyager_titles(mine: Dictionary) -> OptionButton:
	var ids: Array = mine.owned.filter(func(id: String) -> bool: return ":" in id and Cosmetics.item_name("title", id) != "")
	var drop := OptionButton.new()
	drop.name = "VoyagerTitles"
	drop.custom_minimum_size = Vector2(210, DarkRelay.H_MD)
	drop.fit_to_longest_item = false
	drop.tooltip_text = "Titles with a Voyager's name in them. Mastery 4 and 5 give one each."
	drop.add_item("Voyager Titles")
	for id: String in ids:
		drop.add_item(Cosmetics.item_name("title", id))
	drop.set_item_disabled(0, true)
	drop.select(ids.find(mine.worn) + 1)
	drop.disabled = _busy or ids.is_empty()
	drop.item_selected.connect(func(i: int) -> void: _run(AccountProgress.wear_style.bind(self, "title", ids[i - 1])))
	return drop


func _style_choice(kind: String, id: String, worn: bool, owned: bool, tier: int) -> Button:
	var title: String = Cosmetics.item_name(kind, id) if id != "" else {"ward": "Default Ward", "map": "Default Light"}.get(kind, "None")
	var b := _button("", func() -> void: _run(AccountProgress.wear_style.bind(self, kind, id)))
	b.toggle_mode = true
	b.set_pressed_no_signal(worn)
	b.disabled = _busy or not owned
	if not owned:
		b.tooltip_text = source_text(tier) if tier != 0 else "Comes With The Skin: %s" % VoyagerSkins.skin_name(id) if Cosmetics.with_skin(kind, id) else "Not Yours Yet"
		b.modulate = Color(0.72, 0.75, 0.84)
	if kind == "title":
		b.text = title
		return b
	var art: Control = GearView.make(id) if kind == "ward" else ProfileScreen._banner_art(0)
	if kind != "ward":
		art.texture = ProfileScreen._reward_art(kind, id) if kind == "map" or id != "" else null
	b.custom_minimum_size = Vector2(130, 130) if kind == "ward" else Vector2(202, 86)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	art.offset_bottom = -26
	b.add_child(art)
	var caption := DarkRelay.label(title, DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -24
	caption.offset_bottom = -4
	b.add_child(caption)
	return b
