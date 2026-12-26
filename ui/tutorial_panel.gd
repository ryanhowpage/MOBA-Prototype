class_name TutorialPanel
extends CanvasLayer
## The lesson card of the tutorials: the step's title and text, Skip Step and
## Exit Tutorial, and a gold arrow over the target. The Basics shows it at the
## top center. The Delta sets side_card before adding it: a narrower card on
## the left edge, clear of the Reactor, the scoreboard and the kill feed, with
## a progress strip, optional check marks, and an arrow that waits at the edge
## of the screen while its target is out of view.

const SIDE_WIDTH := 296.0
const SIDE_LEFT := 16.0
const SIDE_TOP := 64.0
## How far from each edge of the screen the arrow stops (left, top, right,
## bottom): clear of the top bar and the ability bar.
const EDGE := Vector4(48, 110, 48, 190)
const CUT_SECONDS := 0.7

var side_card := false
var card := PanelContainer.new()
var skip := Button.new()
var exit_button := Button.new()
var proceed := Button.new()
var heading := Label.new()
var prompt := Label.new()
var arrow := Label.new()
## The arrow's shape at the edge of the screen: "▼" looks the same from three
## sides, so it can't show a direction.
var pointer := Polygon2D.new()
var strip := HBoxContainer.new()
var count := Label.new()
var checks := HFlowContainer.new()
var _curtain: ColorRect


func _ready() -> void:
	layer = 12
	if side_card:
		_curtain = ColorRect.new()
		_curtain.color = Color.BLACK
		_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
		_curtain.modulate.a = 0.0
		add_child(_curtain)
	# Clicks on the card never move the Voyager underneath (Hud.mouse_over_ui).
	card.add_to_group(SurrenderBanner.HUD_CLICK_GROUP)
	add_child(card)
	if side_card:
		card.position = Vector2(SIDE_LEFT, SIDE_TOP)
		card.custom_minimum_size.x = SIDE_WIDTH
	else:
		card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		card.offset_left = -240
		card.offset_right = 240
		card.offset_top = TopBar.bar_size().y + 8
	card.add_theme_stylebox_override("panel", DarkRelay.window_style())
	var margin := MarginContainer.new()
	card.add_child(margin)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_2)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", DarkRelay.SP_2)
	margin.add_child(column)
	if side_card:
		strip.add_theme_constant_override("separation", 3)
		column.add_child(strip)
		count.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		count.add_theme_color_override("font_color", DarkRelay.TEXT_2)
		column.add_child(count)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)
	heading.add_theme_font_override("font", DarkRelay.display_font())
	heading.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE)
	column.add_child(prompt)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_color_override("font_color", DarkRelay.TEXT_2)
	checks.add_theme_constant_override("h_separation", DarkRelay.SP_4)
	checks.hide()
	column.add_child(checks)
	DarkRelay.make_primary(proceed)
	var buttons: Container = HFlowContainer.new() if side_card else HBoxContainer.new()
	for gap in ["separation", "h_separation", "v_separation"]:
		buttons.add_theme_constant_override(gap, DarkRelay.SP_2)
	column.add_child(buttons)
	for button in [proceed, skip, exit_button]:
		buttons.add_child(button)
		button.focus_mode = Control.FOCUS_NONE
	skip.text = "Skip Step"
	exit_button.text = "Exit Tutorial"
	add_child(arrow)
	arrow.text = "▼"
	arrow.add_theme_font_size_override("font_size", DarkRelay.FS_DISPLAY)
	arrow.add_theme_constant_override("outline_size", 4)
	arrow.modulate = Color.GOLD
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.hide()
	pointer.polygon = PackedVector2Array([Vector2(0, 20), Vector2(-14, -16), Vector2(0, -8), Vector2(14, -16)])
	pointer.hide()
	arrow.add_child(pointer)


func present(number: int, total: int, title: String, text: String, trigger: String) -> void:
	heading.text = title if side_card else "%d / %d   %s" % [number, total, title]
	prompt.text = text
	var finished := trigger == "finish"
	proceed.visible = trigger == "continue" or finished
	proceed.text = "Play A Bot Match" if finished else "Continue"
	skip.disabled = finished
	exit_button.text = "Main Menu" if finished else "Exit Tutorial"
	if side_card:
		skip.visible = not finished
		count.text = "Step %d Of %d" % [number, total]
		_show_progress(number, total)


func _show_progress(number: int, total: int) -> void:
	while strip.get_child_count() < total:
		var bar := ColorRect.new()
		bar.custom_minimum_size.y = 4
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.add_child(bar)
	for i in total:
		(strip.get_child(i) as ColorRect).color = DarkRelay.GOOD if i < number - 1 \
			else DarkRelay.GOLD if i == number - 1 else DarkRelay.HULL_EDGE


## A row of small goals under the text: [label, done] each. Empty hides it.
func set_checks(list: Array) -> void:
	for c in checks.get_children():
		checks.remove_child(c)
		c.queue_free()
	for goal in list:
		checks.add_child(DarkRelay.label(("✓ " if goal[1] else "○ ") + str(goal[0]), DarkRelay.FS_BODY,
			DarkRelay.GOOD if goal[1] else DarkRelay.SIGNAL))
	checks.visible = not list.is_empty()


## Moves the side card down to `y` when something else fills the corner.
func set_top(y: float) -> void:
	card.position.y = maxf(SIDE_TOP, y)


## The match jumps ahead: the picture goes black and fades back in.
func cut() -> void:
	_curtain.modulate.a = 1.0


func _process(delta: float) -> void:
	if side_card:
		card.reset_size()  # shrinks back after a longer step
	if _curtain != null and _curtain.modulate.a > 0.0:
		_curtain.modulate.a = maxf(0.0, _curtain.modulate.a - delta / CUT_SECONDS)


func point_at(camera: Camera3D, target: Variant) -> void:
	arrow.visible = target is Vector3 and camera != null and (side_card or not camera.is_position_behind(target))
	if not arrow.visible:
		return
	var pulse := sin(Time.get_ticks_msec() * 0.006)
	arrow.rotation = 0.0
	arrow.pivot_offset = arrow.size / 2
	arrow.self_modulate.a = 1.0
	pointer.hide()
	if side_card:
		var view := arrow.get_viewport_rect().size
		var room := Rect2(EDGE.x, EDGE.y, maxf(1.0, view.x - EDGE.x - EDGE.z), maxf(1.0, view.y - EDGE.y - EDGE.w))
		if camera.is_position_behind(target) or not room.has_point(camera.unproject_position(target)):
			var way := screen_way(camera, target)
			var spot := edge_spot(room, way)
			# The card covers part of the left edge: wait beside it.
			var box := card.get_global_rect().grow(24.0)
			if box.has_point(spot):
				spot.x = box.end.x
			pointer.position = arrow.size / 2
			pointer.show()
			arrow.self_modulate.a = 0.0
			arrow.rotation = way.angle() - PI / 2
			arrow.position = spot - arrow.size / 2 + way * pulse * 5
			return
	arrow.position = camera.unproject_position(target + Vector3.UP) - Vector2(arrow.size.x / 2, 40 + pulse * 5)


## Which way on the screen `target` lies from the middle of the picture. Works
## for spots behind the camera too, since it compares points on the ground.
static func screen_way(camera: Camera3D, target: Vector3) -> Vector2:
	var look := -camera.global_basis.z
	var middle := camera.global_position + look * (camera.global_position.y / maxf(-look.y, 0.05))
	var off := target - middle
	var up := Vector3(look.x, 0.0, look.z).normalized()
	var way := Vector2(off.dot(camera.global_basis.x), -off.dot(up))
	return way.normalized() if way.length() > 0.01 else Vector2.DOWN


## Where a line from the middle of `room` along `way` leaves it.
static func edge_spot(room: Rect2, way: Vector2) -> Vector2:
	var half := room.size / 2
	var reach := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	return room.get_center() + way * reach
