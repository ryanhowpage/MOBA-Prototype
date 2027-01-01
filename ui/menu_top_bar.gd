class_name MenuTopBar
extends Control
## The bar across the top of the main menu: the logo (back to the front of the
## menu), Shop, Collection, Play, Patch Notes and Settings, and small buttons for
## Feedback, the website, Discord and Quit. It stays on top of every menu screen
## with the open one lit, so no screen needs its own way back.
##
## Screens under it start at `height()`. `cover` puts solid hull behind the bar
## while a screen hides the 3D ship.

signal chosen(id: StringName)

const HOME := &"home"
const SHOP := &"shop"
const COLLECTION := &"collection"
const PLAY := &"play"
const NOTES := &"notes"
const SETTINGS := &"settings"
const FEEDBACK := &"feedback"
const WEBSITE := &"website"
const DISCORD := &"discord"
const QUIT := &"quit"
## The menu is laid out for windows from SMALL to BIG; in between it grows with
## the window, and under SMALL all of it shrinks together.
const SMALL := Vector2(1280, 720)
const BIG := Vector2(1920, 1080)
const NAV := [[SHOP, "Shop"], [COLLECTION, "Collection"], [PLAY, "Play"], [NOTES, "Patch Notes"], [SETTINGS, "Settings"]]
const FEEDBACK_SVG := '<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><path d="M4 4.5h16v11.5h-9l-4 4v-4H4z" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linejoin="round"/><path d="M8 9h8M8 12h5" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/></svg>'
const WEBSITE_SVG := '<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><g fill="none" stroke="#FFFFFF" stroke-width="1.8"><circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><path d="M3.5 9h17M3.5 15h17"/></g></svg>'
const QUIT_SVG := '<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><path d="M7 6.3a8 8 0 1 0 10 0M12 3v9" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round"/></svg>'
## A glint of light that crosses the logo every few seconds. Shader only, so
## the logo itself never moves or resizes.
const LOGO_SHADER := """
shader_type canvas_item;
uniform float width = 600.0;
uniform float period = 9.0;
uniform vec4 glint : source_color = vec4(1.0);
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float t = fract(TIME / period) * 2.2 - 0.6;
	float x = local.x / width - local.y / width * 0.35;
	float band = exp(-pow((x - t) / 0.06, 2.0));
	COLOR.rgb = mix(COLOR.rgb, glint.rgb, band * 0.55 * COLOR.a);
}
"""

var logo := TextureRect.new()
## "DEV BUILD" under the logo, in the DEV client only.
var tag: Label = null
var buttons := {}
var _home := Button.new()
var _hull := Panel.new()
var _icon_size := 0
var _fade: Tween


func _init() -> void:
	name = "TopBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_build()
	get_viewport().size_changed.connect(_fit)
	_fit()


## How big the menu is drawn: 0 in a SMALL window, 1 in a BIG one.
static func grade(window: Vector2) -> float:
	return clampf(minf((window.x - SMALL.x) / (BIG.x - SMALL.x), (window.y - SMALL.y) / (BIG.y - SMALL.y)), 0.0, 1.0)


## How much the whole menu shrinks in a window smaller than SMALL.
static func shrink(window: Vector2) -> float:
	return clampf(minf(window.x / SMALL.x, window.y / SMALL.y), 0.05, 1.0)


## Pixels of the window the bar takes at the top.
static func height(window: Vector2) -> float:
	return roundf(lerpf(72.0, 104.0, grade(window)) * shrink(window))


## Lights the button of the open screen ("" or HOME for none).
func light(id: StringName) -> void:
	for key: StringName in [SHOP, COLLECTION, PLAY, NOTES]:
		var b: Button = buttons[key]
		b.set_pressed_no_signal(key == id)
	# Play is lit cyan as it is; open, it shows its brightest face.
	var box: StyleBox = buttons[PLAY].get_theme_stylebox("hover" if id == PLAY else "normal")
	buttons[PLAY].add_theme_stylebox_override("pressed", box)
	buttons[PLAY].add_theme_stylebox_override("hover_pressed", box)


## Solid hull behind the bar, for a screen that covers the ship.
func cover(on: bool, seconds := 0.0) -> void:
	if _fade != null:
		_fade.kill()
	if seconds <= 0.0:
		_hull.modulate.a = float(on)
		return
	_fade = create_tween()
	_fade.tween_property(_hull, "modulate:a", float(on), seconds)


func _build() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("0A0E19")
	box.border_color = Color(DarkRelay.STEEL, 0.55)
	box.border_width_bottom = 1
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 10
	_hull.add_theme_stylebox_override("panel", box)
	# A screen under the bar never gets a click meant for the bar.
	_hull.mouse_filter = Control.MOUSE_FILTER_STOP
	_hull.modulate.a = 0.0
	add_child(_hull)

	_home.name = "LogoButton"
	_home.flat = true
	_home.tooltip_text = "Main Menu (Esc)"
	_home.focus_mode = Control.FOCUS_NONE
	_home.pressed.connect(chosen.emit.bind(HOME))
	_home.mouse_entered.connect(func() -> void: logo.self_modulate = Color(1.25, 1.25, 1.25))
	_home.mouse_exited.connect(func() -> void: logo.self_modulate = Color.WHITE)
	add_child(_home)
	logo.name = "Logo"
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glint := ShaderMaterial.new()
	glint.shader = Shader.new()
	glint.shader.code = LOGO_SHADER
	glint.set_shader_parameter("glint", DarkRelay.SIGNAL)
	logo.material = glint
	add_child(logo)
	if BuildChannel.is_dev():
		tag = Label.new()
		tag.name = "BetaTag"
		tag.text = "D E V   B U I L D"
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_font_override("font", DarkRelay.display_font(true))
		tag.add_theme_color_override("font_color", DarkRelay.WARN)
		tag.add_theme_color_override("font_outline_color", DarkRelay.VOID)
		tag.add_theme_constant_override("outline_size", 4)
		add_child(tag)

	for entry: Array in NAV:
		var b := Button.new()
		b.text = entry[1]
		b.clip_text = true
		_add(b, entry[0])
		if entry[0] != SETTINGS:
			b.toggle_mode = true
			# The open screen's button stays lit; the menu decides which one that is.
			b.toggled.connect(func(on: bool) -> void: b.set_pressed_no_signal(not on))
	var play: Button = buttons[PLAY]
	DarkRelay.make_primary(play)
	play.add_theme_font_override("font", DarkRelay.display_font(true))
	_add_icon(FEEDBACK, "FeedbackButton")
	_add_icon(WEBSITE, "WebsiteButton")
	_add_icon(DISCORD, "DiscordButton")
	_add_icon(QUIT, "QuitButton")
	buttons[DISCORD].add_theme_color_override("icon_normal_color", MainMenu.COL_DISCORD)
	buttons[DISCORD].add_theme_color_override("icon_focus_color", MainMenu.COL_DISCORD)
	buttons[DISCORD].add_theme_color_override("icon_hover_color", MainMenu.COL_DISCORD.lightened(0.3))


func _add(b: Button, id: StringName) -> void:
	buttons[id] = b
	b.pressed.connect(chosen.emit.bind(id))
	add_child(b)


func _add_icon(id: StringName, button_name: String) -> void:
	var b := Button.new()
	b.name = button_name
	b.theme_type_variation = DarkRelay.ICON_BUTTON
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	for state in ["normal", "focus"]:
		b.add_theme_color_override("icon_%s_color" % state, DarkRelay.TEXT_2)
	b.add_theme_color_override("icon_hover_color", Color.WHITE)
	b.add_theme_color_override("icon_pressed_color", DarkRelay.UI_LINE)
	_add(b, id)


## Lays the bar out for this window.
func _fit() -> void:
	var window := get_viewport_rect().size
	var k := grade(window)
	var s := shrink(window)
	var wide := window.x / s
	scale = Vector2.ONE * s
	size = Vector2(wide, lerpf(72.0, 104.0, k))
	var middle := roundf(size.y * 0.5)
	_hull.size = size
	var edge := roundf(lerpf(24.0, 44.0, k))
	# The logo, with the DEV tag's line under it.
	var tall := roundf(lerpf(36.0, 54.0, k))
	var shape := RelayLogo.row_size()
	var logo_size := Vector2(roundf(tall * shape.x / shape.y), tall)
	if logo.size != logo_size or logo.texture == null:
		logo.texture = RelayLogo.row_texture(tall * 2.0)
		logo.custom_minimum_size = logo_size
		logo.size = logo_size
		(logo.material as ShaderMaterial).set_shader_parameter("width", logo_size.x)
	var tag_h := roundf(lerpf(15.0, 20.0, k)) if tag != null else 0.0
	logo.position = Vector2(edge, roundf(middle - (tall + tag_h) * 0.5))
	if tag != null:
		tag.add_theme_font_size_override("font_size", roundi(lerpf(10.0, 13.0, k)))
		tag.position = Vector2(edge, logo.position.y + tall - 1.0)
		tag.size = Vector2(logo_size.x, tag_h)
	_home.position = Vector2(edge, 4)
	_home.size = Vector2(logo_size.x, size.y - 8.0)
	# The five big buttons, Play in the middle of the window.
	var gap := roundf(lerpf(8.0, 16.0, k))
	var nav := Vector2(lerpf(128.0, 170.0, k), lerpf(44.0, 58.0, k)).round()
	var big := Vector2(lerpf(186.0, 290.0, k), lerpf(58.0, 88.0, k)).round()
	var x := roundf(wide * 0.5 - big.x * 0.5 - 2.0 * (nav.x + gap))
	for entry: Array in NAV:
		var b: Button = buttons[entry[0]]
		var box := big if entry[0] == PLAY else nav
		b.add_theme_font_size_override("font_size", roundi(lerpf(26.0, 40.0, k) if entry[0] == PLAY else lerpf(17.0, 22.0, k)))
		b.size = box
		b.position = Vector2(x, roundf(middle - box.y * 0.5))
		x += box.x + gap
	# The small buttons, from the right.
	var side := roundf(lerpf(38.0, 52.0, k))
	var apart := roundf(lerpf(6.0, 14.0, k))
	var icon := roundi(side * 0.56)
	x = wide - edge - 4.0 * side - 3.0 * apart
	for id: StringName in [FEEDBACK, WEBSITE, DISCORD, QUIT]:
		var b: Button = buttons[id]
		if icon != _icon_size:
			b.icon = MainMenu.svg_icon({FEEDBACK: FEEDBACK_SVG, WEBSITE: WEBSITE_SVG, DISCORD: MainMenu.DISCORD_SVG, QUIT: QUIT_SVG}[id], icon)
		b.size = Vector2(side, side)
		b.position = Vector2(x, roundf(middle - side * 0.5))
		x += side + apart
	_icon_size = icon
