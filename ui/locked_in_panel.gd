class_name LockedInPanel
extends VBoxContainer
## The right panel of Voyager select once you are locked in: your skin in big
## cards, and your spells, Reactor page and relics with their names.

var skins := SkinStrip.new()
var spell_home := HBoxContainer.new()
var reactor_home := HBoxContainer.new()
var relic_home := HBoxContainer.new()
var _head := PanelHead.new("Your Skin")
var _heads: Array[Label] = []
var _pair := HBoxContainer.new()


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_head)
	skins.cards = true
	skins.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skins.resized.connect(skins.arrange)
	add_child(skins)
	_pair.add_theme_constant_override("separation", 16)
	add_child(_pair)
	var left := _group("Spells", spell_home)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pair.add_child(left)
	_pair.add_child(_group("Reactor", reactor_home))
	add_child(_group("Relics", relic_home))


func _group(title: String, home: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	var head := DarkRelay.title_label(title, 19)
	head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_heads.append(head)
	box.add_child(head)
	box.add_child(home)
	return box


func fit(sizes: Dictionary, small: bool) -> void:
	add_theme_constant_override("separation", sizes.gap)
	_head.fit(sizes)
	for head in _heads:
		head.add_theme_font_size_override("font_size", 17 if small else 19)
		head.custom_minimum_size.y = 26 if small else 36
		head.get_parent().add_theme_constant_override("separation", 3 if small else 7)
	reactor_home.custom_minimum_size.x = 0 if small else 207
	_pair.add_theme_constant_override("separation", 6 if small else 16)
	skins.small = small
	skins.arrange()


func show_looks(d: ChampionData, on: String) -> void:
	_head.line.text = SkinStrip.look_name(on)
	skins.show_looks(d, on)


func show_relics(on: bool) -> void:
	relic_home.get_parent().visible = on
