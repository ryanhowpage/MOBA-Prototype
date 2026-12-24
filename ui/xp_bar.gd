class_name XpBar
extends Control
## The account level bar: XP into this level out of what the level needs.

const HEIGHT := 8.0

var ratio := 0.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()


func _init() -> void:
	custom_minimum_size.y = HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(state: Dictionary) -> void:
	ratio = ratio_of(state)


static func ratio_of(state: Dictionary) -> float:
	return float(state.get("into", 0)) / maxf(1.0, float(state.get("need", 1)))


static func draw_on(canvas: CanvasItem, rect: Rect2, fill: float) -> void:
	canvas.draw_rect(rect, DarkRelay.INSET)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(fill, 0.0, 1.0), rect.size.y)), DarkRelay.UI_LINE)
	canvas.draw_rect(rect, DarkRelay.HULL_EDGE, false, 1.0)


func _draw() -> void:
	draw_on(self, Rect2(0, (size.y - HEIGHT) * 0.5, size.x, HEIGHT), ratio)
