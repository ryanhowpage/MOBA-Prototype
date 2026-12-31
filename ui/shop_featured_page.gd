class_name ShopFeaturedPage
extends AccountPage
## The Shop's front page: this week's picks (ShopOffer.featured), one across
## the top and the others under it. Picking one opens it in the Skins tab.

signal offer_picked(offer: ShopOffer)

var _hero := PanelContainer.new()
var _hero_model: ChampionPreview
var _hero_price: Label
var _row := HBoxContainer.new()
var _ends: Label
var _cards: Array[ShopCard] = []
var _picks: Array[ShopOffer] = []
var _key := ""
## The week on screen, so the picks change while the Shop is open.
var _week := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	head.add_child(DarkRelay.title_label("This Week's Picks", DarkRelay.FS_TITLE))
	_ends = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_ends.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_ends)
	_hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero.clip_contents = true
	col.add_child(_hero)
	_row.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(_row)
	var how := _wrapped(DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	how.text = "Credits come from playing: Voyager mastery, the season, and Voyager Keys you have no use for. Cosmetics only change looks, never power."
	col.add_child(how)
	_show_state()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and ShopOffer.week(Time.get_unix_time_from_system()) != _week:
		_show_state()


func _show_state() -> void:
	var state := AccountProgress.current()
	var now := Time.get_unix_time_from_system()
	_week = ShopOffer.week(now)
	_picks = ShopOffer.featured(_week, state)
	var key := str(_picks.map(func(o: ShopOffer) -> String: return o.id))
	if key != _key:
		_key = key
		_build_picks()
	var days := ceili((ShopOffer.week_ends(now) - now) / 86400.0)
	_ends.text = "New ones in %d days" % days if days > 1 else "New ones within a day"
	for card in _cards:
		card.show_state(state)
	if not _picks.is_empty():
		_hero_price.text = _picks[0].status(state).text
		_hero_price.visible = _hero_price.text != ""


func _build_picks() -> void:
	_free_children(_hero)
	_free_children(_row)
	_cards.clear()
	if _picks.is_empty():
		return
	_build_hero(_picks[0])
	for o in _picks.slice(1):
		var card := ShopCard.make(o, 120.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.show_art(AbilityIcons.splash(o.voyager, o.id))
		card.picked.connect(func() -> void: offer_picked.emit(o))
		_row.add_child(card)
		_cards.append(card)


func _build_hero(o: ShopOffer) -> void:
	var style := DarkRelay.panel_style(o.voyager.color_tint, 1, DarkRelay.R_PANEL)
	style.set_content_margin_all(2)
	_hero.add_theme_stylebox_override("panel", style)
	# The skin itself, turning, sharp at any size: a stored picture is stretched here.
	var glow := TextureRect.new()
	var light := Gradient.new()
	var tone: Color = o.voyager.color_tint
	light.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	light.colors = PackedColorArray([DarkRelay.HULL.lerp(tone, 0.42), DarkRelay.HULL.lerp(tone, 0.14), DarkRelay.HULL])
	var halo := GradientTexture2D.new()
	halo.gradient = light
	halo.width = 512
	halo.height = 256
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.66, 0.45)
	halo.fill_to = Vector2(1.12, 0.45)
	glow.texture = halo
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.add_child(glow)
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.add_child(stage)
	_hero_model = ChampionPreview.new()
	stage.add_child(_hero_model)
	_hero_model.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_model.anchor_left = 0.32
	_hero_model.show_champion(o.voyager, o.id)
	# Dark on the left, behind the words.
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.27, 0.56])
	g.colors = PackedColorArray([Color(DarkRelay.VOID, 0.94), Color(DarkRelay.VOID, 0.7), Color(DarkRelay.VOID, 0.0)])
	var fade := GradientTexture2D.new()
	fade.gradient = g
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.add_child(shade)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_5)
	_hero.add_child(pad)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_END
	words.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_theme_constant_override("separation", DarkRelay.SP_1)
	pad.add_child(words)
	words.add_child(DarkRelay.label(o.owner_text(), DarkRelay.FS_SUB, o.owner_color()))
	var title := DarkRelay.title_label(o.title(), DarkRelay.FS_HERO)
	title.add_theme_font_override("font", DarkRelay.display_font(true))
	words.add_child(title)
	words.add_child(DarkRelay.label(o.line(), DarkRelay.FS_BODY, DarkRelay.TEXT_2))
	var gap := Control.new()
	gap.custom_minimum_size.y = DarkRelay.SP_2
	words.add_child(gap)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	words.add_child(row)
	var see := _button("See It In 3D", func() -> void: offer_picked.emit(o))
	see.name = "SeeHero"
	see.custom_minimum_size = Vector2(190, DarkRelay.H_LG)
	see.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	DarkRelay.make_primary(see)
	row.add_child(see)
	_hero_price = DarkRelay.label("", DarkRelay.FS_SUB, DarkRelay.CRIT_SPELL)
	_hero_price.add_theme_font_override("font", DarkRelay.ui_font(700))
	row.add_child(_hero_price)
