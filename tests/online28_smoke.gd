extends Node

class Sight extends RefCounted:
	func point_seen(_team, _p):
		return true
	func is_visible_to(_team, _u):
		return false

class Link extends DedicatedServer:
	var server := Champion.new()
	var orders := []
	func send_cast(key: String, p: Vector3, _shift_request := 0, _charge_request := 0) -> void:
		orders.append("press")
		server.begin_charge(key, p)
	func send_release_charge(_key: String, _p: Vector3) -> void:
		orders.append("release")

class ReportStub extends GameAccountService:
	var status := 422
	var calls := 0
	func fetch(_path: String, _body := "") -> Dictionary:
		calls += 1
		return {"code": status}

var failures := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	for size in [0, -1, "1", RefereeTimeline.MAX_RAW + 1]:
		check(not ReplayRecorder.valid_chunk({"size": size, "data": PackedByteArray()}), "invalid chunk length %s" % size)
	var comp := Competition.new()
	check(not comp.set_rules({"series": [], "pauses": "false"}), "ignore invalid lobby rule types")
	comp.set_rules({"draft": Competition.FORMAT_TOURNAMENT, "series": 3, "official": false, "fearless": false})
	comp.reset_overrides()
	check(comp.official and comp.fearless, "lobby overrides expire")
	comp.read_arg("no-official", "")
	comp.set_rules({"official": true})
	comp.reset_overrides()
	check(not comp.official, "launch overrides survive")
	var beam := {"sent": {7: 0}, "hidden_beam_peers": {7: true}}
	check(not DedicatedServer._sent_to_all(beam, [7]), "beam can still reveal its source")
	beam.hidden_beam_peers.clear()
	check(DedicatedServer._sent_to_all(beam, [7]), "completed beam can be skipped")
	var reports := ReportStub.new()
	reports.mode = "required"
	reports.pending_dir = "user://online28/%d" % OS.get_process_id()
	add_child(reports)
	reports.submit({"match_id": "test"})
	var file := reports.pending_dir.path_join("test.json")
	check(FileAccess.file_exists(file), "rejected report retained")
	reports._retry_pending()
	check(not reports.is_sending() and reports.calls == 1, "invalid payload does not keep the server busy")
	reports.free()
	var retry := ReportStub.new()
	add_child(retry)
	retry.pending_dir = file.get_base_dir()
	retry.status = 201
	retry._retry_pending()
	check(retry.calls == 1 and not FileAccess.file_exists(file), "restart recovers pending result")
	retry.free()
	var replay := InstantReplay.new()
	replay._draw_art()
	replay._draw_band()
	add_child(replay)
	replay.free()
	var net := Link.new()
	var enemy := net.server
	enemy.team = 1
	enemy.data = ChampionData.new()
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.stealthed = true
	enemy.set_meta("net_id", 17)
	Game.vision = Sight.new()
	if enemy not in Game.voyagers:
		Game.voyagers.append(enemy)
	enemy.breach_surge_ends = PackedFloat64Array([123.0])
	for kind in ["ability_hit", "spell_hit", "band_hit", "healed", "stunned"]:
		net._new_fx_events.append({"e": kind, "x": 7.0, "z": 8.0, "unit": enemy, "tgt": enemy})
	net._units_by_id[17] = enemy
	var fx := net._collect_effects()
	check(net._effects_for(4, 0, fx).is_empty(), "unseen Voyager on visible ground")
	check(net._effects_for(5, 1, fx).size() == 5 and net._effects_for(6, -1, fx).size() == 5, "allies and observers keep effects")
	var impact := {"t": 17, "dst": 17}
	var filtered := net._visible_sources(impact, 0)
	check(filtered.t == 0 and filtered.dst == 0 and impact.t == 17, "hidden target ids stay private")
	Game.eliminated.append(0)
	var me := Champion.new()
	me.team = 0
	me.data = ChampionData.new()
	add_child(me)
	me.set_physics_process(false)
	check(net._private_state(me).breach_surges.has(17), "eliminated viewer sees enemy buffs")
	Game.eliminated.erase(0)
	check(not net._private_state(me).breach_surges.has(17), "active team still has fog")
	var world := ClientWorld.new()
	world._units[17] = enemy
	enemy.orbit_windup = 1.25
	var visible := net._orbit_windups(-1)
	check(visible.has(17) and not net._orbit_windups(0).has(17), "wind-up respects sight")
	enemy.orbit_windup = 0.0
	world._apply_orbit_windups(visible)
	check(enemy.orbit_windup == 1.25, "remote wind-up reaches a visible puppet")
	world._apply_orbit_windups({})
	check(enemy.orbit_windup == 0.0, "cancelling clears the remote wind-up")
	enemy.max_hp = 777.0
	enemy.hp = 321.0
	world._apply_breach_surges({})
	check(enemy.max_hp == 777.0 and enemy.hp == 321.0, "remote health survives surge expiry")
	world.free()
	Game.voyagers.erase(enemy)
	Game.vision = null
	me.free()

	net.spectator_delay = 180.0
	net._spectators[9] = {}
	var rec := ReplayRecorder.new()
	check(rec.open("user://online28", {"team_count": 2}), "open test recording")
	net._rec = rec
	net._send(net.RECORDER_ID, &"_match_over", [1, [], 5.0, 47.0])
	rec.flush()
	net.phase = net.PHASE_RESULTS
	for i in int(net._results_wait(30.0) / ReplayRecorder.CHUNK_SECONDS):
		rec._t0 -= 5001
		net._send(net.RECORDER_ID, &"_watch", [{}])
	rec.close()
	net._rec = null
	check(ReplaySummary.read(rec.path).get("winner") == 1, "delayed spectators preserve winner")
	var file_end := FileAccess.open(rec.path, FileAccess.READ_WRITE)
	file_end.seek_end()
	file_end.store_var({"size": RefereeTimeline.MAX_RAW + 1, "data": PackedByteArray()})
	file_end.close()
	check(ReplaySummary.read(rec.path).winner == 1 and ReplayRecorder.load_file(rec.path).messages.size() == rec.count,
		"both readers stop before an oversized trailing chunk")
	DirAccess.remove_absolute(rec.path)

	var client := NetChampion.new()
	client.net = net
	client.data = ChampionData.new()
	client.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(client)
	var ability := AbilityData.new()
	ability.charge_time = 1.0
	for c in [client, enemy]:
		c.abilities.Q = ability
		c.ranks.Q = 1
		c.cooldowns.Q = 0.0
		c.mana = 500.0
	enemy._windup_left = 0.1
	client._hold_until_usec = Time.get_ticks_usec() + 200000
	check(client.begin_charge("Q", Vector3.ZERO), "charge accepted locally")
	client.release_charge()
	check(enemy.is_winding_up() and net.orders.is_empty(), "charge waits for server swing")
	enemy._windup_left = -1.0
	await get_tree().create_timer(0.35).timeout
	check(net.orders == ["press", "release"], "quick release follows delayed press")
	client.free()
	enemy.free()
	net.free()
	print("Online failures ", failures)
	get_tree().quit(int(failures > 0))
