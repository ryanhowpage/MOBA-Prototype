extends Node
## Headless test for the Relay Prime camp sounds and effects (Overclock
## Sentinel, Raider pack, Scrap scouts). Run from the project folder:
##   godot --headless --path . res://tests/camp_fx_smoke.tscn
## Checks every monster sound file loads, then starts a match and, for each
## model id, checks its attack, hit, aggro, death and spawn play its own
## sound and draw an effect, that the Sentinel's pulse, the Overclock buff
## and a scout's scatter make theirs, that an old camp keeps the generic
## sounds, that online monster puppets show hits from their health, and that
## the Overclock aura has its status bit. Prints PASS/FAIL lines; exits 1 on
## any failure.

const IDS := ["sentinel", "raider", "scrap_scout"]
const EVENTS := ["attack", "hit", "aggro", "death", "spawn"]
const EXTRA := ["sentinel_pulse", "raider_frenzy", "scrap_scout_scatter", "overclock_granted"]

var _failures := 0
var _heard: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	AbilityFx.force = true
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _on_played(sound: String) -> void:
	_heard.append(sound)


func _run() -> void:
	print("== Files")
	var missing := []
	for id in IDS:
		for ev in EVENTS:
			if not _loads("%s_%s" % [id, ev]):
				missing.append("%s_%s" % [id, ev])
	for name in EXTRA:
		if not _loads(name):
			missing.append(name)
	_check(missing.is_empty(), "all %d monster sounds load %s" % [IDS.size() * EVENTS.size() + EXTRA.size(), missing])
	_check(StatusFx.FLAGS2.has("overclocked") and "overclocked" in StatusFx.IDS and StatusFx.COLORS.has("overclocked"),
		"the Overclock aura is a synced status (FLAGS2 bit %s)" % [StatusFx.FLAGS2.get("overclocked", ["?"])[0]])

	print("\n== Match")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(8)
	var me = Game.player
	_check(me != null, "match started")
	if me == null:
		return
	Audio.enabled = true
	Audio.cull_distance = INF
	Audio.played.connect(_on_played)
	var world: Node = me.get_parent()
	var spot: Vector3 = me.global_position + Vector3(3, 0, 0)

	for id in IDS:
		# Let the last monster's sounds finish (each event has a polyphony cap).
		await get_tree().create_timer(2.0).timeout
		var m := _monster(world, id, spot)
		await _frames(2)
		_check(NpcFx.model_of(m) == id, "%s: the monster knows its model id" % id)
		var n0 := world.get_child_count()
		_heard.clear()
		Game.emit_fx("monster_spawn", m, m.global_position, {"model": id, "lead": true, "radius": m.radius})
		Game.emit_fx("monster_aggro", m, m.global_position, {"target": me})
		Game.emit_fx("attack", m, null, {"target": me, "ranged": false, "empowered": false, "crit": false})
		Game.emit_fx("hit", m, null, {"source": me, "amount": 10.0, "damage_type": 0, "shield_broke": false, "crit": 0})
		await _frames(2)
		var drew := world.get_child_count() - n0
		for ev in ["spawn", "aggro", "attack", "hit"]:
			var want := "monsters/%s_%s" % [id, ev]
			_check(want in _heard, "%s: %s plays its own sound" % [id, ev])
		_check(drew >= 4, "%s: spawn, aggro, attack and hit draw effects (%d nodes)" % [id, drew])
		_heard.clear()
		m.take_damage(1.0e6, me, Unit.DMG_TRUE)
		await _frames(2)
		_check("monsters/%s_death" % id in _heard, "%s: death plays its own sound" % id)

	await get_tree().create_timer(2.0).timeout
	print("\n== Specials")
	var s := _monster(world, "sentinel", spot)
	await _frames(2)
	_heard.clear()
	var n1 := world.get_child_count()
	Game.emit_fx("sentinel_pulse", s, s.global_position, {"r": 3.0, "delay": 0.35})
	await _frames(2)
	_check("monsters/sentinel_pulse" in _heard and world.get_child_count() > n1, "the Sentinel's Overclock pulse rings out and sounds")
	_heard.clear()
	Game.emit_fx("overclock_granted", me, me.global_position, {"duration": 90.0})
	await _frames(2)
	_check("monsters/overclock_granted" in _heard, "the Overclock buff landing sounds")
	var sc := _monster(world, "scrap_scout", spot)
	await _frames(2)
	_heard.clear()
	Game.emit_fx("scout_scatter", sc, sc.global_position, {})
	await _frames(2)
	_check("monsters/scrap_scout_scatter" in _heard, "a Scrap scout's scatter sounds")

	print("\n== Old camps")
	var old := _monster(world, "minor_a", spot)
	await _frames(2)
	_heard.clear()
	Game.emit_fx("attack", old, null, {"target": me, "ranged": false, "empowered": false, "crit": false})
	Game.emit_fx("monster_aggro", old, old.global_position, {})
	await _frames(2)
	_check("attack_melee" in _heard and not _heard.any(func(x): return String(x).begins_with("monsters/")),
		"an old camp keeps the generic attack sound and no new ones (%s)" % [_heard])

	print("\n== Online hits")
	var watcher := CampFx.new()
	world.add_child(watcher)
	var p := _monster(world, "raider", spot)
	p.puppet = true
	await _frames(2)
	_heard.clear()
	var n2 := world.get_child_count()
	p.hp -= 50.0
	await _frames(2)
	_check("monsters/raider_hit" in _heard and world.get_child_count() > n2, "a monster puppet losing health shows and sounds a hit")
	watcher.queue_free()


func _loads(name: String) -> bool:
	var path := Audio.SFX_DIR + "monsters/" + name + ".wav"
	return ResourceLoader.exists(path) and load(path) is AudioStream


## A camp-less monster of model `id` at `pos`.
func _monster(world: Node, id: String, pos: Vector3) -> Monster:
	var d := CampData.new()
	d.display_name = id
	d.model_id = id
	var m := Monster.new()
	m.configure(d, true)
	m.home = pos
	world.add_child(m)
	m.global_position = pos
	return m
