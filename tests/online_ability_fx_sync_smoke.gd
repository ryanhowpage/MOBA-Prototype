extends Node3D
## Online ability FX sync (N41, N43, N45): silence and slow zones keep their
## rims on clients, and cast events carry talent-grown reach and width so
## remote puppets draw Wide Nozzle and Witching Hour at their real size.

class FxClient extends ClientWorld:
	func _ready() -> void:
		pass


var failures := 0


func check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1


func ability(path: String, key: String) -> AbilityData:
	for a in load(path).abilities:
		if a.key == key:
			return a
	return null


func spawn(path: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load(path), team)
	add_child(c)
	c.position = at
	return c


## The rim a client draws for message `fx`, rebuilt the way ClientWorld does.
func client_rim(fx: Dictionary) -> int:
	var a := AbilityData.new()
	if fx.k == "area":
		AbilityFx.apply_rim(a, int(fx.get("rim", 1 if fx.stun else 0)))
	else:
		AbilityFx.apply_rim(a, int(fx.get("rim", 0)))
	return AbilityFx.rim_for(a)[1]


func _test_early_ends() -> void:
	var server := DedicatedServer.new()
	var world := FxClient.new()
	add_child(world)
	var state := ReplayState.new()
	var kit := HawserKit.new()
	kit.windup = 0.5
	kit.warning = AreaEffect.new()
	kit.warning.delay = kit.windup
	kit.warning.fx_style = "hawser:R"
	kit.warning.visual_only = true
	kit.warning.show_all = true
	add_child(kit.warning)
	server._on_world_child(kit.warning)
	var markers := []
	for kind in ["link", "waypoint", "waypoint"]:
		var marker := Construct.new()
		marker.kind = kind
		marker.duration = 6.0
		add_child(marker)
		markers.append(marker)
		server._on_world_child(marker)
	var first := server._collect_effects()
	var start := server._effects_for(7, -1, first)
	world._on_effects(start)
	state._remember_effects(start)
	var ring := world.get_child(0) as AreaEffect
	var restored := FxClient.new()
	add_child(restored)
	restored._on_effects(state.remaining_effects(), true)
	kit.cancel_windup()
	markers[0].free() # Already gone by the next network tick.
	markers[1].queue_free()
	var stop := server._collect_effects()
	var ends := server._effects_for(7, -1, stop)
	world._on_effects(ends)
	restored._on_effects(ends)
	check(restored.get_child(1).is_queued_for_deletion() and not restored.get_child(3).is_queued_for_deletion(), "Replayed effects still respond to stops after a seek")
	restored.free()
	state._remember_effects(ends)
	check(ring.is_queued_for_deletion() and ring._fired, "Canceled Hard Over cannot land")
	check(world.get_child(1).is_queued_for_deletion() and world.get_child(2).is_queued_for_deletion() and not world.get_child(3).is_queued_for_deletion(), "Only the ended link and waypoint disappear")
	check(ends.size() == 3 and state.remaining_effects().size() == 1, "Replay seeks keep only the remaining waypoint")
	check(server._effects_for(8, -1, stop).size() == 1, "Late viewers receive only the surviving waypoint")
	var tape := ReplayState.new()
	tape._remember_effects(server._effects_for(DedicatedServer.RECORDER_ID, -1, first + stop))
	check(tape.remaining_effects().size() == 1, "Batched recorder sees starts before cancellations")
	markers[2]._time = 6.0
	markers[2].free()
	check(server._collect_effects().is_empty(), "Natural expiry sends no stop")
	world.free()
	server.free()


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var net := DedicatedServer.new()
	add_child(net)

	# N41: Dead Air (silence) and Spin Cut (slow) areas, and a slow field.
	var zones := []
	for row in [["res://data/hush.tres", "W", 1], ["res://data/shear.tres", "Q", 2]]:
		var src := ability(row[0], row[1])
		var area := AreaEffect.new()
		area.ability = src
		area.radius = 3.0
		area.delay = 5.0
		area.visual_only = true
		add_child(area)
		zones.append([area, row[2], "%s %s" % [row[0].get_file(), row[1]]])
	var slow := AbilityData.new()
	slow.radius = 3.0
	slow.duration = 5.0
	slow.delay = 5.0
	slow.slow_pct = 0.3
	var field := FieldEffect.new()
	field.ability = slow
	field.visual_only = true
	add_child(field)
	zones.append([field, 2, "slow field"])
	var damage := AbilityData.new()
	damage.radius = 3.0
	damage.duration = 5.0
	damage.delay = 5.0
	var plain := FieldEffect.new()
	plain.ability = damage
	plain.visual_only = true
	add_child(plain)
	zones.append([plain, 0, "damage field"])
	var heal := FieldEffect.new()
	heal.ability = Shop.get_item("mender_pylon").active
	heal.visual_only = true
	add_child(heal)
	zones.append([heal, 3, "Mender Pylon"])
	for z in zones:
		net._new_effects.append(z[0])
	var msgs: Array = net._collect_effects()
	for i in zones.size():
		var z = zones[i]
		var fx: Dictionary = msgs[i].fx if i < msgs.size() else {}
		check(AbilityFx.rim_for(z[0].ability)[1] == z[1], "%s offline rim is %d" % [z[2], z[1]])
		check(not fx.is_empty() and client_rim(fx) == z[1], "%s online rim matches offline (%d)" % [z[2], z[1]])
	check(client_rim({"k": "area", "stun": true}) == 1 and client_rim({"k": "area", "stun": false}) == 0, "messages from older servers still draw stun and damage rims")

	# N43: Wide Nozzle's foam cone on a remote puppet without talent picks.
	var biv := spawn("res://data/bivouac.tres", Game.TEAM_BLUE, Vector3.ZERO)
	biv.talent_picks[10] = 1
	biv._refresh_ability("Q")
	var q: AbilityData = biv.abilities["Q"]
	check(is_equal_approx(q.cast_range, 8.0) and is_equal_approx(q.width, 1.6), "Wide Nozzle hitbox is 8 m by 1.6 m")
	var ev := FxDirector.describe("cast", biv, Vector3.ZERO, {"ability": q, "key": "Q", "point": Vector3.RIGHT * 5})
	var puppet := spawn("res://data/bivouac.tres", Game.TEAM_BLUE, Vector3.BACK * 3)
	var size := AbilityFx.bivouac_q_size(ev, puppet.abilities["Q"])
	check(is_equal_approx(size.x, 8.0) and is_equal_approx(size.y, 1.6), "remote puppet draws the 8 m by 1.6 m cone (got %s)" % size)
	var base := AbilityFx.bivouac_q_size({}, puppet.abilities["Q"])
	check(is_equal_approx(base.x, 6.0) and is_equal_approx(base.y, 1.2), "without talents it stays 6 m by 1.2 m")

	# N45: Witching Hour's Midnight telegraph on a remote puppet.
	var epoch := spawn("res://data/epoch.tres", Game.TEAM_BLUE, Vector3.ZERO)
	epoch.talent_picks[25] = 0
	epoch._refresh_ability("R")
	var r: AbilityData = epoch.abilities["R"]
	check(is_equal_approx(r.radius, 16.0), "Witching Hour Midnight reaches 16 m")
	ev = FxDirector.describe("cast", epoch, Vector3.ZERO, {"ability": r, "key": "R"})
	var ep_puppet := spawn("res://data/epoch.tres", Game.TEAM_BLUE, Vector3.BACK * 3)
	check(is_equal_approx(EpochFx.midnight_reach(ev, ep_puppet), 16.0), "remote puppet telegraphs 16 m (got %s)" % EpochFx.midnight_reach(ev, ep_puppet))
	check(is_equal_approx(EpochFx.midnight_reach({}, ep_puppet), 13.0), "without talents it telegraphs 13 m")
	check(is_equal_approx(EpochFx.midnight_reach({"rng": r.cast_range}, ep_puppet), 13.0), "a cast event from an older server falls back to the puppet's 13 m")

	var client := FxClient.new()
	add_child(client)
	client._units[42] = puppet
	var packets := [{"k": "area", "fol": 42, "fu": 0.4, "x": 3, "z": 2, "r": 4, "delay": 0.4, "stun": true},
		{"k": "field", "fol": 42, "x": 3, "z": 2, "r": 4, "delay": 0, "dur": 1.5}]
	for seen in [false, true]:
		puppet.set_meta("net_seen", seen)
		client._on_effects(packets)
		var ring := client.get_child(-2) as AreaEffect
		var well := client.get_child(-1) as FieldEffect
		check(ring.follow_unit == (puppet if seen else null) and well.caster == (puppet if seen else null), "area and field bind only a seen puppet (seen=%s)" % seen)
		check(well.ability.follow_caster == seen, "unseen field keeps the packet position")
	var strike := {"k": "dstrike", "sid": 9, "team": 1, "unit": true, "dst": 42, "x": 0, "z": 0, "dl": 0.1}
	var tracker := {"sent": {}}
	var effects := [{"tracker": tracker, "team": 1, "fx": strike}]
	client._on_effects(net._effects_for(1, -1, effects))
	var original: DelayedStrike = client._strikes[9]
	tracker.revision = 1
	strike.dl = 0.5
	var update := net._effects_for(1, -1, effects)
	client._on_effects(update)
	check(original.time_left() == 0.5, "pending strike gets its new impact time")
	original._process(0.51)
	var count := client.get_child_count()
	client._on_effects(update)
	check(client.get_child_count() == count, "a late retime cannot replay a landed strike")
	original.free()
	client._on_effects(update)
	check(client.get_child_count() == count - 1, "a late retime cannot respawn an expired visual")
	client._on_effects(net._effects_for(2, -1, effects))
	check(is_instance_valid(client._strikes[9]), "a newly seeing peer still receives the strike")
	_test_standing_effects(client)
	_test_early_ends()
	_test_enemy_beams()
	client.free()
	print("online_ability_fx_sync_smoke: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _test_standing_effects(client: FxClient) -> void:
	var server := DedicatedServer.new()
	var caster := spawn("res://data/quasar.tres", 0, Vector3.ZERO)
	caster.set_meta("net_id", 71)
	var remote := spawn("res://data/quasar.tres", 0, Vector3.ZERO)
	remote.puppet = true
	client._units[71] = remote
	var wall := Construct.new()
	wall.duration = 6.0
	wall.kind = "wall"
	wall.b = Vector3.RIGHT
	var mirror := Mirror.new()
	mirror.duration = 8.0
	var beam := BeamEffect.new()
	beam.channel = true
	beam.caster = caster
	beam.delay = 0.5
	beam.duration = 4.0
	for node in [wall, mirror, beam]:
		add_child(node)
		server._on_world_child(node)
	var first := server._collect_effects()
	var start := server._effects_for(11, -1, first)
	check(start.size() == 3, "Initial viewer sees the wall, mirror and beam")
	client._on_effects(start)
	var original := client.get_child(-1) as BeamEffect
	var owner := FxClient.new()
	add_child(owner)
	owner.player = NetChampion.new()
	owner.player.apply_data(load("res://data/quasar.tres"), 0)
	owner.add_child(owner.player)
	owner.player.beam_channel_left = 4.5
	owner._units[71] = owner.player
	owner._on_effects(server._effects_for(16, 0, first))
	var own_beam := owner.get_child(-1) as BeamEffect
	wall._time = 2.0
	mirror._time = 2.0
	beam._time = 2.0
	beam.dir = Vector3.RIGHT
	var running := server._collect_effects()
	check(server._effects_for(11, -1, running).is_empty(), "No repeated standing effects")
	var late := server._effects_for(12, -1, running)
	var returning := server._effects_for(13, 0, running)
	var by_kind := {}
	for fx in late:
		by_kind[fx.k] = fx
	check(returning.size() == 3 and by_kind.get("cons", {}).get("dur") == 4.0 and by_kind.get("mirror", {}).get("dur") == 6.0, "Rejoin and late spectate restore standing objects for remaining life")
	var packet: Dictionary = by_kind.get("beam", {})
	check(packet.get("dur") == 2.5 and packet.get("dl") == 0.0 and packet.get("dx") == 1.0, "Late beam keeps current direction and remaining channel")
	if not packet.is_empty():
		remote.beam_channel_left = 0.0
		var late_client := FxClient.new()
		add_child(late_client)
		late_client._units[71] = remote
		late_client._on_effects([packet])
		check(remote.beam_channel_left == 2.5, "Late beam restores remote pose without the cast")
		late_client.free()
		var edge := FxClient.new()
		add_child(edge)
		edge._on_effects([packet])
		var tip := edge.get_child(-1) as BeamEffect
		tip._process(0.1)
		check(tip.is_live(), "A visible beam tip survives before its caster enters vision")
		edge._units[71] = remote
		edge._on_spawned([{"id": 71, "x": 0.0, "z": 0.0}])
		check(tip.caster == remote and is_equal_approx(remote.beam_channel_left, 2.4), "Gaining vision binds the existing channel with its remaining pose")
		edge.free()
	mirror.refresh()
	server._on_world_child(mirror)
	var refreshed := server._collect_effects()
	var again := server._effects_for(11, -1, refreshed)
	check(again.size() == 1 and again[0].k == "mirror" and again[0].dur == 8.0 and server._effects_for(14, -1, refreshed).size() == 3, "Refreshing a mirror updates each viewer just once")
	beam.interrupt()
	var stop := server._collect_effects()
	client._on_effects(server._effects_for(11, -1, stop))
	owner._on_effects(server._effects_for(16, 0, stop))
	check(own_beam != null and own_beam.ended and owner.player.beam_channel_left == 0.0, "The owner sees the interruption too")
	owner.free()
	var recorded := server._effects_for(DedicatedServer.RECORDER_ID, -1, first + stop)
	check(recorded.map(func(fx): return fx.k).filter(func(k): return k.begins_with("beam")) == ["beam", "beam_end"], "A batched replay keeps the start and stop in order")
	check(original != null and original.ended and remote.beam_channel_left == 0.0, "Interruption ends both the live beam and the pose")
	check(server._effects_for(15, -1, stop).all(func(fx): return fx.k in ["mirror", "cons"]), "No beam or interruption for a peer arriving after the stun")
	server.free()


class TipVision:
	var visible_id := 0

	func point_seen(_team, pos):
		return pos.x > 9.0

	func is_visible_to(_team, unit):
		return unit.get_meta("net_id", 0) == visible_id


func _test_enemy_beams() -> void:
	var server := DedicatedServer.new()
	var viewer := FxClient.new()
	add_child(viewer)
	var beams := []
	for id in [71, 72]:
		var caster := spawn("res://data/quasar.tres", 0, Vector3.ZERO)
		caster.set_meta("net_id", id)
		server._units_by_id[id] = caster
		var beam := BeamEffect.new()
		beam.team = 0
		beam.caster = caster
		beam.channel = true
		beam.duration = 4.0
		beam.points = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT * 10.0])
		add_child(beam)
		server._on_world_child(beam)
		beams.append(beam)
	var saved = Game.vision
	var sight := TipVision.new()
	Game.vision = sight
	var start := server._effects_for(17, 1, server._collect_effects())
	check(start.size() == 2 and start.all(func(fx): return fx.src == 0) and start[0].get("eid") != start[1].get("eid"), "Two enemy beam tips have distinct IDs and hidden casters")
	viewer._on_effects(start)
	var first := viewer.get_child(0) as BeamEffect
	var second := viewer.get_child(1) as BeamEffect
	beams[0].interrupt()
	var stop := server._effects_for(17, 1, server._collect_effects())
	check(stop.size() == 1 and stop[0].get("src", 0) == 0, "An unseen interruption keeps the caster hidden")
	viewer._on_effects(stop)
	check(first.ended and not second.ended, "Only the interrupted tip ends")
	sight.visible_id = 72
	viewer._units[72] = server._units_by_id[72]
	var update := server._effects_for(17, 1, server._collect_effects(), {72: true})
	viewer._on_effects(update)
	check(second.caster == viewer._units[72] and viewer.get_child_count() == 2, "Revealing a caster binds the existing beam")
	check(server._effects_for(17, 1, server._collect_effects(), {72: true}).is_empty(), "The caster is sent once")
	beams[1].interrupt()
	viewer._on_effects(server._effects_for(17, 1, server._collect_effects()))
	check(second.ended, "A revealed beam still stops by ID")
	var legacy: Dictionary = start[0].duplicate()
	legacy.erase("eid")
	legacy.src = 71
	viewer._on_effects([legacy])
	var old := viewer.get_child(-1) as BeamEffect
	viewer._on_effects([{"k": "beam_end", "src": 71}])
	check(old.ended, "Older recordings still stop beams by caster")
	Game.vision = saved
	viewer.free()
	server.free()
