class_name VoyagerSelectStage
extends Control
## The look of Voyager select, shared by offline play (ui/champion_select.gd)
## and the online lobby and draft (ui/lobby_screen.gd): the backdrop, the
## chosen Voyager large in front of it, both teams along the top with the mode,
## clock and bans between them, the Voyager in words on the left, its looks at
## its feet, one panel on the right and the metal bar along the bottom.
##
## It only lays out and draws. The screens fill `body` (the right panel), `bar`
## and the rest, and decide what a click does.
##
## Laid out at 1920x1080 for a 1080p window and up, or at 1600x900 with bigger
## parts for a smaller one, then scaled to the window. A window of another shape
## gets the extra room in the middle.

## The step of the draft: the panel's width, where the Voyager stands and how
## dark the sides are.
enum Step { PICK, BAN, READY, LOBBY }

const BACKDROPS := "res://art/ui/select/"
const BIG := {
	area = Vector2(1920, 1080), card = Vector2(134, 216), pad = 30.0, panel = 912.0, top = 262.0, bar = 108.0, low = 14.0,
	middle = 668.0, hero = 720.0, clock = 70, turn = 22, clock_gap = 13.0, turn_gap = 4.0, bans_gap = 12.0, inside = Vector2(18, 16),
	gap = 9, icon = 58.0, body = 16, primary = 72.0, primary_font = 28, primary_pad = 42.0, plain = 50.0, bar_pad = 24.0, bar_gap = 14,
	tile = 66.0, tile_font = 14, heading = 23, info = 18.0,
	ready_middle = 850.0, ready_panel = 640.0, lobby_panel = 980.0,
}
const SMALL := {
	area = Vector2(1600, 900), card = Vector2(112, 172), pad = 22.0, panel = 776.0, top = 212.0, bar = 92.0, low = 10.0,
	middle = 556.0, hero = 596.0, clock = 52, turn = 19, clock_gap = 9.0, turn_gap = 2.0, bans_gap = 7.0, inside = Vector2(15, 13),
	gap = 7, icon = 48.0, body = 15, primary = 62.0, primary_font = 23, primary_pad = 30.0, plain = 50.0, bar_pad = 18.0, bar_gap = 10,
	tile = 54.0, tile_font = 13, heading = 20, info = 8.0,
	ready_middle = 720.0, ready_panel = 540.0, lobby_panel = 900.0,
}
## Windows lower than this use the small layout.
const BIG_FROM := 1000.0
const SLIDE := 0.55
## How far the backdrop and the Voyager follow the mouse, in px.
const FOLLOW := Vector2(26, 9)
## Turns the cyan button red while it bans.
const RED := """
shader_type canvas_item;
void fragment() {
	vec4 c = COLOR;
	float light = max(c.r, max(c.g, c.b));
	float dark = min(c.r, min(c.g, c.b));
	float color = light > 0.0 ? (light - dark) / light : 0.0;
	vec3 red = vec3(1.0, 0.62, 0.55);
	COLOR = vec4(mix(vec3(light), light * mix(red, vec3(1.0, 0.36, 0.30), color), smoothstep(0.02, 0.5, color)), c.a);
}
"""
const SHADE := """
shader_type canvas_item;
// Darkens the backdrop under the words, the panel and the bars.
uniform float ready = 0.0;
const vec3 INK = vec3(0.0235, 0.0353, 0.0667);
float ramp(float x, float a0, float a1, float x1, float x2) {
	return x < x1 ? mix(a0, a1, x / x1) : mix(a1, 0.0, clamp((x - x1) / (x2 - x1), 0.0, 1.0));
}
void fragment() {
	float left = ramp(UV.x, 0.9, 0.66, 0.18, 0.35);
	float right = ramp(1.0 - UV.x, 0.72, mix(0.42, 0.35, ready), mix(0.46, 0.32, ready), mix(0.60, 0.46, ready));
	float top = ramp(UV.y, 0.82, 0.35, 0.22, 0.34);
	float low = ramp(1.0 - UV.y, 0.95, 0.55, 0.13, 0.26);
	COLOR = vec4(INK, 1.0 - (1.0 - left) * (1.0 - right) * (1.0 - top) * (1.0 - low));
}
"""

## The layout was fitted to another window: size what is in the panel.
signal fitted
## Another look was clicked. `worn` once the account wears it; `why` says what
## went wrong, if anything did.
signal look_changed
signal look_worn(why: String)

var step := Step.PICK
var small := false
## The layout in use, BIG or SMALL.
var sizes := BIG

var hero := VoyagerHero.new()
## One row a team, by team number.
var teams: Array[VoyagerTeamRow] = []
var plate := ModePlate.new()
var clock := Label.new()
var turn := Label.new()
var bans := BanRow.new()
## Chips under the turn line (Random Bot Voyagers, Enemy Cooldowns).
var under := HBoxContainer.new()
var info := VoyagerInfo.new()
var skins := SkinStrip.new()
## Off for spectators, who have no skin to choose.
var looks_shown := true
var panel := PanelContainer.new()
var body := VBoxContainer.new()
var bar_panel := PanelContainer.new()
var bar := HBoxContainer.new()
## Free text between the loadout and the buttons: notices and team bonds.
var note := RichTextLabel.new()

var _back := TextureRect.new()
var _back_old := TextureRect.new()
var _shade := ColorRect.new()
var _shadow := TextureRect.new()
var _family := ""
var _wanted := ""
var _shown_teams: Array = []
## Where the Voyager stands now; slides when the step changes.
var _middle := -1.0
var _slide: Tween
var _follow := 0.0
## The look being tried on, for `_look_of`; else the worn one shows.
var _look := ""
var _look_of: ChampionData
var _wearing := false
var _faces: Array[LoadoutFace] = []
var _buttons: Array[Button] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	for pic in [_back_old, _back]:
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SHADE
	_shade.material = m
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0, 0, 0, 0.75), Color(0, 0, 0, 0)])
	var round := GradientTexture2D.new()
	round.gradient = ramp
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(1.0, 0.5)
	_shadow.texture = round
	_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow)
	add_child(hero)
	for t in 3:
		var row := VoyagerTeamRow.new()
		row.name = "Team%d" % t
		row.team = t
		row.hide()
		teams.append(row)
		add_child(row)
	add_child(info)
	add_child(skins)
	skins.picked.connect(try_look)
	for l: Label in [clock, turn]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_override("font", DarkRelay.display_font(l == clock))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_offset_y", 2)
		add_child(l)
	clock.hide()
	turn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(bans)
	under.alignment = BoxContainer.ALIGNMENT_CENTER
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_theme_constant_override("separation", 8)
	add_child(under)
	add_child(plate)
	panel.add_child(body)
	add_child(panel)
	add_child(bar_panel)
	bar_panel.add_child(bar)
	note.bbcode_enabled = true
	note.fit_content = true
	note.scroll_active = false
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	note.add_theme_color_override("default_color", SOFT)
	for box: PanelContainer in [panel, bar_panel]:
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.add_theme_stylebox_override("panel", DarkRelay.window_style())


const SOFT := Color("CDD5E4")


func _ready() -> void:
	plate.minimum_size_changed.connect(arrange)
	panel.minimum_size_changed.connect(_settle)
	bar_panel.minimum_size_changed.connect(_settle)


## Lays the screen out for an `area` of window px and scales itself to it.
func fit(area: Vector2) -> void:
	small = area.y < BIG_FROM
	sizes = SMALL if small else BIG
	var k := maxf(0.01, minf(area.x / sizes.area.x, area.y / sizes.area.y))
	scale = Vector2(k, k)
	size = area / k
	arrange()
	fitted.emit()


func set_step(now: Step) -> void:
	if step == now:
		return
	step = now
	hero.set_banning(now == Step.BAN)
	arrange(true)


## Shows which teams play, in the order they stand: the first on the left, the
## rest on the right.
func show_teams(order: Array) -> void:
	if order == _shown_teams:
		return
	_shown_teams = order.duplicate()
	for row in teams:
		row.visible = row.team in order
	arrange()


## The look `d` is shown in: the one being tried on, else the one you wear.
func look(d: ChampionData) -> String:
	return _look if d != null and d == _look_of else AccountProgress.worn_skin(d) if d != null else ""


## Shows the chosen Voyager in `skin`, and wears it if the account has it.
func try_look(skin: String) -> void:
	var d := hero.voyager()
	if d == null or _wearing:
		return
	_look_of = d
	_look = skin
	show_voyager(d)
	look_changed.emit()
	if not AccountProgress.current().has("skins") or not SkinStrip.owned(skin) or skin == AccountProgress.worn_skin(d):
		return
	_wearing = true
	var why := await AccountProgress.wear_skin(self, AccountProgress.voyager_id(d), skin)
	if not is_inside_tree():
		return
	_wearing = false
	look_changed.emit()
	look_worn.emit(why)


## Forgets a look that was only tried on and isn't owned.
func keep_worn_look() -> void:
	if _look_of != null and not SkinStrip.owned(_look):
		_look_of = null


## The chosen Voyager, or nobody yet.
func show_voyager(d: ChampionData) -> void:
	if d != _look_of:
		_look_of = null
	var skin := look(d)
	hero.show_voyager(d, skin)
	info.show_voyager(d)
	skins.visible = d != null and looks_shown and step != Step.READY and step != Step.LOBBY
	if d != null:
		skins.show_looks(d, skin)
		_place_skins()
	show_backdrop(String(ArtDirection.VOYAGERS.get(d.resource_path.get_file().get_basename(), "officers")) if d != null else "officers")
	_shadow.visible = d != null


func show_backdrop(family: String) -> void:
	if family == _family:
		# Back to the one on show: whatever was still loading isn't wanted any more.
		_wanted = ""
		return
	if family == _wanted:
		return
	var path := BACKDROPS + family + ".jpg"
	if not ResourceLoader.exists(path):
		family = "officers"
		path = BACKDROPS + family + ".jpg"
	if _family == "" or DisplayServer.get_name() == "headless":
		_wanted = ""
		_family = family
		_back.texture = load(path)
		_place_scene()
		return
	_wanted = family
	ResourceLoader.load_threaded_request(path)


## Shows the time left, in gold while it asks something of someone.
func show_time(seconds: float, timed: bool, hot := true) -> void:
	if clock.visible != timed:
		clock.visible = timed
		arrange()
	if not timed:
		return
	var s := ceili(maxf(seconds, 0.0))
	clock.text = "%d:%02d" % [s / 60, s % 60]
	clock.add_theme_color_override("font_color", DarkRelay.GOLD if hot else DarkRelay.SIGNAL)


func show_turn(words: String, color := Color("BFEBFF")) -> void:
	if turn.text != words:
		turn.text = words
		arrange()
	turn.add_theme_color_override("font_color", color)


## A face in the bottom bar or the Locked In panel, sized with the layout.
func add_face(face: LoadoutFace) -> void:
	_faces.append(face)


## A button of the bottom bar: the big cyan one, or a plain metal one.
func bar_button(b: Button, primary: bool) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", DarkRelay.display_font(primary))
	if primary:
		DarkRelay.make_primary(b)
		b.add_theme_color_override("font_disabled_color", DarkRelay.TEXT_3)
	b.set_meta("primary", primary)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_buttons.append(b)
	b.minimum_size_changed.connect(_fit_button.bind(b))
	_fit_button(b)


func _fit_button(b: Button) -> void:
	var primary: bool = b.get_meta("primary")
	var px: int = sizes.primary_font if primary else 18
	# A long name takes a smaller letter.
	if primary and b.text.length() > 17:
		px = 20 if small else 25
	if b.get_theme_font_size("font_size") != px:
		b.add_theme_font_size_override("font_size", px)
	var wide := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var want := Vector2(ceilf(wide + 2.0 * (sizes.primary_pad if primary else 26.0)), sizes.primary if primary else sizes.plain)
	if not b.custom_minimum_size.is_equal_approx(want):
		b.custom_minimum_size = want


## Red for a ban, cyan for everything else.
static func set_red(b: Button, on: bool) -> void:
	if on == (b.material != null):
		return
	b.material = null
	if on:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = RED
		b.material = m


## A check box in the style of the filter chips, for under the turn line.
static func check_chip(words: String, tip: String) -> CheckBox:
	var box := CheckBox.new()
	box.focus_mode = Control.FOCUS_NONE
	box.text = words
	box.tooltip_text = tip
	box.custom_minimum_size.y = 36
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.add_theme_font_size_override("font_size", 15)
	preload("res://ui/voyager_filter.gd").style_chip(box)
	for state in ["pressed", "hover_pressed"]:
		box.add_theme_stylebox_override(state, box.get_theme_stylebox("hover" if state == "hover_pressed" else "normal"))
	box.add_theme_color_override("font_pressed_color", SOFT)
	box.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	box.add_theme_color_override("font_disabled_color", DarkRelay.TEXT_3)
	box.add_theme_constant_override("h_separation", 7)
	for on in [false, true]:
		var img := Image.create(13, 13, false, Image.FORMAT_RGBA8)
		img.fill(DarkRelay.UI_LINE)
		if on:
			for p: Vector2i in [Vector2i(3, 6), Vector2i(4, 7), Vector2i(5, 8), Vector2i(6, 7), Vector2i(7, 6), Vector2i(8, 5), Vector2i(9, 4)]:
				for y in 2:
					img.set_pixelv(p + Vector2i(0, y), Color("06121E"))
		else:
			img.fill_rect(Rect2i(2, 2, 9, 9), Color(0, 0, 0, 0))
		var pic := ImageTexture.create_from_image(img)
		for icon: String in (["checked", "checked_disabled"] if on else ["unchecked", "unchecked_disabled"]):
			box.add_theme_icon_override(icon, pic)
	return box


## Lays `over` (the Reactor page) over the whole window at the size the other
## screens have, 1600x900.
static func cover(over: Control, area: Vector2) -> void:
	var k := maxf(0.01, minf(area.x / SMALL.area.x, area.y / SMALL.area.y))
	over.set_anchors_preset(Control.PRESET_TOP_LEFT)
	over.scale = Vector2(k, k)
	over.position = Vector2.ZERO
	over.size = area / k


## A thin light line between two groups of the bottom bar.
static func divider() -> Control:
	var line := TextureRect.new()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(DarkRelay.STEEL, 0.0), DarkRelay.STEEL, Color(DarkRelay.STEEL, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.width = 1
	tex.fill_to = Vector2(0, 1)
	line.texture = tex
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.custom_minimum_size = Vector2(1, 54)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


# ------------------------------------------------------------ layout

## The extra width of a window wider than the layout.
func _spare() -> float:
	return maxf(0.0, size.x - sizes.area.x)


func _stand() -> float:
	return (sizes.ready_middle if step == Step.READY else sizes.middle) + _spare() * 0.5


func panel_rect() -> Rect2:
	var wide: float = sizes.panel
	var left := 0.0
	if step == Step.READY:
		wide = sizes.ready_panel
	if step == Step.LOBBY:
		wide = sizes.lobby_panel
		left = (size.x - wide) * 0.5
	else:
		left = size.x - sizes.pad - wide
	var low: float = size.y - sizes.bar - sizes.low - (6.0 if not small else 10.0)
	return Rect2(left, sizes.top, wide, low - sizes.top)


func arrange(slide := false) -> void:
	if not is_inside_tree() or size.x < 1.0:
		return
	var target := _stand()
	if _middle < 0.0 or not slide or DisplayServer.get_name() == "headless":
		if _slide != null and _slide.is_running() and slide == false and absf(target - _slide.get_meta("to")) < 1.0:
			pass
		else:
			_middle = target
	else:
		if _slide != null:
			_slide.kill()
		_slide = create_tween()
		_slide.set_meta("to", target)
		_slide.tween_method(func(x: float) -> void:
			_middle = x
			_place_scene(), _middle, target, SLIDE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_shade.position = Vector2.ZERO
	_shade.size = size
	(_shade.material as ShaderMaterial).set_shader_parameter("ready", 1.0 if step == Step.READY else 0.0)
	_place_teams()
	_place_center()
	info.small = small
	info.position = Vector2(sizes.pad, sizes.top + sizes.info)
	info.room = size.y - sizes.bar - sizes.low - 12.0 - info.position.y
	info.arrange()
	info.visible = info.voyager() != null and step != Step.LOBBY
	hero.visible = step != Step.LOBBY
	body.add_theme_constant_override("separation", sizes.gap)
	var inside := DarkRelay.window_style()
	inside.content_margin_left = sizes.inside.x
	inside.content_margin_right = sizes.inside.x
	inside.content_margin_top = sizes.inside.y
	inside.content_margin_bottom = sizes.inside.y
	panel.add_theme_stylebox_override("panel", inside)
	var low := DarkRelay.window_style()
	low.content_margin_left = sizes.bar_pad
	low.content_margin_right = sizes.bar_pad
	bar_panel.add_theme_stylebox_override("panel", low)
	bar.add_theme_constant_override("separation", sizes.bar_gap)
	note.add_theme_font_size_override("normal_font_size", sizes.body)
	for face in _faces:
		if is_instance_valid(face):
			face.icon_side = sizes.icon
			face.name_size = sizes.body
			face.fit()
	for b in _buttons:
		if is_instance_valid(b):
			_fit_button(b)
	_settle()
	_place_scene()


func _settle() -> void:
	var at := panel_rect()
	panel.position = at.position
	panel.size = at.size
	bar_panel.position = Vector2(sizes.pad, size.y - sizes.low - sizes.bar)
	bar_panel.size = Vector2(size.x - 2.0 * sizes.pad, sizes.bar)


func _place_teams() -> void:
	var right := size.x - float(sizes.pad)
	for i in range(_shown_teams.size() - 1, -1, -1):
		var row := teams[_shown_teams[i]]
		row.set_meta("right", i > 0)
		row.arrange(sizes.card, small)
		if i == 0:
			row.position = Vector2(sizes.pad, 16)
		else:
			row.position = Vector2(right - row.size.x, 16)
			right = row.position.x - 22.0


## The plate, clock, turn and bans, in the middle of what the teams leave.
func _place_center() -> void:
	var left := 0.0
	var right := size.x
	if not _shown_teams.is_empty():
		left = teams[_shown_teams[0]].position.x + teams[_shown_teams[0]].size.x
		for t in _shown_teams.slice(1):
			right = minf(right, teams[t].position.x)
	if _shown_teams.size() == 1:
		right = size.x - left
	if right - left < 200.0:
		left = 0.0
		right = size.x
	var mid := (left + right) * 0.5
	var want := plate.wanted()
	plate.small = small
	plate.size = want
	plate.position = Vector2(mid - want.x * 0.5, 0)
	var y := want.y
	var wide := right - left - 16.0
	if clock.visible:
		y += sizes.clock_gap
		clock.add_theme_font_size_override("font_size", sizes.clock)
		var high := clock.get_theme_font("font").get_height(sizes.clock)
		clock.position = Vector2(mid - 200.0, y - (high - sizes.clock) * 0.5)
		clock.size = Vector2(400, high)
		y += sizes.clock
	else:
		y += 26.0
	turn.add_theme_font_size_override("font_size", sizes.turn)
	y += sizes.turn_gap
	turn.position = Vector2(mid - wide * 0.5, y)
	turn.size = Vector2(wide, 0)
	var tall := turn.get_theme_font("font").get_height(sizes.turn) * maxi(1, turn.get_line_count())
	turn.size = Vector2(wide, tall)
	y += tall + sizes.bans_gap
	bans.small = small
	bans.arrange()
	bans.position = Vector2(mid - bans.size.x * 0.5, y)
	if bans.visible and bans.count() > 0:
		y += bans.size.y + 6.0
	under.size = under.get_combined_minimum_size()
	under.position = Vector2(mid - under.size.x * 0.5, y + 4.0)


func _place_skins() -> void:
	skins.small = small
	skins.arrange()
	skins.position = Vector2(_middle - skins.size.x * 0.5, size.y - sizes.bar - sizes.low - skins.size.y)


func _place_scene() -> void:
	if size.x < 1.0 or _middle < 0.0:
		return
	for pic in [_back, _back_old]:
		if pic.texture == null:
			continue
		var tex: Vector2 = pic.texture.get_size()
		# The pad it was painted for sits in the middle, under the Voyager.
		var k := maxf(size.y * 1.06 / tex.y, 2.0 * (maxf(_middle, size.x - _middle) + FOLLOW.x * 0.5) / tex.x)
		pic.size = tex * k
		pic.position = Vector2(_middle - pic.size.x * 0.5 - _follow * FOLLOW.x, size.y * 0.88 - pic.size.y * 0.88)
	var high: float = sizes.hero
	hero.size = Vector2(high * VoyagerHero.ASPECT, high)
	hero.room = (panel_rect().position.x - _stand() + 4.0) / high if step != Step.LOBBY else 0.5
	var floor_y: float = size.y - sizes.bar - 34.0
	hero.home = Vector2(_middle - hero.size.x * 0.5 - _follow * FOLLOW.y, floor_y - high)
	_shadow.size = Vector2(380, 50)
	_shadow.position = Vector2(_middle - 190.0, size.y - sizes.bar - 100.0)
	_shadow.visible = hero.voyager() != null and step != Step.LOBBY
	_place_skins()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _wanted != "":
		var path := BACKDROPS + _wanted + ".jpg"
		var at := ResourceLoader.load_threaded_get_status(path)
		if at != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_back_old.texture = _back.texture
			_back.texture = ResourceLoader.load_threaded_get(path) if at == ResourceLoader.THREAD_LOAD_LOADED else load(path)
			_family = _wanted
			_wanted = ""
			_back.modulate.a = 0.0
			var fade := create_tween()
			fade.tween_property(_back, "modulate:a", 1.0, 0.35)
			fade.tween_callback(func() -> void: _back_old.texture = null)
			_place_scene()
	# The scene leans a little with the mouse, like looking into a window.
	var mouse := clampf(get_local_mouse_position().x / maxf(size.x, 1.0) - 0.5, -0.5, 0.5)
	if absf(mouse - _follow) > 0.002:
		_follow = lerpf(_follow, mouse, 1.0 - exp(-8.0 * delta))
		_place_scene()
