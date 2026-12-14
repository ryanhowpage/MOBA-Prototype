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
	client.free()
	print("online_ability_fx_sync_smoke: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
