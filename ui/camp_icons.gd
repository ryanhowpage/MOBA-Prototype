class_name CampIcons
extends RefCounted
## Minimap marks for jungle camps, one shape per kind of camp, so players can
## tell the new Relay Prime camps apart at a glance. Filled while the camp is
## up, a faint outline while it waits to come back. Camps without their own
## case keep the plain dot (gold when up, hollow ring when waiting).
##
## Each camp monster thread adds its own case to draw(), keyed by the camp's
## model id (JungleCamp.model_id, else its CampData.model_id).

## The Raider Pack's ember, the same as their visors (RaiderModel.EMBER).
const RAIDER := Color("FF6A2B")
## Scrap Scouts' amber, the same as their sensor eyes (ScrapScoutModel.SENSOR).
const SCOUT := Color("FFA040")
## The Overclock Sentinel's hot amber, the same as its core (SentinelModel.OVERCLOCK).
const SENTINEL := Color("FF9A3C")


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


## Whether `camp` is up, as far as the viewer's team knows.
static func is_up(camp) -> bool:
	return camp.shown_up(Game.viewer_team()) if camp.has_method("shown_up") else camp.is_alive()


## Draws `camp`'s mark on `canvas` (a CanvasItem, the minimap) at `c`, as
## the viewer's team knows it (JungleCamp.shown_up), so an enemy clearing a
## camp in fog doesn't empty its icon.
static func draw(canvas: CanvasItem, c: Vector2, camp) -> void:
	var up := is_up(camp)
	match id_of(camp):
		"prism_koi":
			var color := Color("b476ff")
			color.a = 0.9 if up else 0.4
			var pts := PackedVector2Array([c + Vector2(4, 0), c + Vector2(1, -2), c + Vector2(-2, 0), c + Vector2(-4, -2), c + Vector2(-4, 2), c + Vector2(-2, 0), c + Vector2(1, 2), c + Vector2(4, 0)])
			canvas.draw_polyline(pts, color, 1.2)
		"scrap_scout":
			_scout(canvas, c, up)
		"raider":
			_raider(canvas, c, up)
		"sentinel":
			_sentinel(canvas, c, up)
		_:
			var r := 3.0 if camp.is_major else 2.0
			if up:
				canvas.draw_circle(c, r, Color(Game.neutral_color(), 0.75))
			else:
				canvas.draw_arc(c, r, 0.0, TAU, 10, Color(Game.neutral_color(), 0.35), 1.0)


## Scrap Scouts: a small upward chevron (a scout's arrowhead) in amber.
static func _scout(canvas: CanvasItem, c: Vector2, up: bool) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -3.5), c + Vector2(3.2, 2.6), c + Vector2(0, 1.0), c + Vector2(-3.2, 2.6)])
	if up:
		canvas.draw_colored_polygon(pts, Color(SCOUT, 0.9))
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(DarkRelay.VOID, 0.8), 1.0)
	else:
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(SCOUT, 0.4), 1.0)


## Raider Pack: two crossed cleavers in ember.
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


## The Overclock Sentinel (buff camp): a six-toothed amber cog with a dark
## hub, a size up from the other camps so the buff reads first.
static func _sentinel(canvas: CanvasItem, c: Vector2, up: bool) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		# Each tooth: two points out at the tip, two in at the root.
		var a := TAU * (float(i) - 0.5) / 24.0
		var r := 5.0 if (i % 4) in [0, 1] else 3.6
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	if up:
		canvas.draw_colored_polygon(pts, Color(SENTINEL, 0.95))
		var ring := pts.duplicate()
		ring.append(ring[0])
		canvas.draw_polyline(ring, Color(DarkRelay.VOID, 0.8), 1.0)
		canvas.draw_circle(c, 1.5, Color(DarkRelay.VOID, 0.9))
	else:
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color(SENTINEL, 0.4), 1.0)
