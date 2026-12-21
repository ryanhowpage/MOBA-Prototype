extends Node
## Reactor page art and Module cues (art/reactor/, visuals/reactor_fx.gd,
## audio/sfx/reactor/): every option has an icon, every Module has a sting,
## a "reactor" Game.fx event survives the online encode/decode, and every
## Module's cue plays in a live match, pops its icon and frees itself.

var failed := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1


func _run() -> void:
	var rules := ReactorPage.rules()
	var modules := []
	for o in rules.options:
		_check(ResourceLoader.exists("res://art/reactor/%s.png" % o.id), "icon art/reactor/%s.png exists" % o.id)
		if o.is_module():
			modules.append(o.id)
			_check(ResourceLoader.exists("res://audio/sfx/reactor/%s.wav" % o.id), "sting audio/sfx/reactor/%s.wav exists" % o.id)
			_check(ReactorFx.GROUP_COLOR.has(o.group), "%s's group %s has a cue color" % [o.id, o.group])
	_check(modules.size() == 24, "24 Modules (%d)" % modules.size())

	AbilityFx.force = true
	get_tree().current_scene = null
	reparent(get_tree().root)
	Game.picked_champion = load("res://data/beepis.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 6:
		await get_tree().process_frame
	var me = Game.player
	var foe = null
	for u in Game.units:
		if is_instance_valid(u) and u.get("is_champion") == true and u.team != me.team:
			foe = u
			break
	# Online round trip keeps the Module id, the other unit and the numbers.
	var ids := {me: 1, foe: 2}
	var units := {1: me, 2: foe}
	var ev := FxDirector.describe("reactor", me, me.global_position, {"id": "go_signal", "target": foe, "r": 8.0, "d": 3.0})
	var back := FxDirector.decode(FxDirector.encode(ev, func(u): return ids.get(u, -1)), func(i): return units.get(i))
	_check(back.get("mid") == "go_signal" and back.get("tgt") == foe and is_equal_approx(float(back.get("r", 0)), 8.0) and is_equal_approx(float(back.get("d", 0)), 3.0),
		"a reactor event keeps id, target, radius and duration online (%s)" % str(back))
	# Every Module's cue, offline through Game.fx like the Module code sends it.
	var before := get_tree().get_nodes_in_group("ability_fx").size()
	for id in modules:
		foe.global_position = me.global_position + Vector3(3, 0, 0)
		Game.fx.emit("reactor", me, me.global_position, {"id": id, "target": foe})
		await get_tree().process_frame
		_check(me.get_node_or_null("ReactorIcon") != null, "%s pops its icon over the Voyager" % id)
		await get_tree().create_timer(0.05).timeout
	_check(get_tree().get_nodes_in_group("ability_fx").size() > before, "the cues spawned effects")
	# Frequent Modules hold to one cue per gap.
	ReactorFx._last.clear()
	Audio._reactor_last.clear()
	for i in 256:
		Audio._reactor_last[str(i)] = -100.0
	Audio.play_reactor("belt_feed", me, me.global_position)
	_check(Audio._reactor_last.has("%d:belt_feed" % me.get_instance_id()), "audio throttle retains the newest cue at capacity")
	Audio._reactor_last.clear()
	var first := ReactorFx._throttled(me, "belt_feed")
	var second := ReactorFx._throttled(me, "belt_feed")
	_check(not first and second, "a frequent Module's repeat inside the gap is skipped")
	_check(not ReactorFx._throttled(me, "go_signal") and not ReactorFx._throttled(me, "go_signal"), "a big Module is never skipped")
	await get_tree().create_timer(5.0).timeout
	_check(get_tree().get_nodes_in_group("ability_fx").size() <= before, "every cue freed itself (%d left, %d before)" % [get_tree().get_nodes_in_group("ability_fx").size(), before])
	_check(me.get_node_or_null("ReactorIcon") == null, "the floating icon freed itself")
	AbilityFx.force = false
	print("Reactor fx: %d failure(s)" % failed)
	get_tree().quit(1 if failed else 0)
