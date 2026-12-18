class_name JammerMapView
extends Control
## Top-down Relay Prime drawn straight from its MapLayout (data/map/three_lane.tres)
## for the Jammer spot pick in Voyager select: deck, river, terrain blocks,
## lanes, camps, towers and bases, with each team's five Jammer rings on top.
## Nothing here needs a built map, so it works before the match exists.
##
## The panel (ui/jammer_pick_panel.gd) owns the state; this view only draws
## it and reports the ring under the mouse.

signal ring_hovered(spot: int)
signal ring_clicked(spot: int)

const LAYOUT: MapLayout = preload("res://data/map/three_lane.tres")
const GROUND := DarkRelay.VOID
const DECK := DarkRelay.BUTTON_HOVER
const BLOCK := DarkRelay.HULL
const RIVER := Color("2F5A86")
const LANE := Color("8D8470")
const CAMP := Color("C9A23A")
const SHADE := Color(DarkRelay.VOID, 0.72)
const GOLD := DarkRelay.WARN
const RING_COLORS := [Color("3FB8F5"), Color("F05A5A")]  # team rings, not status colors

## Blue-side spot positions (x, z); red's are turned half a turn.
var spots := PackedVector2Array()
var ring_radius := 6.0
## The team whose rings can be clicked (the captain's), or -1.
var clickable_team := -1
## Teams whose rings are drawn; the other halves are shaded.
var shown_teams: Array = [0]
## Gold highlight for the player's own pick (players); spectators see team colors.
var gold_pick := true
## Per team: chosen spot, hovered spot, pinged spot (-1 = none).
var picks := [-1, -1]
var hovers := [-1, -1]
var pings := [-1, -1]
## Labels for the halves, per team ("Your half", "Hidden from Blue", ...).
var half_labels := ["", ""]

var _half := 80.0
var _deck := PackedVector2Array()
var _blocks: Array = []
var _lanes: Array = []
var _towers: Array = []
var _camps := PackedVector2Array()
var _cores: Array = []
var _hover := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_build_geometry()
	resized.connect(queue_redraw)


func _build_geometry() -> void:
	var lay := LAYOUT
	_deck = Terrain.deck_outline(lay)
	_half = 0.0
	for p in _deck:
		_half = maxf(_half, maxf(absf(p.x), absf(p.y)))
	_half += 4.0
	_blocks = Terrain.mirrored_blocks(lay)
	for i in lay.lane_paths.size():
		var pts := PackedVector3Array()
		for p in lay.lane_paths[i]:
			pts.append(lay.world(p, Game.TEAM_BLUE))
		var lane := Lane.new("", pts, lay.lane_width)
		_lanes.append(pts)
		var dists: PackedFloat32Array = lay.lane_tower_distances[i] if i < lay.lane_tower_distances.size() else PackedFloat32Array()
		for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
			for d in dists:
				var w := lane.team_point(t, d)
				_towers.append([Vector2(w.x, w.z), t])
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for p in lay.core_towers:
			var w := lay.world(p, t)
			_towers.append([Vector2(w.x, w.z), t])
		var c := lay.world(lay.core, t)
		_cores.append([Vector2(c.x, c.z), t])
		for list in [lay.minor_camps, lay.major_camps, lay.extra_camps]:
			for p in list:
				var w := lay.world(p, t)
				_camps.append(Vector2(w.x, w.z))


## Map extent and scale: a square fitted in the control, centered.
func _scale() -> float:
	return minf(size.x, size.y) / (_half * 2.0)


func to_view(p: Vector2) -> Vector2:
	return size * 0.5 + p * _scale()


func from_view(v: Vector2) -> Vector2:
	return (v - size * 0.5) / _scale()


## World (x, z) of `team`'s spot `i`.
func spot_world(team: int, i: int) -> Vector2:
	var w := LAYOUT.world(spots[i], team)
	return Vector2(w.x, w.z)


## The clickable team's ring under view point `v`, or -1.
func ring_at(v: Vector2) -> int:
	if clickable_team < 0:
		return -1
	var w := from_view(v)
	for i in spots.size():
		if w.distance_to(spot_world(clickable_team, i)) <= ring_radius:
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := ring_at(event.position)
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h >= 0 else Control.CURSOR_ARROW
			ring_hovered.emit(h)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := ring_at(event.position)
		if i >= 0:
			ring_clicked.emit(i)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover >= 0:
		_hover = -1
		ring_hovered.emit(-1)


func _draw() -> void:
	var s := _scale()
	var frame := StyleBoxFlat.new()
	frame.bg_color = GROUND
	frame.border_color = VoyagerSelectLayout.BORDER
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(DarkRelay.R_PANEL)
	frame.corner_detail = 1
	var side := minf(size.x, size.y)
	draw_style_box(frame, Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)))
	var deck := _view_poly(_deck)
	draw_colored_polygon(deck, DECK)
	var h := _half
	# The river, corner to corner, kept on the deck.
	var rw := LAYOUT.river_width * 0.5 / sqrt(2.0)
	var band := PackedVector2Array([Vector2(-h - rw, -h + rw), Vector2(-h + rw, -h - rw), Vector2(h + rw, h - rw), Vector2(h - rw, h + rw)])
	for part in Geometry2D.intersect_polygons(_deck, band):
		draw_colored_polygon(_view_poly(part), Color(RIVER, 0.9))
	for b in _blocks:
		var poly := _view_poly(b)
		if poly.size() >= 3:
			draw_colored_polygon(poly, BLOCK)
	for pts in _lanes:
		var line := PackedVector2Array()
		for p in pts:
			line.append(to_view(Vector2(p.x, p.z)))
		draw_polyline(line, Color(LANE, 0.85), LAYOUT.lane_width * 0.66 * s, true)
	for c in _camps:
		draw_circle(to_view(c), 1.4 * s, CAMP)
	for t in _towers:
		var r := 1.8 * s
		draw_rect(Rect2(to_view(t[0]) - Vector2(r, r), Vector2(r, r) * 2.0), Game.team_color(t[1]))
	for c in _cores:
		draw_circle(to_view(c[0]), 4.0 * s, Game.team_color(c[1]))
	# Halves this viewer can't see are shaded (blue's half is where z > x).
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		if not shown_teams.has(t):
			var big := h * 3.0
			var tri := PackedVector2Array([Vector2(-big, -big), Vector2(-big, big), Vector2(big, big)]) if t == Game.TEAM_BLUE \
				else PackedVector2Array([Vector2(-big, -big), Vector2(big, -big), Vector2(big, big)])
			for part in Geometry2D.intersect_polygons(_deck, tri):
				draw_colored_polygon(_view_poly(part), SHADE)
	var font := ThemeDB.fallback_font
	var label_at := [Vector2(-h * 0.52, h * 0.62), Vector2(h * 0.52, -h * 0.58)]
	for t in 2:
		var text: String = half_labels[t]
		if text != "":
			var fs := int(clampf(5.5 * s, 11.0, 18.0))
			var col := Color("C5D2EA") if shown_teams.has(t) else Color("8D9BB8")
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, to_view(label_at[t]) - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		if shown_teams.has(t):
			for i in spots.size():
				_draw_ring(t, i, s, font)


func _draw_ring(team: int, i: int, s: float, font: Font) -> void:
	var c := to_view(spot_world(team, i))
	var base: Color = RING_COLORS[team]
	var chosen: bool = picks[team] == i
	var lit: bool = not chosen and (hovers[team] == i or pings[team] == i or (team == clickable_team and _hover == i))
	var col := (GOLD if gold_pick else base) if chosen else base
	var r := ring_radius * s
	if chosen or lit:
		draw_circle(c, r, Color(col, 0.28 if chosen else 0.16))
	var faded := not chosen and not lit and not gold_pick
	var ring_col := Color(col, 0.55) if faded else col
	var width := (1.4 if chosen else (1.2 if lit else 0.8)) * s * 0.5 + 1.0
	if chosen:
		draw_arc(c, r, 0.0, TAU, 48, ring_col, width, true)
	else:
		var dashes := 16
		for d in dashes:
			var a0 := TAU * d / dashes
			draw_arc(c, r, a0, a0 + TAU / dashes * 0.62, 6, ring_col, width, true)
	var inner := 3.2 * s
	draw_circle(c, inner, col if chosen else GROUND)
	draw_arc(c, inner, 0.0, TAU, 24, col, maxf(1.0, 0.35 * s), true)
	var fs := int(clampf(4.4 * s, 10.0, 18.0))
	var num := str(i + 1)
	var sz := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, c + Vector2(-sz.x * 0.5, fs * 0.36), num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GROUND if chosen else col)


func _view_poly(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(to_view(p))
	return out
