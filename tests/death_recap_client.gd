extends "res://tests/shop_dead_client.gd"
## Online test for the Death Recap. Start tests/death_recap_server.tscn first
## (with --quick-draft), then this scene with the same --port. An enemy kills
## our Voyager on the server; the recap must reach our death screen.


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(1.0)
	var me: NetChampion = world.player
	_check(me != null, "our Voyager is on screen")
	if me == null:
		_finish()
		return
	_check(me.last_recap.is_empty(), "no recap while alive")
	t = 0.0
	while (me.alive or me.last_recap.is_empty()) and t < 30.0:
		await _wait(0.1)
		t += 0.1
	var r: Dictionary = me.last_recap
	_check(not me.alive and not r.is_empty(), "the server's recap arrives")
	if not r.is_empty():
		var top: Dictionary = r.rows[0]
		_check(r.by == [top.name, top.team, top.voyager] and top.voyager != "" and top.team != me.team, "it names the enemy Voyager who got the kill")
		_check(r.total == 150 and top.sources.size() == 2 and top.sources[0][2] == "Q" and top.sources[0][3] >= 100, "with their Q and its damage (%s)" % [top.sources])
		_check(top.sources[1].slice(0, 2) == [DeathRecap.ATTACK, "Basic Attacks"], "and their basic attack")
		_check(DeathRecapPanel.source_icon(top.sources[0][0]) != null, "the client finds the ability's icon")
	await _wait(0.3)
	# The strip needs room over the ability bar; the full recap always shows.
	print("screen ", world.get_viewport().get_visible_rect().size, " strip ", world._hud._death_recap.visible)
	world._hud.toggle_death_recap()
	await _wait(0.3)
	_check(world._hud._death_recap.visible and world._hud._death_recap.open, "the death screen shows it")
	_finish()
