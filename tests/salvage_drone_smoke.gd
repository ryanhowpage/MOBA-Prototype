extends Node3D
## Salvage drones move and die in view: the model has its animator, a shot
## makes it strike, and a dead drone's model falls where it hung, offline and
## from the server's "monster_died" event.
##   godot --headless --path . res://tests/salvage_drone_smoke.tscn

const RULES: TeamRules = preload("res://data/team_rules.tres")

var _fails := 0
var _events := []


func _ready() -> void:
	Game.presentation = true
	Game.world = self
	Game.fx.connect(func(kind, _u, _p, info): _events.append([kind, info]))
	for last in [false, true]:
		var called := "gold drone" if last else "drone"
		var d := _drone(last)
		var a := MonsterAnim.of(d)
		_check(a is SalvageDroneAnim, "%s: the model has its animator" % called)
		for key in ["body", "arm0", "fore3", "hood", "cargo"]:
			_check(a._parts.get(key) is Node3D, "%s: %s can be posed" % [called, key])
		d.play_strike()
		_check(a._strike == 1.0, "%s: a shot makes it strike" % called)
		a._process(0.05)
		_events.clear()
		var model: Node3D = d._model
		d._on_death(null)
		_check(model.get_parent() == self and a._dying >= 0.0, "%s: the model falls after the drone is gone" % called)
		var sent: Array = _events.filter(func(e): return e[0] == "monster_died")
		_check(sent.size() == 1 and sent[0][1].model == ("salvage_last" if last else "salvage"), "%s: online clients hear which drone died" % called)
		for i in 30:
			a._process(0.05)
		_check(model.is_queued_for_deletion(), "%s: the wreck clears away" % called)
		await get_tree().process_frame
		# Online: the puppet falls, or a fresh model does if it already left.
		var p := _drone(last)
		p.puppet = true
		var pm: Node3D = p._model
		FxDirector.play({"e": "monster_died", "unit": p, "mid": p.model_id()})
		_check(pm.get_parent() == self, "%s: the server's event drops the puppet's model" % called)
		p.free()
		# The death event can beat the snapshot that turns a puppet gold.
		var plain := _drone(false)
		plain.puppet = true
		FxDirector.play({"e": "monster_died", "unit": plain, "mid": "salvage_last" if last else "salvage"})
		_check(plain.model_id() == ("salvage_last" if last else "salvage"), "%s: a puppet falls as the drone the server names" % called)
		plain.free()
		var before := _wrecks()
		FxDirector.play({"e": "monster_died", "unit": null, "mid": "salvage_last" if last else "salvage", "x": 1.0, "z": 2.0, "r": 1.0})
		_check(_wrecks() == before + 1, "%s: a late event still shows the fall" % called)
	var turned := _drone(false)
	var first := MonsterAnim.of(turned)
	_check(first._enter >= 0.0 and first.model_id in MonsterAnim.FLIER_IDS, "a drone flies in from above")
	turned.is_last = true
	_check(MonsterAnim.of(turned) != first and MonsterAnim.of(turned)._enter < 0.0, "the last drone turns gold where it hangs")
	turned.free()
	_test_online_gold()
	print("RESULT: ", "PASS" if _fails == 0 else "FAIL")
	get_tree().quit(1 if _fails > 0 else 0)


func _test_online_gold() -> void:
	var server := DedicatedServer.new()
	var source := _drone(false)
	source.set_meta("net_id", 7)
	var client := preload("res://tests/client_world_fixture.gd").new()
	client.net = server
	add_child(client)
	var plain := server._describe(source)
	client._on_spawned([plain])
	var puppet: SalvageDrone = client._units[7]
	var before := DedicatedServer._quantize_row(7, source)
	client._on_snapshot(0, [before], {})
	_check(not plain.has("last") and not puppet.is_last, "a regular drone needs no extra spawn field")
	source.is_last = true
	var gold := DedicatedServer._quantize_row(7, source)
	client._on_snapshot(0, [gold], {})
	_check(puppet.is_last and MonsterAnim.of(puppet)._enter < 0.0, "the last drone turns gold in flight on a snapshot")
	var model := puppet._model
	client._on_snapshot(0, [gold], {})
	_check(puppet.is_last and puppet._model == model, "repeated snapshots keep the gold model")
	client._on_gone(PackedInt32Array([7]))
	client._on_spawned([server._describe(source)])
	var late: SalvageDrone = client._units[7]
	_check(late != puppet and late.is_last and late._model.has_node("Body/Core"), "a new viewer sees gold before the first snapshot")
	client.free()
	source.free()
	server.free()


func _wrecks() -> int:
	return get_children().filter(func(n): return n.get_node_or_null("MonsterAnim") is SalvageDroneAnim).size()


func _drone(last: bool) -> SalvageDrone:
	var d := SalvageDrone.new()
	d.is_last = last
	d.configure_drone(RULES)
	add_child(d)
	d.set_process(false)
	return d


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1
