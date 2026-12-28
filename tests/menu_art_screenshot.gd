extends Node
## Checks the main menu key art (ui/menu_key_art.gd) keeps the menu readable.
## Needs a display, not --headless:
##   godot --path . res://tests/menu_art_screenshot.tscn -- /tmp/shots
## Opens the menu at 1280x720, 1600x900 and 1920x1080 and, for every
## teamfight clip, measures how bright the background is behind the menu
## column (with the column hidden) at the start, middle and end of the clip,
## and saves menu_<w>x<h>_<clip>.png with the menu shown.
## The background behind the text must stay dark (mean luminance under
## MAX_LUMA, and few bright pixels), so the light menu text keeps its contrast.
## Prints PASS/FAIL lines and exits with code 1 on any failure.

const SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
## Highest mean luminance (0..1) allowed behind the menu column.
const MAX_LUMA := 0.16
## Highest share of bright pixels (luminance over 0.6) allowed behind it.
const MAX_BRIGHT := 0.03

var _dir := "user://"
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	# This checks the Fight Clips background (tests/menu_scene_3d_screenshot
	# checks the default live 3D scene).
	Display.menu_background = Display.MENU_BG_CLIPS
	tree.change_scene_to_file("res://menu.tscn")
	await _frames(4)
	var menu: MainMenu = tree.current_scene
	var art: MenuKeyArt = menu.get_node("KeyArt")
	var deadline := Time.get_ticks_msec() + 10000
	while art._clips.size() < MenuKeyArt.CLIPS.size() and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	_check(art._clips.size() == MenuKeyArt.CLIPS.size() and art._clips.size() > 0,
		"all %d teamfight clips load" % MenuKeyArt.CLIPS.size())
	_check(art._front.is_playing(), "a clip is playing")
	art.set_process(false)   # no crossfades during the measurement
	for sz in SIZES:
		get_window().size = sz
		await _frames(4)
		var col: Control = art.column
		for i in art._clips.size():
			_show_clip(art, i)
			art._layout()
			await _frames(6)
			var length := art._front.get_stream_length()
			var worst := [0.0, 0.0]
			for at in [0.2, length * 0.5, maxf(length - 0.8, 0.2)]:
				_show_clip(art, i, at)
				col.modulate.a = 0.0
				await _frames(6)
				var r := Rect2i(col.get_global_rect()).grow(8)
				var stats := _luma(get_viewport().get_texture().get_image(), r)
				worst = [maxf(worst[0], stats[0]), maxf(worst[1], stats[1])]
			col.modulate.a = 1.0
			_show_clip(art, i, length * 0.5)
			await _frames(6)
			get_viewport().get_texture().get_image().save_png(_dir.path_join("menu_%dx%d_%d.png" % [sz.x, sz.y, i + 1]))
			_check(worst[0] <= MAX_LUMA and worst[1] <= MAX_BRIGHT,
				"%dx%d clip %d: behind the menu mean luma %.3f, bright %.1f%% (worst of 3 moments)" % [sz.x, sz.y, i + 1, worst[0], worst[1] * 100.0])
		_check(col.get_global_rect().end.y <= sz.y and col.get_global_rect().position.y >= 0, "%dx%d: menu column fits the window" % [sz.x, sz.y])
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Mean luminance and share of bright pixels inside `r`.
func _luma(img: Image, r: Rect2i) -> Array:
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var total := 0.0
	var bright := 0
	var n := 0
	for y in range(r.position.y, r.end.y, 3):
		for x in range(r.position.x, r.end.x, 3):
			var c := img.get_pixel(x, y)
			var l := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			total += l
			if l > 0.6:
				bright += 1
			n += 1
	return [total / maxf(n, 1), float(bright) / maxf(n, 1)]


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Jumps straight to clip `i`, `at` seconds in.
func _show_clip(art: MenuKeyArt, i: int, at := 0.0) -> void:
	art._index = i
	art._back.stop()
	art._back.modulate.a = 0.0
	art._start(art._front, i)
	if at > 0.0:
		art._front.stream_position = at
	art._front.modulate.a = 1.0
	art._fading = false
