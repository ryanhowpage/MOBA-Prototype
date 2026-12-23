class_name Pings
extends Node
## Team pings: quick map markers teammates use to talk without typing.
##
## A ping has a type (Look here, Danger, On my way, Enemy missing, Need help,
## Objective), a spot on the ground and the team that sees it. Players place
## them with the ping wheel (hold V, or Alt + left-click and drag, see
## core/player_controller.gd), on the ground or on the minimap; bots place
## "On my way" when they answer a call (core/bot_ai.gd).
##
## One node per match, made on first use by Pings.ensure() under Game.world
## (Game.pings). It keeps the live pings, which bots and the minimap read,
## enforces the spam limit (data/ping_rules.tres) and shows pings for your
## team: a marker on the ground (visuals/ping_marker.gd), a mark on the
## minimap, a line in the feed and a sound. Pings never change game state.
##
## Online, the client checks the spam limit itself (so a refused ping is
## refused at once) and sends the ping to the server, which checks it again
## and sends it to that team's other players only (DedicatedServer.rpc_ping /
## _ping). The enemy team never receives your pings.
##
## A ping placed with the cursor on a visible enemy (ground pings only) is
## tied to that unit: its marker and minimap dot follow the unit while your
## team can see it, the feed names it with its health ("Danger: Beepis
## (45%)"), and a plain tap on an enemy reads "Focus: Beepis".
##
## Smart pings (core/smart_pings.gd): Alt + left-click on a HUD ability,
## spell, item or objective timer announces it to your team in the feed
## ("Jump Drive ready in 40s"); announce() places one, `announced` shows it.
##
## Minimap drawing: Ctrl + left-drag on the minimap (ui/minimap.gd) draws a
## stroke your team sees for a few seconds (draw_stroke(), `strokes`).
## Strokes have their own spam bucket; online they go through the server
## like pings (DedicatedServer.rpc_draw_stroke / _stroke).

## A ping was placed for some team (bots and the server listen).
signal pinged(ping: Dictionary)
## A ping is being shown to this player (the HUD listens).
signal shown(ping: Dictionary)
## A smart ping announcement for this player's team (the HUD's feed listens).
signal announced(sender: String, text: String)
## A minimap stroke was drawn for some team (the server listens to pass it on).
signal stroked(stroke: Dictionary)

enum {ALERT, DANGER, ON_MY_WAY, MISSING, ASSIST, OBJECTIVE}

## Per type: id (sound "ping_<id>"), feed text, short marker text, color.
## Colors stay at least 30 degrees of hue away from the team colors (blue
## 219, red 3, green 125), like ability effects, so a ping never reads as a
## team marker; the marker's badge shape tells them apart too
## (visuals/ping_marker.gd).
const TYPES := [
	{"id": "alert", "text": "Look here", "short": "LOOK", "color": Color("4AE0F7")},
	{"id": "danger", "text": "Danger", "short": "DANGER", "color": Color("FFA024")},
	{"id": "on_my_way", "text": "On my way", "short": "ON MY WAY", "color": Color("4BFABA")},
	{"id": "missing", "text": "Enemy missing", "short": "MISSING", "color": Color("FFEE80")},
	{"id": "assist", "text": "Need help", "short": "HELP", "color": Color("FF73D5")},
	{"id": "objective", "text": "Objective", "short": "OBJECTIVE", "color": Color("B68CFF")},
]
## The wheel around the cursor, clockwise from the top. The middle is ALERT.
const WHEEL := [ASSIST, ON_MY_WAY, OBJECTIVE, DANGER, MISSING]

## Live pings: {serial, type, team, pos, sender, from_bot, label, left,
## target (the enemy unit it follows, or null), on_enemy}.
var active: Array = []
## Live minimap strokes this player's team drew: {points (PackedVector2Array,
## world x/z), team, sender, color, left}.
var strokes: Array = []
## Stroke colors, one per drawer (by name), kept off the team hues like the
## ping colors.
const STROKE_COLORS := [Color("FFEE80"), Color("4BFABA"), Color("FF73D5"), Color("B68CFF"), Color("FFA024"), Color("4AE0F7")]
var rules: PingRules = PingRules.get_rules()
var _serial := 0
## unit instance id -> [tokens, last refill time (seconds)]
var _buckets := {}


## This match's ping node, made under Game.world on first use.
static func ensure() -> Pings:
	if Game.pings != null and is_instance_valid(Game.pings) and Game.pings.is_inside_tree():
		return Game.pings
	var p := Pings.new()
	p.name = "Pings"
	var parent = Game.world if Game.world != null and is_instance_valid(Game.world) else null
	if parent == null:
		var tree := Engine.get_main_loop() as SceneTree
		parent = tree.current_scene if tree.current_scene != null else tree.root
	parent.add_child(p)
	Game.pings = p
	return p


static func type_info(type: int) -> Dictionary:
	return TYPES[clampi(type, 0, TYPES.size() - 1)]


static func valid_type(type: int) -> bool:
	return type >= 0 and type < TYPES.size()


func _process(delta: float) -> void:
	for i in range(active.size() - 1, -1, -1):
		var p: Dictionary = active[i]
		p.left -= delta
		if p.left <= 0.0:
			active.remove_at(i)
			continue
		_follow(p)
	for i in range(strokes.size() - 1, -1, -1):
		strokes[i].left -= delta
		if strokes[i].left <= 0.0:
			strokes.remove_at(i)


## A ping tied to an enemy follows it while the ping's team can see it; once
## it dies or goes into the fog the ping stays where it was last seen.
func _follow(p: Dictionary) -> void:
	var t = p.get("target")
	if t == null:
		return
	if not is_instance_valid(t) or not t.alive or not Game.can_see(p.team, t):
		p.target = null
		return
	p.pos = Vector3(t.global_position.x, 0.0, t.global_position.z)
	var m = p.get("marker")
	if m != null and is_instance_valid(m):
		m.global_position = p.pos


## A player asks to ping. Returns "" when it was placed, else why not.
## Online, `champ` is the NetChampion: the ping is drawn here at once and
## sent to the server, which tells the rest of the team.
## `target`: the enemy unit under the cursor, which the ping then follows
## (ignored unless it is a living enemy `champ`'s team can see).
func request(champ, type: int, pos: Vector3, sender := "", target = null) -> String:
	if champ == null or not is_instance_valid(champ) or not valid_type(type) or not pos.is_finite():
		return "Can't ping there"
	if Game.game_over:
		return "The match is over"
	if not take_token(champ, 0):
		return "Too many pings: wait a moment"
	if not can_target(champ.team, target):
		target = null
	if target != null:
		pos = target.global_position
	pos = Game.clamp_to_map(Vector3(pos.x, 0.0, pos.z))
	var net = champ.get("net")
	if net != null and is_instance_valid(net) and net.has_method("send_ping"):
		var target_id: int = target.get_meta("net_id", 0) if target != null else 0
		net.send_ping(type, pos, target_id)
	place(champ.team, type, pos, sender if sender != "" else champ.unit_name, false, champ, 0, target)
	return ""


## True when a ping from `team` may be tied to unit `u`: a living,
## targetable enemy that team can see.
static func can_target(team: int, u) -> bool:
	return u != null and is_instance_valid(u) and u is Unit and u.alive and u.team != team \
		and u.targetable and Game.can_see(team, u)


## Spam limit: takes one ping from `champ`'s bucket. `slack` extra pings
## of room (the server allows a little more than the client). `stroke`
## uses the minimap drawing bucket instead.
func take_token(champ, slack: int, stroke := false) -> bool:
	var key = "%ds" % champ.get_instance_id() if stroke else champ.get_instance_id()
	var now := Time.get_ticks_msec() / 1000.0
	var cap := float((rules.stroke_burst if stroke else rules.burst) + slack)
	var refill: float = rules.stroke_refill_seconds if stroke else rules.refill_seconds
	var b: Array = _buckets.get(key, [cap, now])
	b[0] = minf(cap, b[0] + (now - b[1]) / maxf(refill, 0.01))
	b[1] = now
	var ok: bool = b[0] >= 1.0
	if ok:
		b[0] -= 1.0
	_buckets[key] = b
	return ok


## Places a ping for `team` (no spam check: request() and the server do
## that). Shows it if this game's player is on that team. Returns it.
## `peer`: online, the player who sent it (the server doesn't echo it back).
## `target`: an enemy unit the ping follows (see can_target).
func place(team: int, type: int, pos: Vector3, sender: String, from_bot := false, by = null, peer := 0, target = null) -> Dictionary:
	_serial += 1
	if not can_target(team, target):
		target = null
	if target != null:
		pos = Game.clamp_to_map(Vector3(target.global_position.x, 0.0, target.global_position.z))
	var ping := {
		"serial": _serial, "type": type, "team": team, "pos": pos, "sender": sender,
		"from_bot": from_bot, "label": target_label(target) if target != null else label_near(team, pos, by),
		"left": rules.lifetime, "peer": peer, "target": target, "on_enemy": target != null,
	}
	active.append(ping)
	pinged.emit(ping)
	_show(ping)
	return ping


## Online client: a teammate's ping the server passed on. Drawn only.
## `target_id`: the net id of the enemy it follows (0 for none).
func show_remote(type: int, pos: Vector3, sender: String, label: String, target_id := 0) -> void:
	if not valid_type(type) or not pos.is_finite():
		return
	var team: int = Game.player.team if Game.player != null and is_instance_valid(Game.player) else 0
	var target = unit_by_net_id(target_id) if target_id > 0 else null
	_serial += 1
	var ping := {"serial": _serial, "type": type, "team": team, "pos": pos, "sender": sender,
		"from_bot": false, "label": label, "left": rules.lifetime, "target": target,
		"on_enemy": target_id > 0}
	active.append(ping)
	_show(ping)


## The unit with network id `id` among Game.units (online puppets carry it
## as "net_id" meta), or null.
static func unit_by_net_id(id: int):
	for u in Game.units:
		if is_instance_valid(u) and int(u.get_meta("net_id", 0)) == id:
			return u
	return null


## "Beepis (45%)" for a Voyager (its health share), else the unit's name.
static func target_label(u) -> String:
	if u == null or not is_instance_valid(u):
		return ""
	if u.is_champion and u.max_hp > 0.0:
		return "%s (%d%%)" % [u.unit_name, roundi(100.0 * u.hp / u.max_hp)]
	return u.unit_name


# ---------------------------------------------------------------- smart pings

## Alt + left-click on HUD box `kind`/`index` (SmartPings): tells `champ`'s
## team about it. Returns "" when sent, else why not. Online the server
## makes the text and sends it back with the rest of the team's copy.
func announce(champ, kind: int, index: int, label := "") -> String:
	if champ == null or not is_instance_valid(champ) or not SmartPings.valid_kind(kind):
		return "Nothing to announce"
	if Game.game_over:
		return "The match is over"
	var text := SmartPings.describe(champ, kind, index, label)
	if text == "":
		return "Nothing to announce"
	if not take_token(champ, 0):
		return "Too many pings: wait a moment"
	var net = champ.get("net")
	if net != null and is_instance_valid(net) and net.has_method("send_announce"):
		net.send_announce(kind, index, label)
		return ""
	show_announce(champ.team, champ.unit_name, text)
	return ""


## Shows an announcement if this game's player is on `team`.
func show_announce(team: int, sender: String, text: String) -> void:
	var me = Game.player
	if me == null or not is_instance_valid(me) or me.team != team or text == "":
		return
	Audio.play_ui("ping_alert")
	announced.emit(sender, text)


# ---------------------------------------------------------------- minimap drawing

## Ctrl + left-drag on the minimap: `points` (world x/z, in drawing order) for
## `champ`'s team. Returns "" when drawn, else why not.
func draw_stroke(champ, points: PackedVector2Array) -> String:
	if champ == null or not is_instance_valid(champ) or Game.game_over:
		return "Can't draw now"
	points = clean_stroke(points, rules.stroke_max_points)
	if points.size() < 2:
		return "Can't draw now"
	if not take_token(champ, 0, true):
		return "Too many drawings: wait a moment"
	var net = champ.get("net")
	if net != null and is_instance_valid(net) and net.has_method("send_stroke"):
		net.send_stroke(points)
	place_stroke(champ.team, points, champ.unit_name)
	return ""


## `points` clamped to the map, cut to `max_points`, non-finite ones dropped.
static func clean_stroke(points: PackedVector2Array, max_points: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		if out.size() >= max_points:
			break
		if not p.is_finite():
			continue
		var c := Game.clamp_to_map(Vector3(p.x, 0.0, p.y))
		out.append(Vector2(c.x, c.z))
	return out


## Keeps a stroke for `team` (no spam check: draw_stroke() and the server do
## that). Only kept here if this game's player is on that team (the server,
## which has no player, still emits `stroked` for passing it on).
func place_stroke(team: int, points: PackedVector2Array, sender: String, peer := 0) -> Dictionary:
	var stroke := {"points": points, "team": team, "sender": sender, "peer": peer,
		"color": stroke_color(sender), "left": rules.stroke_lifetime}
	stroked.emit(stroke)
	var me = Game.player
	if me != null and is_instance_valid(me) and me.team == team:
		strokes.append(stroke)
	return stroke


## Online client: a teammate's stroke the server passed on.
func show_remote_stroke(points: PackedVector2Array, sender: String) -> void:
	var me = Game.player
	if me == null or not is_instance_valid(me):
		return
	points = clean_stroke(points, rules.stroke_max_points)
	if points.size() < 2:
		return
	strokes.append({"points": points, "team": me.team, "sender": sender, "peer": 0,
		"color": stroke_color(sender), "left": rules.stroke_lifetime})


## A drawer's stroke color: the same for every stroke of one player.
static func stroke_color(sender: String) -> Color:
	return STROKE_COLORS[absi(hash(sender)) % STROKE_COLORS.size()]


## Live pings `team` can see.
func for_team(team: int) -> Array:
	return active.filter(func(p): return p.team == team)


## Pings for `team` placed after serial `since`, oldest first (bots read
## these each think).
func since(serial: int, team: int) -> Array:
	return active.filter(func(p): return p.serial > serial and p.team == team)


## Name of the unit `team` can see nearest `pos` (within name_radius), for
## "Danger: Beepis", else of the jungle quarter `pos` is in ("Danger: Drill
## Yard"). Empty when there is neither. `by` (the pinger) is skipped.
func label_near(team: int, pos: Vector3, by = null) -> String:
	var best = null
	var best_d: float = rules.name_radius
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or u == by or u.is_ward:
			continue
		if not (u.is_champion or u.is_structure or u.is_monster):
			continue
		if u.team != team and not Game.can_see(team, u):
			continue
		var d: float = Game.flat_dist(pos, u.global_position) - u.radius
		if d < best_d:
			best_d = d
			best = u
	if best == null:
		return place_name(pos)
	if best.is_champion and best.team == team and best != by:
		return best.unit_name + " (ally)"
	return best.unit_name


## The jungle quarter `pos` is in, on a map that names them (Relay Prime,
## MapLayout.quarter_names); "" on a lane, in the river, in a base or on
## other maps.
static func place_name(pos: Vector3) -> String:
	var layout := Game.map_info.get("layout") as MapLayout
	if layout == null or layout.quarter_names.size() < 4 or layout is TriangleLayout:
		return ""
	var p := Vector2(pos.x, pos.z)
	if absf(p.x - p.y) * 0.70710678 < layout.river_width * 0.5:
		return ""
	for l in Game.lanes:
		if l.distance_to(pos) < l.width * 0.5:
			return ""
	for t in Game.teams():
		if Game.flat_dist(pos, layout.world(layout.base_center(), t)) < layout.base_wall_radius:
			return ""
	# Between the rim and a side lane is no one's jungle.
	if Game.lanes.size() == 3 and not Geometry2D.is_point_in_polygon(p, _side_lane_loop()):
		return ""
	# The order Terrain._quadrants copies blue's west quarter in.
	var blue := p.x < p.y
	if p.x + p.y < 0.0:
		return layout.quarter_names[0 if blue else 3]
	return layout.quarter_names[1 if blue else 2]


## The ground the top and bottom lanes go round, as one polygon.
static func _side_lane_loop() -> PackedVector2Array:
	var loop := PackedVector2Array()
	for q in Game.lanes[0].points:
		loop.append(Vector2(q.x, q.z))
	var back: PackedVector3Array = Game.lanes[2].points
	for i in range(back.size() - 1, -1, -1):
		loop.append(Vector2(back[i].x, back[i].z))
	return loop


static func feed_text(ping: Dictionary) -> String:
	var t: String = type_info(ping.type).text
	# A tap on an enemy: "Focus: Beepis (45%)".
	if ping.type == ALERT and ping.get("on_enemy", false):
		t = "Focus"
	if ping.label != "":
		t += ": " + ping.label
	return "%s  %s" % [ping.sender, t]


## Draws and plays `ping` if this game's player is on its team.
func _show(ping: Dictionary) -> void:
	var me = Game.player
	if me == null or not is_instance_valid(me) or me.team != ping.team:
		return
	if Game.world != null and is_instance_valid(Game.world):
		var marker := PingMarker.new()
		marker.setup(ping.type, rules.lifetime)
		Game.world.add_child(marker)
		marker.global_position = ping.pos
		ping["marker"] = marker
	Audio.play_ui("ping_" + type_info(ping.type).id)
	shown.emit(ping)
