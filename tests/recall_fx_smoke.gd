extends Node
## Headless test for the recall animation (visuals/recall_fx.gd). Run from
## the project folder:
##   godot --headless --path . res://tests/recall_fx_smoke.tscn
## 1. Every champion recalls in its own style: its passive recipe exists, and
##    no two champions share one.
## 2. Every champion in a match gets a RecallFx.
## 3. Recalling (B) shows the relay pad, the progress ring and the beam; the
##    ring fills as the recall charges, and plays recall_start.
## 4. Taking damage cancels it: the channel fizzles out and hides.
## 5. A finished recall makes a departure flash where the champion stood and
##    an arrival flash at the fountain, with recall_depart and recall_done.
## 6. An enemy recalling in the fog of war shows nothing to the player.
## 7. A bot low on health recalls, with the animation.
## 8. Online: the departure and arrival events survive encode() / decode(),
##    a champion that comes into sight mid-recall carries its recall time in
##    the spawn message, and a client counts a puppet's recall down.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0
var _events: Array = []
var _heard: Array = []
## Effect roots made, in order (read their names with _names()).
var _made: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Waits until `c`'s recall is over (2 s at most), then a few frames for its
## effects. A fixed number of frames can pass before a 0.05 s recall ends.
func _recall_over(c: Champion) -> void:
	for i in 400:
		if c.recall_left < 0.0:
			break
		await _wait(0.005)
	await _frames(5)


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind in FxDirector.KINDS:
		_events.append(FxDirector.describe(kind, unit, pos, info))


func _on_node_added(n: Node) -> void:
	if n.is_in_group("ability_fx"):
		_made.append(n)


## Names of the effect roots made since index `from` that still exist.
func _names(from: int) -> Array:
	var out := []
	for n in _made.slice(from):
		if is_instance_valid(n):
			# Strip the number Godot adds to a repeated sibling name.
			out.append(String(n.name).rstrip("0123456789"))
	return out


func _event(kind: String, unit) -> Dictionary:
	for ev in _events:
		if ev.e == kind and ev.unit == unit:
			return ev
	return {}


func _place(u, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	u._last_pos = u.global_position
	u.stop()


func _run() -> void:
	AbilityFx.force = true
	Game.fx.connect(_on_fx)
	Audio.enabled = true
	Audio.played.connect(func(s): _heard.append(s))
	Audio.cull_distance = INF
	get_tree().node_added.connect(_on_node_added)
	_test_recipes()
	var main := await _start_match()
	await _test_channel(main)
	await _test_finish()
	await _test_fog()
	await _test_bot(main)
	_test_online()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _test_recipes() -> void:
	print("\n== Per-champion style")
	var seen := {}
	var missing := []
	for d in ChampionSelect.find_champions():
		var id: String = d.resource_path.get_file().get_basename()
		if not FxCatalog.RECIPES.has("passive:" + id):
			missing.append(id)
		var r: Array = FxCatalog.RECIPES.get("passive:" + id, [])
		seen[str(r)] = true
	var n: int = ChampionSelect.find_champions().size()
	_check(missing.is_empty(), "every Voyager has a recall style from its passive recipe (missing %s)" % [missing])
	_check(seen.size() == n, "no two Voyagers recall alike (%d styles, %d Voyagers)" % [seen.size(), n])


func _start_match() -> Node:
	Game.picked_champion = load("res://data/flashpoint.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	OpenDeck.clear()
	var main := get_tree().current_scene
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.4)
	return main


func _test_channel(_main: Node) -> void:
	print("\n== Channel")
	var champs := Game.units.filter(func(u): return u.is_champion)
	var dressed := champs.filter(func(u): return u.get_node_or_null("RecallFx") is RecallFx)
	_check(champs.size() >= 4 and dressed.size() == champs.size(), "every Voyager has a RecallFx (%d of %d)" % [dressed.size(), champs.size()])
	var p: Champion = Game.player
	var r: RecallFx = p.get_node("RecallFx")
	_place(p, Vector3(-6, 0, 0))
	await _frames(2)
	_heard.clear()
	p.start_recall()
	await _frames(3)
	_check(p.is_recalling() and r.showing(), "recalling shows the animation")
	_check(_heard.has("recall_start"), "recalling plays recall_start")
	var rec := FxCatalog.recipe("passive:flashpoint")
	_check(r.rec.color == rec.color and r.rec.motif == rec.motif, "Flashpoint recalls in its own colors and %s" % rec.motif)
	_check(r._pad.get_shader_parameter("edge_color") == Game.team_color(p.team), "the relay pad is rimmed in the team color")
	_check(r._motes.emitting, "the Voyager's particles rise")
	_check(r._rite.visible and r.get_node("ProgressRing").visible, "its own channel (%s) and the progress ring show" % r.style.chan)
	var p0: float = r._ring.get_shader_parameter("progress")
	var b0: float = r._rite.level
	await _wait(2.0)
	var p1: float = r._ring.get_shader_parameter("progress")
	var b1: float = r._rite.level
	_check(p1 > p0 + 0.15 and absf(p1 - r.progress()) < 0.05, "the progress ring fills as the recall charges (%.2f -> %.2f)" % [p0, p1])
	_check(b1 > b0, "its channel builds up as it charges (%.2f -> %.2f)" % [b0, b1])
	# Damage cancels the recall; the channel fizzles out.
	var before := _made.size()
	var enemy = champs.filter(func(u): return u.team != p.team)[0]
	p.take_damage(10.0, enemy)
	await _wait(0.6)
	_check(not p.is_recalling(), "taking damage cancels the recall")
	_check(not r.showing() and not r._rite.visible and not r._motes.emitting, "the animation hides after a cancel")
	_check(_made.size() > before, "a canceled recall fizzles out")
	_check(not _names(before).has("RecallDepart"), "a canceled recall makes no departure flash")
	# A teleport that starts over a running channel and is canceled at once.
	p.start_recall()
	await _frames(3)
	_check(r._rite.get_child_count() > 0, "a new recall raises its channel")
	p.cancel_recall()
	r.begin_teleport("base", 4.0)
	r.cancel_teleport()
	await _wait(0.8)
	_check(not r._motes.emitting and r._rite.get_child_count() == 0, "a teleport canceled as it starts leaves nothing of the channel behind")


func _test_finish() -> void:
	print("\n== Teleport")
	var p: Champion = Game.player
	var r: RecallFx = p.get_node("RecallFx")
	var from := Vector3(-5, 0, 3)
	_place(p, from)
	await _frames(2)
	p.start_recall()
	await _wait(0.3)
	_events.clear()
	_heard.clear()
	var before := _made.size()
	p.recall_left = 0.05
	await _recall_over(p)
	var dep := _event("recall_depart", p)
	var arr := _event("recall_done", p)
	_check(Game.flat_dist(p.global_position, p.spawn_point) < 0.5, "the recall takes the Voyager to its fountain")
	_check(not dep.is_empty() and Game.flat_dist(Vector3(dep.x, 0, dep.z), from) < 0.5, "it leaves from where it stood")
	_check(not arr.is_empty() and Game.flat_dist(Vector3(arr.x, 0, arr.z), p.spawn_point) < 0.5, "it arrives at the fountain")
	_check(dep.get("st") == "passive:flashpoint" and arr.get("st") == "passive:flashpoint", "both events carry the Voyager's style (%s)" % dep.get("st"))
	var made := _names(before)
	_check(made.has("RecallDepart") and made.has("RecallArrive"), "departure and arrival flashes play (%s)" % [made])
	_check(_heard.has("recall_depart") and _heard.has("recall_done"), "they sound recall_depart and recall_done (%s)" % [_heard])
	await _frames(2)
	_check(not r.showing(), "the channel is gone once the Voyager leaves")


func _test_fog() -> void:
	print("\n== Fog of war")
	var p: Champion = Game.player
	var enemy: Champion = null
	for u in Game.units:
		if u.is_champion and u.team != p.team:
			enemy = u
			break
	_place(enemy, enemy.spawn_point + Vector3(0, 0, 4))
	await _wait(0.5)
	_check(not Game.can_see(p.team, enemy), "the enemy is in the fog")
	enemy.start_recall()
	await _frames(5)
	var r: RecallFx = enemy.get_node("RecallFx")
	_check(r.showing() and not r.is_visible_in_tree(), "its recall is hidden from the player")
	var before := _made.size()
	enemy.recall_left = 0.05
	await _recall_over(enemy)
	var made := _names(before)
	_check(not made.has("RecallDepart") and not made.has("RecallArrive"), "its departure and arrival don't show (%s)" % [made])
	# A visible enemy recalling is seen.
	_place(p, Vector3(-6, 0, 0))
	_place(enemy, Vector3(-3, 0, 0))
	await _wait(0.5)
	enemy.start_recall()
	await _frames(5)
	_check(Game.can_see(p.team, enemy) and r.showing() and r.is_visible_in_tree(), "an enemy recalling in sight shows it")
	before = _made.size()
	enemy.recall_left = 0.05
	await _recall_over(enemy)
	_check(_names(before).has("RecallDepart"), "and its departure flash shows")


func _test_bot(main: Node) -> void:
	print("\n== Bots")
	var bot: BotAI = null
	for n in main.get_children():
		if n is BotAI and n.champ.team == Game.player.team:
			bot = n
			break
	if bot == null:
		_check(false, "found an allied bot")
		return
	var c: Champion = bot.champ
	_place(c, Vector3(-12, 0, 0))
	for u in Game.units:
		if u.is_champion and u.team != c.team:
			_place(u, u.spawn_point)
	c.hp = c.max_hp * 0.15
	bot.process_mode = Node.PROCESS_MODE_INHERIT
	var recalled := false
	for i in 40:
		await _wait(0.1)
		if c.is_recalling():
			recalled = true
			break
	await _frames(3)
	_check(recalled, "a bot low on health recalls")
	_check(recalled and c.get_node("RecallFx").showing(), "with the recall animation")
	bot.process_mode = Node.PROCESS_MODE_DISABLED


func _test_online() -> void:
	print("\n== Online")
	var p: Champion = Game.player
	var ids := {p: 7}
	var ev := FxDirector.describe("recall_depart", p, Vector3(1, 0, 2), {})
	var msg := FxDirector.encode(ev, func(x): return ids.get(x, 0))
	var back := FxDirector.decode(msg, func(i: int): return p if i == 7 else null)
	_check(msg.get("u") == 7 and back == ev, "the departure event reaches clients intact")
	var ev2 := FxDirector.describe("recall_done", p, p.spawn_point, {})
	var back2 := FxDirector.decode(FxDirector.encode(ev2, func(x): return ids.get(x, 0)), func(i: int): return p if i == 7 else null)
	_check(back2 == ev2 and back2.st == "passive:flashpoint", "so does the arrival event")
	var enemy: Champion = null
	for u in Game.units:
		if u.is_champion and u.team != p.team and u.alive:
			enemy = u
			break
	var server := DedicatedServer.new()
	enemy.set_meta("net_id", 42)
	enemy.recall_left = 3.5
	var d: Dictionary = server._describe(enemy)
	_check(is_equal_approx(d.get("rl", -9.0), 3.5), "a Voyager's spawn message carries its recall time (%s)" % d.get("rl"))
	enemy.recall_left = -1.0
	server.free()
	var cw: ClientWorld = ClientWorld.new()
	var puppet = enemy
	puppet.set_process(false)
	cw._apply_recall(puppet, {"rl": 2.5})
	_check(is_equal_approx(puppet.recall_left, 2.5), "a client picks the recall time up from the spawn message")
	cw._units = {42: puppet}
	cw._targets = {42: puppet.global_position}
	cw._process(1.0)
	_check(is_equal_approx(puppet.recall_left, 1.5), "and counts it down (%.2f)" % puppet.recall_left)
	cw._process(5.0)
	_check(puppet.recall_left == 0.0 and puppet.is_recalling(), "holding until the server says it ended")
	puppet.recall_left = -1.0
	cw.free()
