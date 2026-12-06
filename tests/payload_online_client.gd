extends "res://tests/charge_online_client.gd"
## Online Payload: Paint's recasts work on the client (spots 2 and 3 aren't
## blocked by the cooldown) and Overwatch's attack speed reaches the client.
## Run charge_online_server.tscn with -- --quick-draft --map=prime --port=P, then this
## with -- --port=P.


func _ready() -> void:
	_voyager = "payload"
	super._ready()


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	_check(_net.my_champ_id != 0, "the server gave us a Voyager after the draft")
	if _net.my_champ_id == 0:
		_finish()
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(1.0)
	var me: NetChampion = world.player
	_check(me != null and FxCatalog.champion_id(me) == "payload", "we play Payload (%s)" % (FxCatalog.champion_id(me) if me != null else "none"))
	if me == null or FxCatalog.champion_id(me) != "payload":
		# A draft bot can ban or take Payload first: run it again.
		_finish()
		return
	t = 0.0
	while (me.ranks.get("Q", 0) <= 0 or me.ranks.get("W", 0) <= 0 or not me.can_cast("Q")) and t < 30.0:
		await _wait(0.1)
		t += 0.1
	var aim: Vector3 = me.global_position + Vector3(6, 0, 0)
	_check(me.cast("Q", aim), "Paint casts")
	await _wait(0.6)
	_check(me.cooldowns.get("Q", 0.0) > 0.0 and me._recast_until.get("Q", 0.0) > Game.match_time, "the server keeps Paint's recast window open on our screen")
	_check(me.can_cast("Q") and me.cast("Q", aim + Vector3(0, 0, 2)), "spot 2 recasts online")
	await _wait(0.6)
	_check(me.cast("Q", aim + Vector3(0, 0, -2)), "spot 3 recasts online")
	await _wait(0.6)
	_check(me.payload_paint_left == 0 and not me.can_cast("Q"), "after spot 3 Paint is on cooldown")
	var as0: float = me.current_attack_speed()
	t = 0.0
	while not me.can_cast("W") and t < 5.0:
		await _wait(0.1)
		t += 0.1
	_check(me.cast("W", me.global_position), "Overwatch casts")
	await _wait(0.8)
	_check(me.timed_stats.has("overwatch") and me.current_attack_speed() > as0 * 1.2, "Overwatch's attack speed shows on our copy (%.2f -> %.2f)" % [as0, me.current_attack_speed()])
	_finish()
