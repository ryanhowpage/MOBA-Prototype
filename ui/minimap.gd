class_name Minimap
extends Control
## Top-down map of the lane in the corner of the screen: towers, cores,
## minions, champions and wards as team-colored marks, and a box showing what
## the camera sees. Ground your team can't see is shaded (ui/minimap_fog.gd),
## and enemy units hidden by the fog of war are left off (once the fog exists;
## until then everything is shown).
##
## Left-click or drag: move the camera there (CameraRig.peek_at).
## Alt + left-click (or V over it): ping that spot (core/player_controller.gd).
## Ctrl + left-drag: draw a stroke your team sees for a few seconds
## (Pings.draw_stroke; data/ping_rules.tres sets how long and how many).
## While an attack-move or a Normal Cast aim waits, a left-click aims there
## instead (core/player_controller.gd takes it before the minimap sees it).
## Settings > Gameplay > Minimap sets its size and side (ui/hud.gd) and
## whether Voyagers show as portraits or letter dots.
## Right-click (hold and drag to steer): move your champion there. The minimap
## only emits move_ordered; the player controller turns it into an order, which
## online goes to the server like any other move.

## Margin around the playable ground that the minimap also shows (meters).
const MARGIN := Vector2(4.0, 4.0)
const COL_GROUND := DarkRelay.VOID
const COL_LANE := DarkRelay.HULL
const SWEEP_SECONDS := 4.0
## How long the ring marking a minimap move order stays (seconds).
const MOVE_MARK_SECONDS := 0.6
## How much of the fog shade (ui/minimap_fog.gd) goes over the painted art.
const ART_FOG := 0.8

var champ = null
## Emitted with the world point under a left-click (used to pick a base
## teleport destination).
signal world_clicked(p)
## Emitted with the world point under a right-click, and again as the mouse
## moves while the right button is held (`fresh` is false for those).
signal move_ordered(p, fresh)
## A stroke the player drew was refused (spam limit): why, for the HUD feed.
signal draw_refused(why: String)
## Set while the player is picking a teleport destination: lights them up.
var show_teleports := false
var calldown_click := Callable()
## Ground area the minimap covers (half-extents in x and z), from the map in play.
var world_half := Vector2(52.0, 15.0)
## World points of the way to walk, dashed in gold with a ring at the end (a new
## player's first match, ui/first_match_guide.gd). Empty draws nothing.
var guide_path := PackedVector3Array()
var _dragging_camera := false
var _steering := false
## Ctrl + left-drag: the stroke being drawn (world x/z points), while drawing.
var _drawing := false
var _stroke := PackedVector2Array()
var _move_mark := Vector2.ZERO
var _move_mark_left := 0.0
## Painted art of the map in play (ui/minimap_art.gd); null draws the map.
var _art: Texture2D = null
## Shading over the ground the viewer's team can't see (ui/minimap_fog.gd).
var _fog := MinimapFog.new()
var _fog_on := false
var _rate := RedrawRate.new(30.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	world_half = Game.map_half + MARGIN
	_art = MinimapArt.for_current_map(world_half)
	# The art is bigger than the minimap: sample its mipmaps so it stays smooth.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_move_mark_left = maxf(0.0, _move_mark_left - delta)
	_fog_on = _fog.update(delta, world_half)
	# A release outside the window (or a lost focus) never reaches _gui_input.
	if _dragging_camera and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_end_camera_drag()
	if _steering and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_steering = false
	if _drawing and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_end_stroke()
	if _rate.due(_dragging_camera or _steering or _drawing):
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var p := from_map(_inside(event.position))
		if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and calldown_click.is_valid():
			calldown_click.call(Game.clamp_to_map(p), event.button_index == MOUSE_BUTTON_RIGHT)
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_LEFT and (_drawing or (event.pressed and event.ctrl_pressed \
				and not show_teleports and champ != null)):
			if event.pressed:
				_drawing = true
				_stroke = PackedVector2Array([Vector2(p.x, p.z)])
			else:
				_end_stroke()
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				world_clicked.emit(p)
				# Picking a teleport destination: the click is the pick, not a look.
				if not show_teleports:
					_dragging_camera = true
					_peek(p)
			else:
				_end_camera_drag()
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_steering = event.pressed
			if event.pressed:
				_order_move(event.position, true)
			accept_event()
	elif event is InputEventMouseMotion:
		# Godot keeps sending motion here while a button pressed on the minimap
		# is held, even past its edge; points are clamped to the map.
		if _drawing:
			_extend_stroke(from_map(_inside(event.position)))
			accept_event()
			return
		if _dragging_camera:
			_peek(from_map(_inside(event.position)))
		if _steering:
			_order_move(event.position, false)


## A left or right press that started on the minimap is still held.
func is_busy() -> bool:
	return _dragging_camera or _steering or _drawing


## Adds world point `p` to the stroke being drawn once the cursor has moved
## far enough; a stroke that reaches the point cap is sent.
func _extend_stroke(p: Vector3) -> void:
	var rules := PingRules.get_rules()
	var q := Vector2(p.x, p.z)
	if _stroke.is_empty() or _stroke[_stroke.size() - 1].distance_to(q) >= rules.stroke_min_step:
		_stroke.append(q)
	if _stroke.size() >= rules.stroke_max_points:
		_end_stroke()


## Sends the stroke being drawn to the team (a click with no drag draws nothing).
func _end_stroke() -> void:
	_drawing = false
	var pts := _stroke
	_stroke = PackedVector2Array()
	if pts.size() < 2 or champ == null or not is_instance_valid(champ):
		return
	var why := Pings.ensure().draw_stroke(champ, pts)
	if why != "":
		draw_refused.emit(why)


## `m` (minimap pixels) pulled inside the minimap.
func _inside(m: Vector2) -> Vector2:
	return Vector2(clampf(m.x, 0.0, size.x), clampf(m.y, 0.0, size.y))


func _peek(p: Vector3) -> void:
	var cam = Game.camera
	if cam != null and is_instance_valid(cam) and cam.has_method("peek_at"):
		cam.peek_at(p)


func _end_camera_drag() -> void:
	_dragging_camera = false
	var cam = Game.camera
	if cam != null and is_instance_valid(cam) and cam.has_method("end_peek"):
		cam.end_peek()


func _order_move(m: Vector2, fresh: bool) -> void:
	m = _inside(m)
	_move_mark = m
	_move_mark_left = MOVE_MARK_SECONDS
	move_ordered.emit(from_map(m), fresh)


## Minimap pixel -> world position on the ground.
func from_map(m: Vector2) -> Vector3:
	return Vector3(m.x / size.x * world_half.x * 2.0 - world_half.x, 0.0, m.y / size.y * world_half.y * 2.0 - world_half.y)


## True when the map in `info` (Game.map_info) has a river to draw: only the
## three-lane map (a MapLayout with objective pits). The Spire also marks a pit
## for its Beacon but has no layout, and The Delta draws its deck instead.
static func draws_river(info: Dictionary) -> bool:
	var layout = info.get("layout")
	return layout is MapLayout and not layout is TriangleLayout and not (info.get("pits", {}) as Dictionary).is_empty()


## World position on the ground -> minimap pixel.
func to_map(p: Vector3) -> Vector2:
	return Vector2(
		(p.x + world_half.x) / (world_half.x * 2.0) * size.x,
		(p.z + world_half.y) / (world_half.y * 2.0) * size.y)


func _team_color(t: int) -> Color:
	return Game.team_color(t)


## An omniscient spectator already sees every champion's normal marker.
func _show_reactor_mark(team: int) -> bool:
	var viewer := Game.spectate_team if Game.spectating else (int(champ.team) if champ is NetChampion else -1)
	return Game.is_team(viewer) and team != viewer


## Offline: an enemy Voyager whose Reactor Strain (Loud Engine) shows it on
## your minimap for a moment. Never changes world vision.
func _reactor_revealed(u) -> bool:
	if champ is NetChampion or not (u is Champion) or u.reactor_page.is_empty():
		return false
	var vt: int = champ.team if champ != null and is_instance_valid(champ) else Game.viewer_team()
	return ReactorPageNodes.minimap_revealed(u, vt)


## Duck-typed so the minimap works with or without the fog of war.
func _visible(u) -> bool:
	if u is SiegeWalker or u.has_meta("siege_walker"):
		return true
	if u is Champion and u.hidden_in_peak_drop():
		return false
	if champ == null or not is_instance_valid(champ):
		# A spectator showing one team's vision sees that team's minimap.
		var vt := Game.viewer_team()
		return vt < 0 or ("carried_cell" in u and u.carried_cell != null) or Game.can_see(vt, u)
	# A relay cell carrier shows on the enemy minimap.
	if "carried_cell" in u and u.carried_cell != null:
		return true
	if Game.has_method("can_see"):
		return Game.viewer_team() < 0 or Game.can_see(champ.team, u)
	return true


## Pit centers and their world-space radii, including shared Delta pockets only once.
static func pit_markers(pits: Dictionary) -> Dictionary:
	var markers := {}
	for key in ["salvage", "relay", "reactor"]:
		if pits.has(key):
			markers[pits[key]] = pits.radius
	for p in pits.get("pockets", []):
		markers[p] = pits.radius
	return markers


func _draw() -> void:
	var scale_x := size.x / (world_half.x * 2.0)
	var pits: Dictionary = Game.map_info.get("pits", {})
	if _art != null:
		# The painted map already shows the deck, river, lanes, rocks and walls.
		draw_texture_rect(_art, Rect2(Vector2.ZERO, size), false)
	else:
		_draw_ground(scale_x)
	_draw_marks(scale_x, pits)
	if guide_path.size() > 1:
		_draw_guide()


## The dashes keep their length around the lane's corners.
func _draw_guide() -> void:
	const DASH := 8.0
	const GAP := 6.0
	var walked := 0.0
	for i in guide_path.size() - 1:
		var a := to_map(guide_path[i])
		var b := to_map(guide_path[i + 1])
		var length := a.distance_to(b)
		var s := 0.0
		while s < length:
			var into := fposmod(walked + s, DASH + GAP)
			var on := into < DASH
			var e := minf(length, s + (DASH if on else DASH + GAP) - into + 0.01)
			if on:
				draw_line(a.lerp(b, s / length), a.lerp(b, e / length), DarkRelay.GOLD, 4.0)
			s = e
		walked += length
	draw_arc(to_map(guide_path[-1]), 9.0, 0.0, TAU, 32, DarkRelay.GOLD, 3.0, true)


## The drawn map, when there is no painted art: flat ground, the deck or
## river, lanes, rocks and walls.
func _draw_ground(scale_x: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COL_GROUND)
	var layout_in_play = Game.map_info.get("layout")
	# Triangle (3v3v3): the deck's outline instead of a river.
	if layout_in_play is TriangleLayout:
		var outline := PackedVector2Array()
		for p in TriangleMap.deck_outline(layout_in_play):
			outline.append(to_map(p))
		draw_colored_polygon(outline, Color(DarkRelay.HULL, 0.55))
		outline.append(outline[0])
		draw_polyline(outline, Color(DarkRelay.NEBULA, 0.6), 1.0)
	# River (three-lane map): corner to corner. The Spire has a pit too (its
	# Beacon) but no layout and no river.
	elif Minimap.draws_river(Game.map_info):
		var lay = Game.map_info.get("layout")
		# The square's corners (Relay Prime's kite reaches further only at the bases).
		var h: float = lay.map_half if lay != null else Game.map_half.x
		if lay != null and lay.base_corner_pull > 0.0:
			var kite := PackedVector2Array()
			for p in Game.map_bounds:
				kite.append(to_map(Vector3(p.x, 0, p.y)))
			draw_colored_polygon(kite, Color(DarkRelay.HULL, 0.55))
			kite.append(kite[0])
			draw_polyline(kite, Color(DarkRelay.NEBULA, 0.6), 1.0)
		var layout = Game.map_info.get("layout")
		var rw: float = layout.river_width if layout != null else 10.0
		draw_line(to_map(Vector3(-h, 0, -h)), to_map(Vector3(h, 0, h)), Color(DarkRelay.NEBULA, 0.35), rw * scale_x)
	# Lanes, drawn along their paths.
	for l in Game.lanes:
		var pts := PackedVector2Array()
		for p in l.points:
			pts.append(to_map(p))
		draw_polyline(pts, COL_LANE, maxf(2.0, l.width * scale_x))
		for p in pts:
			draw_circle(p, maxf(1.0, l.width * scale_x * 0.5), COL_LANE)
	# Rocks that block walking (map/terrain.gd).
	for o in Game.obstacles:
		draw_circle(to_map(Vector3(o.x, 0, o.y)), maxf(1.5, o.z * scale_x), Color("2E2C40"))
	# Lane walls (map/lane_walls.gd); the gaps between them are the jungle entries.
	if Game.walls != null:
		var ww := maxf(1.5, Game.walls.half * 2.0 * scale_x)
		for w in Game.walls.segments:
			draw_line(to_map(Vector3(w.x, 0, w.y)), to_map(Vector3(w.z, 0, w.w)), Color("5A6488"), ww)


## Everything over the ground: pits, camps, fog, units, pings, the camera box.
func _draw_marks(scale_x: float, pits: Dictionary) -> void:
	# Objective pits.
	var markers := pit_markers(pits)
	for spot in markers:
		draw_arc(to_map(spot), markers[spot] * scale_x, 0.0, TAU, 7, Color(ThreeLaneMap.PIT_GLOW, 0.9), 1.5)
	# Relay cells on the ground (offline TeamSystems' cells; online the
	# client's copies, which only hold ground cells our team can see), and
	# online, a carrier we can't see where the server says it is.
	# Jungle camps: a mark per camp kind (ui/camp_icons.gd), filled while up.
	for camp in Game.map_info.get("camps", []):
		if not is_instance_valid(camp):
			continue
		CampIcons.draw(self, to_map(camp.global_position), camp)
	# Fog of war: unseen ground is shaded, under every mark.
	if _fog_on and _fog.texture != null:
		# A lighter shade over the painted art, so unseen ground still shows it.
		draw_texture_rect(_fog.texture, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, ART_FOG if _art != null else 1.0))
	for jammer in Game.jammers:
		if Game.match_time < Jammer.RULES.active_at - Jammer.RULES.warning_seconds:
			continue
		if not jammer.active and not jammer.enemy_unlocked and not jammer.captured and Game.viewer_team() not in [-1, jammer.team]:
			continue
		JammerModel.draw_minimap(self, to_map(jammer.position), Game.team_color(jammer.team),
			jammer.progress, Game.team_color(1 - jammer.team), jammer.captured)
	for cell in get_tree().get_nodes_in_group("relay_cells"):
		if not is_instance_valid(cell):
			continue
		if cell.hidden_carrier_team >= 0:
			var cp := to_map(cell.global_position)
			draw_arc(cp, 8.5, 0.0, TAU, 16, cell.color(), 2.0)
			draw_circle(cp, 5.0, _team_color(cell.hidden_carrier_team) if Game.is_team(cell.hidden_carrier_team) else Color(0.6, 0.6, 0.6))
		elif cell.carrier == null and Game.viewer_sees_landing(-1, cell.global_position):
			_diamond(to_map(cell.global_position), 4.0, cell.color())
	for ruin in get_tree().get_nodes_in_group("tower_ruins"):
		if ruin.visible and not ruin.remote_standing and not ruin.has_tower():
			draw_arc(to_map(ruin.global_position), 4.0, 0, TAU, 12, Color.LIGHT_GRAY, 1.5)
	# Fountains.
	for t in Game.teams():
		var info: Dictionary = Game.map_info.get(t, {})
		if info.has("fountain"):
			draw_circle(to_map(info["fountain"]), Champion.FOUNTAIN_RADIUS * scale_x, Color(_team_color(t), 0.25))

	var champs := []
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive:
			continue
		if u.is_champion or u is Decoy:
			champs.append(u)
			continue
		if u is SupplyPod or (u is SiegeWalker and champ is NetChampion):
			continue
		if not _visible(u) or u.is_monster:
			continue
		var p := to_map(u.global_position)
		var col := _team_color(u.team)
		if u is CoreStructure:
			_diamond(p, 8.0, col)
		elif u.is_structure:
			var r := Rect2(p - Vector2(5, 5), Vector2(10, 10))
			draw_rect(r, col.darkened(0.2))
			draw_rect(r, Color(0, 0, 0), false, 1.0)
			# Health shown as a thin bar under the tower.
			var f: float = clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0)
			draw_rect(Rect2(p + Vector2(-6, 7), Vector2(12 * f, 2)), DarkRelay.SIGNAL)
		elif u is SiegeWalker or u.has_meta("siege_walker"):
			MinimapIcons.walker(self, p, col)
		elif u is AlliedHauler:
			MinimapIcons.hauler(self, p, col)
		elif u is SignalBeacon:
			_diamond(p, 5.0, col)
		elif "is_ward" in u and u.is_ward:
			_diamond(p, 4.0, TeamColors.own_ward() if u.team == champ_team() else col)
		else:
			draw_circle(p, 2.2, col.lightened(0.15))

	if champ is NetChampion:
		for walker in champ.walker_markers:
			MinimapIcons.walker(self, to_map(walker.pos), _team_color(walker.team))

	# Enemies who just left sight: fading hollow marks (visuals/last_seen.gd).
	for g in LastSeen.ghosts:
		var f: float = clampf(g.left / LastSeen.FADE, 0.0, 1.0)
		var gp := to_map(g.pos)
		draw_arc(gp, 5.0, 0.0, TAU, 16, Color(g.color, 0.8 * f), 1.5)
		draw_string(get_theme_default_font(), gp + Vector2(-6, 4), g.initial, HORIZONTAL_ALIGNMENT_CENTER, 12, 9, Color(1, 1, 1, 0.7 * f))

	# Champions on top, the player last with a white ring.
	for c in champs:
		if c == champ or not _visible(c):
			if c != champ and _reactor_revealed(c):
				_champ_mark(c, false)
			continue
		_champ_mark(c, false)
	# Online: Loud Engine marks the server sent (positions only).
	if champ is NetChampion or Game.spectating:
		for m in Game.reactor_minimap_marks:
			if m is Array and m.size() >= 3 and _show_reactor_mark(int(m[2])):
				var mp := to_map(Vector3(float(m[0]), 0.0, float(m[1])))
				draw_circle(mp, 5.0, Color(0, 0, 0, 0.8))
				draw_circle(mp, 4.0, _team_color(int(m[2])))
	if champ != null and is_instance_valid(champ) and champ.alive:
		_champ_mark(champ, true)

	if show_teleports and champ != null and is_instance_valid(champ):
		# Online the server sends the destinations (NetChampion.teleport_dests).
		var dests: Array = Game.team_systems.teleport_destinations(champ.team) if Game.team_systems != null \
			else champ.get("teleport_dests") if champ.get("teleport_dests") != null else []
		for d in dests:
			draw_arc(to_map(d["pos"]), 6.0, 0.0, TAU, 16, Color(1, 1, 1, 0.9), 2.0)
	_draw_pings()
	_draw_strokes()
	_draw_camera_box()
	if _move_mark_left > 0.0:
		var f := _move_mark_left / MOVE_MARK_SECONDS
		draw_arc(_move_mark, 3.0 + 5.0 * f, 0.0, TAU, 16, Color(0.5, 1.0, 0.5, f), 1.5)
	_draw_sweep()
	draw_rect(Rect2(Vector2.ZERO, size), Color(DarkRelay.UI_LINE, 0.7), false, 2.0)


func champ_team() -> int:
	var team := Game.viewer_team()
	return team if team >= 0 else Game.TEAM_BLUE


func _champ_mark(c, is_me: bool) -> void:
	var p := to_map(c.global_position)
	var tex: Texture2D = _portrait_of(c) if Display.minimap_portraits else null
	# A carried Relay Cell: a ring in its color just outside the mark.
	if c is Champion and is_instance_valid(c.carried_cell):
		draw_arc(p, PORTRAIT_RADIUS + 4.5 if tex != null else 8.5, 0.0, TAU, 16, c.carried_cell.color(), 2.0)
	if tex != null:
		# Settings > Gameplay > Minimap Portraits: the Voyager's face in a
		# team-colored ring (white ring for you).
		draw_circle(p, PORTRAIT_RADIUS + 2.5, Color(1, 1, 1) if is_me else Color(0, 0, 0))
		if is_me and TeamColors.is_pale(_team_color(c.team)):
			draw_arc(p, PORTRAIT_RADIUS + 1.75, 0.0, TAU, 24, Color(0, 0, 0), 1.0)
		draw_circle(p, PORTRAIT_RADIUS + 1.5, _team_color(c.team))
		draw_colored_polygon(_circle_points(p, PORTRAIT_RADIUS), Color(1, 1, 1), _circle_uvs(), tex)
		return
	draw_circle(p, 6.5, Color(1, 1, 1) if is_me else Color(0, 0, 0))
	var col := _team_color(c.team)
	var pale := TeamColors.is_pale(col)
	if is_me and pale:
		draw_circle(p, 5.8, Color(0, 0, 0))
	draw_circle(p, 5.0, col)
	var font := get_theme_default_font()
	draw_string(font, p + Vector2(-6, 4), c.unit_name.substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, 12, 10, Color(0, 0, 0) if pale else Color(1, 1, 1))


## Radius (px) of a Voyager portrait on the minimap.
const PORTRAIT_RADIUS := 8.0
const _CIRCLE_SIDES := 18
static var _uvs := PackedVector2Array()


## Voyager `c`'s small portrait (AbilityIcons.portrait), or null. Decoys show
## the face of the Voyager they copy.
func _portrait_of(c) -> Texture2D:
	var d = c.get("data")
	if d == null and c.get("source") != null and is_instance_valid(c.source):
		d = c.source.get("data")
	return AbilityIcons.portrait(d) if d is ChampionData else null


func _circle_points(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in _CIRCLE_SIDES:
		var a := TAU * i / _CIRCLE_SIDES
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


static func _circle_uvs() -> PackedVector2Array:
	if _uvs.is_empty():
		for i in _CIRCLE_SIDES:
			var a := TAU * i / _CIRCLE_SIDES
			# A little zoomed in, so the face fills the circle.
			_uvs.append(Vector2(0.5, 0.45) + Vector2(cos(a), sin(a)) * 0.42)
	return _uvs


func _diamond(p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(0, 0, 0), 1.0)


## Your team's pings (core/pings.gd): a ring pulsing out from the spot and
## a dot in the ping's color with its first letter.
func _draw_pings() -> void:
	var pings = Game.pings
	if pings == null or not is_instance_valid(pings):
		return
	var font := get_theme_default_font()
	for ping in pings.for_team(champ_team()):
		var p := to_map(ping.pos)
		var col: Color = Pings.type_info(ping.type).color
		var fade := clampf(ping.left / 0.5, 0.0, 1.0)
		var wave := fmod(ping.left, 0.8) / 0.8
		draw_arc(p, 5.0 + 9.0 * (1.0 - wave), 0.0, TAU, 20, Color(col, wave * fade), 2.0)
		draw_circle(p, 5.0, Color(0, 0, 0, 0.8 * fade))
		draw_circle(p, 4.0, Color(col, fade))
		var letter: String = "!" if ping.type == Pings.DANGER else "?" if ping.type == Pings.MISSING \
			else Pings.type_info(ping.type).text.substr(0, 1)
		draw_string(font, p + Vector2(-5, 4), letter, HORIZONTAL_ALIGNMENT_CENTER, 10, 9, Color(0, 0, 0, fade))


## Your team's minimap strokes (Pings.strokes), each in its drawer's color
## over a dark edge, fading out over their last second, and the one being
## drawn.
func _draw_strokes() -> void:
	var pings = Game.pings
	if pings != null and is_instance_valid(pings):
		for st in pings.strokes:
			_stroke_line(st.points, st.color, clampf(st.left, 0.0, 1.0))
	if _drawing and _stroke.size() >= 2:
		_stroke_line(_stroke, Pings.stroke_color(champ.unit_name if champ != null and is_instance_valid(champ) else ""), 1.0)


func _stroke_line(points: PackedVector2Array, col: Color, alpha: float) -> void:
	var pts := PackedVector2Array()
	for q in points:
		pts.append(to_map(Vector3(q.x, 0.0, q.y)))
	draw_polyline(pts, Color(0, 0, 0, 0.75 * alpha), 4.5, true)
	draw_polyline(pts, Color(col, alpha), 2.5, true)


## Outline of the ground the camera can see.
func _draw_camera_box() -> void:
	var cam := Game.camera
	if cam == null or not is_instance_valid(cam):
		return
	var vsize := get_viewport().get_visible_rect().size
	var pts := PackedVector2Array()
	for s in [Vector2.ZERO, Vector2(vsize.x, 0), vsize, Vector2(0, vsize.y)]:
		var origin := cam.project_ray_origin(s)
		var dir := cam.project_ray_normal(s)
		if dir.y > -0.0001:
			return
		var g := origin + dir * (-origin.y / dir.y)
		pts.append(to_map(g))
	pts.append(pts[0])
	draw_polyline(pts, Color(1, 1, 1, 0.8), 1.0)


## Sensor-screen sweep: a faint line that crosses the map every few seconds.
func _draw_sweep() -> void:
	var x := fmod(Time.get_ticks_msec() / 1000.0, SWEEP_SECONDS) / SWEEP_SECONDS * size.x
	for i in 6:
		var a := 0.22 * (1.0 - i / 6.0)
		draw_line(Vector2(x - i * 3.0, 0), Vector2(x - i * 3.0, size.y), Color(DarkRelay.UI_LINE, a), 2.0)
