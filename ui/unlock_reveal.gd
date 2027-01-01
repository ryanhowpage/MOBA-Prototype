class_name UnlockReveal
extends Control
## A new skin's entrance, about three seconds: its outline in the dark, light
## gathering behind it, a flash, and then the skin in its own place with what
## comes with it. Any key or click skips to the end. Shown after buying a skin
## in the Shop and from the results when a match opened one.

signal closed
## The player put it on.
signal worn

## Seconds: the outline is there, the light grows, the flash.
const OUTLINE := 0.35
const LIGHT := 0.7
const FLASH := 1.55
const WORDS := 1.75
const LENGTH := 2.9
const RAYS := 18

var skin := ""
var _t := 0.0
var _tier := 0
var _color := Color.WHITE
var _stage := SkinStage.new()
var _light := Light.new()
var _words := MarginContainer.new()
var _wear: Button
var _error: Label
var _rang := false


## `back` names where it goes back to: "Back To Results".
static func make(skin_id: String, back: String) -> UnlockReveal:
	var out := UnlockReveal.new()
	out.name = "UnlockReveal"
	out.skin = skin_id
	out._build(back)
	return out


func _build(back: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = DarkRelay.ui_theme()
	var entry: Dictionary = VoyagerSkins.every_entry(skin)
	var d := load("res://data/%s.tres" % entry.voyager) as ChampionData
	_tier = int(entry.get("tier", 0))
	_color = ShopOffer.TIER_COLORS[_tier]
	var night := ColorRect.new()
	night.color = Color("04060C")
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(night)
	night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.outline = _color
	_stage.seen = 0.0
	_stage.show_skin(d, skin)
	_light.reveal = self
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_light)
	_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_constant_override("margin_left", 72)
	add_child(_words)
	_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.modulate.a = 0.0
	_words.hide()
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.custom_minimum_size.x = 460
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	_words.add_child(col)
	var tag := HBoxContainer.new()
	tag.add_child(ShopCard.tier_tag(_tier) if _tier > 0 else DarkRelay.label("New Skin", DarkRelay.FS_SUB, _color))
	col.add_child(tag)
	var title := DarkRelay.title_label(VoyagerSkins.skin_name(skin), 60)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	col.add_child(DarkRelay.label(d.display_name, DarkRelay.FS_TITLE, d.color_tint.lerp(DarkRelay.SIGNAL, 0.35)))
	var line := DarkRelay.label(VoyagerSkins.line(skin), DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(line)
	for text: String in ShopOffer.TIER_ADDS[_tier]:
		col.add_child(DarkRelay.label("+ " + text, DarkRelay.FS_BODY, DarkRelay.TEXT_2))
	_error = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.WARN)
	_error.hide()
	col.add_child(_error)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(row)
	_wear = _button(row, "Wear It", "WearIt")
	DarkRelay.make_primary(_wear)
	_wear.pressed.connect(_on_wear.bind(d))
	_button(row, back, "RevealBack").pressed.connect(func() -> void: closed.emit())


func _button(row: Node, text: String, node_name: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(200, DarkRelay.H_LG)
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	row.add_child(b)
	return b


func _on_wear(d: ChampionData) -> void:
	_wear.disabled = true
	var why := await AccountProgress.wear_skin(self, AccountProgress.voyager_id(d), skin)
	if not is_inside_tree():
		return
	_error.text = why
	_error.visible = why != ""
	_wear.disabled = why == ""
	if why == "":
		_wear.text = "Wearing"
		worn.emit()


func is_done() -> bool:
	return _t >= LENGTH


func skip() -> void:
	_t = maxf(_t, LENGTH)
	_show()


func _process(delta: float) -> void:
	# The place has to be there before the light comes on.
	if _t < FLASH or _stage.settled():
		_t += minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	_show()


func _show() -> void:
	# The words stay on the left, off the Voyager, on a small window too.
	_words.scale = Vector2.ONE * clampf(size.y / 1080.0 * 1.25, 0.8, 1.6)
	_words.size = size / _words.scale
	_stage.outline.a = smoothstep(0.0, OUTLINE, _t)
	if _t < FLASH:
		_stage.seen = lerpf(0.001, 0.05, smoothstep(0.0, FLASH, _t))
	else:
		_stage.seen = clampf((_t - FLASH) / 0.35, 0.06, 1.0)
		if not _rang:
			_rang = true
			Audio.play_ui("pool_unlock")
	_words.visible = _t >= WORDS
	_words.modulate.a = smoothstep(WORDS, WORDS + 0.5, _t)
	_light.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey or event is InputEventAction) or not event.is_pressed() or event.is_echo():
		return
	if not is_done():
		skip()
	elif event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not is_done():
		accept_event()
		skip()


## The light behind the outline, the flash and the dark behind the words.
class Light extends Control:
	var reveal: UnlockReveal

	func _draw() -> void:
		var t: float = reveal._t
		var from := Vector2(size.x * reveal._stage.stand, size.y * 0.52)
		var grow := smoothstep(LIGHT, FLASH, t) * (1.0 - smoothstep(FLASH, FLASH + 0.5, t))
		if grow > 0.0:
			for i in RAYS:
				var turn := i * TAU / RAYS + (i % 3) * 0.09 + t * 0.12
				var reach := size.y * (0.35 + 0.75 * grow) * (0.8 + 0.2 * sin(i * 2.4))
				var half := 0.02 + 0.035 * grow
				var near := size.y * 0.16
				draw_polygon(PackedVector2Array([from + Vector2.from_angle(turn - half * 0.4) * near, from + Vector2.from_angle(turn - half) * reach,
					from + Vector2.from_angle(turn + half) * reach, from + Vector2.from_angle(turn + half * 0.4) * near]),
					PackedColorArray([Color(reveal._color, 0.45 * grow), Color(reveal._color, 0.0), Color(reveal._color, 0.0), Color(reveal._color, 0.45 * grow)]))
		var words := smoothstep(WORDS, WORDS + 0.4, t)
		if words > 0.0:
			var dark := Color(0.024, 0.035, 0.07)
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.56, 0), Vector2(size.x * 0.56, size.y), Vector2(0, size.y)]),
				PackedColorArray([Color(dark, 0.88 * words), Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.88 * words)]))
		var flash := smoothstep(FLASH - 0.12, FLASH, t) * (1.0 - smoothstep(FLASH, FLASH + 0.45, t))
		if flash > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(reveal._color.lerp(Color.WHITE, 0.7), 0.9 * flash))
