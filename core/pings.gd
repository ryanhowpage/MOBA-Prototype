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

## A ping was placed for some team (bots and the server listen).
signal pinged(ping: Dictionary)
## A ping is being shown to this player (the HUD listens).
signal shown(ping: Dictionary)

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

## Live pings: {serial, type, team, pos, sender, from_bot, label, left}.
var active: Array = []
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
		active[i].left -= delta
		if active[i].left <= 0.0:
			active.remove_at(i)


## A player asks to ping. Returns "" when it was placed, else why not.
## Online, `champ` is the NetChampion: the ping is drawn here at once and
## sent to the server, which tells the rest of the team.
func request(champ, type: int, pos: Vector3, sender := "") -> String:
	if champ == null or not is_instance_valid(champ) or not valid_type(type) or not pos.is_finite():
		return "Can't ping there"
	if Game.game_over:
		return "The match is over"
	if not take_token(champ, 0):
		return "Too many pings: wait a moment"
	pos = Game.clamp_to_map(Vector3(pos.x, 0.0, pos.z))
	var net = champ.get("net")
	if net != null and is_instance_valid(net) and net.has_method("send_ping"):
		net.send_ping(type, pos)
	place(champ.team, type, pos, sender if sender != "" else champ.unit_name, false, champ)
	return ""


## Spam limit: takes one ping from `champ`'s bucket. `slack` extra pings
## of room (the server allows a little more than the client).
func take_token(champ, slack: int) -> bool:
	var key: int = champ.get_instance_id()
	var now := Time.get_ticks_msec() / 1000.0
	var cap := float(rules.burst + slack)
	var b: Array = _buckets.get(key, [cap, now])
	b[0] = minf(cap, b[0] + (now - b[1]) / maxf(rules.refill_seconds, 0.01))
	b[1] = now
	var ok: bool = b[0] >= 1.0
	if ok:
		b[0] -= 1.0
	_buckets[key] = b
	return ok


## Places a ping for `team` (no spam check: request() and the server do
## that). Shows it if this game's player is on that team. Returns it.
## `peer`: online, the player who sent it (the server doesn't echo it back).
func place(team: int, type: int, pos: Vector3, sender: String, from_bot := false, by = null, peer := 0) -> Dictionary:
	_serial += 1
	var ping := {
		"serial": _serial, "type": type, "team": team, "pos": pos, "sender": sender,
		"from_bot": from_bot, "label": label_near(team, pos, by), "left": rules.lifetime, "peer": peer,
	}
	active.append(ping)
	pinged.emit(ping)
	_show(ping)
	return ping


## Online client: a teammate's ping the server passed on. Drawn only.
func show_remote(type: int, pos: Vector3, sender: String, label: String) -> void:
	if not valid_type(type) or not pos.is_finite():
		return
	var team: int = Game.player.team if Game.player != null and is_instance_valid(Game.player) else 0
	_serial += 1
	var ping := {"serial": _serial, "type": type, "team": team, "pos": pos, "sender": sender,
		"from_bot": false, "label": label, "left": rules.lifetime}
	active.append(ping)
	_show(ping)


## Live pings `team` can see.
func for_team(team: int) -> Array:
	return active.filter(func(p): return p.team == team)


## Pings for `team` placed after serial `since`, oldest first (bots read
## these each think).
func since(serial: int, team: int) -> Array:
	return active.filter(func(p): return p.serial > serial and p.team == team)


## Name of the unit `team` can see nearest `pos` (within name_radius), for
## "Danger: Beepis". Empty when there is none. `by` (the pinger) is skipped.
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
		return ""
	if best.is_champion and best.team == team and best != by:
		return best.unit_name + " (ally)"
	return best.unit_name


static func feed_text(ping: Dictionary) -> String:
	var t: String = type_info(ping.type).text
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
	Audio.play_ui("ping_" + type_info(ping.type).id)
	shown.emit(ping)
