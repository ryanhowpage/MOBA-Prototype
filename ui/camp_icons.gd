class_name CampIcons
extends RefCounted
## Minimap marks for jungle camps, one shape per kind of camp, so players can
## tell the new Relay Prime camps apart at a glance. Filled while the camp is
## up, a faint outline while it waits to come back. Camps without their own
## case keep the plain dot (gold when up, hollow ring when waiting).
##
## Each camp monster thread adds its own case to draw(), keyed by the camp's
## model id (JungleCamp.model_id, else its CampData.model_id).

## The Raider pack's ember, the same as their visors (RaiderModel.EMBER).
const RAIDER := Color("FF6A2B")
## Scrap scouts' amber, the same as their sensor eyes (ScrapScoutModel.SENSOR).
const SCOUT := Color("FFA040")


## The model id a camp's icon is chosen by, or "" if unknown.
static func id_of(camp) -> String:
	if camp == null or not is_instance_valid(camp):
		return ""
	if str(camp.get("model_id")) != "" and camp.get("model_id") != null:
		return str(camp.model_id)
	var kind = camp.get("kind_id")
	if kind != null and str(kind) != "":
		return str(kind)
	if camp.get("data") != null:
		return str(camp.data.model_id)
	return ""


## Draws `camp`'s mark on `canvas` (a CanvasItem, the minimap) at `c`.
static func draw(canvas: CanvasItem, c: Vector2, camp) -> void:
	var up: bool = camp.is_alive()
	match id_of(camp):
		"scrap_scout":
			_scout(canvas, c, up)
		"raider":
			_raider(canvas, c, up)
		_:
			var r := 3.0 if camp.is_major else 2.0
			if up:
				canvas.draw_circle(c, r, Color(Game.NEUTRAL_COLOR, 0.75))
			else:
				canvas.draw_arc(c, r, 0.0, TAU, 10, Color(Game.NEUTRAL_COLOR, 0.35), 1.0)


## Scrap scouts: a small upward chevron (a scout's arrowhead) in amber.
static func _scout(canvas: CanvasItem, c: Vector2, up: bool) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -3.5), c + Vector2(3.2, 2.6), c + Vector2(0, 1.0), c + Vector2(-3.2, 2.6)])
	if up:
		canvas.draw_colored_polygon(pts, Color(SCOUT, 0.9))
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(DarkRelay.VOID, 0.8), 1.0)
	else:
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(SCOUT, 0.4), 1.0)


## Raider pack: two crossed cleavers in ember.
static func _raider(canvas: CanvasItem, c: Vector2, up: bool) -> void:
	var a := [c + Vector2(-3.0, -3.0), c + Vector2(3.0, 3.0)]
	var b := [c + Vector2(3.0, -3.0), c + Vector2(-3.0, 3.0)]
	if up:
		for l in [a, b]:
			canvas.draw_line(l[0], l[1], Color(DarkRelay.VOID, 0.8), 3.2)
		for l in [a, b]:
			canvas.draw_line(l[0], l[1], Color(RAIDER, 0.95), 1.8)
	else:
		for l in [a, b]:
			canvas.draw_line(l[0], l[1], Color(RAIDER, 0.4), 1.0)
