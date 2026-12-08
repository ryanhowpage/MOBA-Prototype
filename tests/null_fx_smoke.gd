extends Node
## Null's Event Void look and sound (visuals/null_fx.gd, core/audio.gd
## _play_null_r): every R cast's fx event says which charge it spent (bn),
## how many the burst holds (bt, Event Horizon included) and whether it was
## a free Quick Collapse recast (qc); those keys survive the trip to an
## online client; the charge shards orbit with the charges left; and the
## recast, Quick Collapse and last-charge sounds exist.

var failed := 0
var caster: Champion
var casts: Array = []
var origin := Vector3(0, 0, 9)


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1


func _run() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	Game.picked_champion = load("res://data/null.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 6:
		await get_tree().process_frame
	caster = Game.player
	for unit in Game.units:
		if unit != caster:
			unit.global_position = Vector3(35, 0, 35)
	caster.ability_haste = 0
	Game.fx.connect(_record)
	_burst("rank 1", 1, {}, [[1, 1, false]])
	_burst("rank 3", 3, {}, [[1, 3, false], [2, 3, false], [3, 3, false]])
	_burst("Event Horizon", 3, {"charges": 1}, [[1, 4, false], [2, 4, false], [3, 4, false], [4, 4, false]])
	_burst("Quick Collapse", 2, {"burst_free_recasts": true, "burst_recast_damage_mult": 0.2}, [[1, 2, false], [2, 2, true]])
	await _shards()
	for s in ["r", "r_recast", "r_quick", "r_final"]:
		_check(ResourceLoader.exists("res://audio/sfx/champions/null_%s.wav" % s), "sound null_%s exists" % s)
	_check(ResourceLoader.exists("res://art/abilities/null_r.png"), "Event Void icon exists")
	print("Null fx: %d failure(s)" % failed)
	get_tree().quit(1 if failed else 0)


func _record(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind == "cast" and unit == caster and info.get("key", "") == "R":
		casts.append(FxDirector.describe(kind, unit, pos, info))


func _reset(rank: int, mods: Dictionary) -> void:
	caster._burst_until.clear()
	caster._burst_gap_until.clear()
	caster.cooldowns.R = 0.0
	caster.charges.erase("R")
	caster.ranks.R = rank
	caster._refresh_ability("R")
	var ability: AbilityData = caster.base_abilities.R.at_rank(rank, mods)
	caster.abilities.R = ability
	if ability.charges > 1:
		caster.charges.R = ability.charges
	caster.mana = 1000.0


func _burst(label: String, rank: int, mods: Dictionary, want: Array) -> void:
	_reset(rank, mods)
	casts.clear()
	for i in want.size():
		caster.global_position = origin
		caster.dashing = false
		var ok := caster.cast("R", origin + Vector3.FORWARD)
		_check(ok, "%s: cast %d goes off" % [label, i + 1])
		Game.match_time += 1.1  # past the 1 s gap, inside the 5 s window
		caster._tick_charges()
	_check(casts.size() == want.size(), "%s: %d cast events" % [label, want.size()])
	for i in mini(casts.size(), want.size()):
		var ev: Dictionary = casts[i]
		var w: Array = want[i]
		_check(int(ev.get("bn", -1)) == w[0] and int(ev.get("bt", -1)) == w[1] and bool(ev.get("qc", false)) == w[2],
			"%s: cast %d says charge %d of %d%s (got bn=%s bt=%s qc=%s)" % [label, i + 1, w[0], w[1], ", Quick Collapse" if w[2] else "", ev.get("bn"), ev.get("bt"), ev.get("qc", false)])
		# Online: the keys ride the event unchanged (encode/decode).
		var back := FxDirector.decode(FxDirector.encode(ev, func(_u): return 1), func(_id): return caster)
		_check(back.get("bn") == ev.get("bn") and back.get("bt") == ev.get("bt") and back.get("qc", false) == ev.get("qc", false), "%s: cast %d keys survive the network" % [label, i + 1])


func _shards():
	NullFx.charges(caster, 3, 5.0)
	var s = caster.get_node_or_null("NullCharges")
	_check(s != null and s.count == 3, "three charge shards orbit Null")
	NullFx.charges(caster, 1, 5.0)
	_check(s != null and s.count == 1, "one shard left after two recasts")
	NullFx.charges(caster, 0, 5.0)
	_check(s != null and s.count == 0, "last charge clears the shards")
	_check(caster.get_node_or_null("NullCharges") == null, "fading shards give up their name at once")
	NullFx.charges(caster, 2, 5.0)
	var fresh = caster.get_node_or_null("NullCharges")
	_check(fresh != null and fresh != s and fresh.count == 2, "a new burst right after builds fresh shards")
	await get_tree().create_timer(0.3).timeout
	_check(is_instance_valid(fresh) and fresh.count == 2, "the old fade doesn't free the new shards")
	caster.alive = false
	caster.respawn_left = 99.0
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not is_instance_valid(fresh) or fresh.count == 0, "shards fall in when Null dies mid-burst")
	NullFx.charges(caster, 2, 5.0)
	_check(caster.get_node_or_null("NullCharges") == null, "no shards on a dead Null")
	caster.alive = true
