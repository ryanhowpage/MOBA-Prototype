extends "res://tests/charge_online_client.gd"
## A real client changes brood, places two different spawns, and observes
## the server's ownership metadata and independent spawn (R) cooldowns.

func _ready() -> void:
	_voyager = "drone_druid"
	super._ready()

func _run() -> void:
	while _net.my_champ_id == 0:
		await _wait(0.1)
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	while world.player == null:
		await _wait(0.1)
	var c: NetChampion = world.player
	_check(FxCatalog.champion_id(c) == _voyager, "draft gives us The Drone Druid")
	if FxCatalog.champion_id(c) != _voyager:
		_finish()
		return
	while not c.can_cast("R"):
		await _wait(0.1)
	for brood in 2:
		var point := c.global_position + Vector3.RIGHT * 3.0
		_check(c.druid_brood == brood and c.cast("R", point), "spawn available in brood %d" % brood)
		await _wait(0.8)
		var found := false
		for m in world._units.values():
			if m is Minion and m.kind == DroneDruidKit.KINDS[brood] and m.get_meta("druid_owner_id", 0) == _net.my_champ_id:
				found = true
		_check(found and c.cooldowns.R > 0.0, "server replicated spawn, owner and cooldown")
		_check(c.cast("Q", point), "request brood shift")
		world._apply_broods({_net.my_champ_id: [brood]})
		_check(c.druid_brood == brood + 1, "a delayed public snapshot preserves the predicted shift")
		c.druid_q_cooldowns[brood] = 0.0
		await _wait(0.8)
		_check(c.pending_brood_shift == 0 and c.druid_q_cooldowns[brood] > 0.0, "private acknowledgement restores the previous brood's spawn cooldown")
		_check(c.druid_brood == brood + 1 and c.abilities.W.brood_slot == brood + 2, "confirmed brood and spell set")
	_finish()
