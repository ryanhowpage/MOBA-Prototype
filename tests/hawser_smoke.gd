extends Node3D

class FogFixture extends RefCounted:
	func is_visible_to(_team, _unit) -> bool:
		return false

class Replica extends ClientWorld:
	func _ready() -> void:
		pass

class CastRecorder extends DedicatedServer:
	var keys: Array[String] = []

	func send_cast(key: String, _point: Vector3, _shift_request := 0, _charge_request := 0) -> void:
		keys.append(key)

	func round_trip_ms() -> float:
		return 0.0

var failures := 0
var events: Array[Dictionary] = []
var c: Champion
var a: Champion
var b: Champion
var third: Champion


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int) -> Champion:
	var v := Champion.new()
	v.apply_data(load("res://data/%s.tres" % id), team)
	add_child(v)
	v.armor = 0
	v.max_hp = 4000
	v.hp = v.max_hp
	return v


func seen(effect: String, target: Unit) -> int:
	var count := 0
	for ev in events:
		if ev.get("effect") == effect and ev.get("target") == target:
			count += 1
	return count


func pick(level: int, index: int) -> void:
	c.talent_picks[level] = index
	for k in c.ability_order:
		c._refresh_ability(k)


func snag() -> void:
	c.cooldowns.W = 0
	c.mana = c.max_mana
	check(c.cast("W", a.position), "throws Snag")
	for child in get_children():
		if child is Skillshot and not child.is_queued_for_deletion():
			child._process(0.5)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("hawser", Game.TEAM_BLUE)
	Game.fx.connect(func(kind, source, _pos, info):
		if kind == "passive" and source == c:
			events.append(info.duplicate()))
	c.max_hp = 1000
	a = voyager("glass", Game.TEAM_RED)
	b = voyager("glass", Game.TEAM_RED)
	third = voyager("glass", Game.TEAM_RED)
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	test_whip()
	test_snag()
	test_belay()
	test_fling()
	test_replication()
	test_prediction()
	test_tooltips()
	pick(10, 0)
	check(is_equal_approx(HawserKit.reach(c, "attack"), 3.5) and HawserKit.reach(c, "Q") == 5 and HawserKit.reach(c, "W") == 8.5 and HawserKit.reach(c, "E") == 4 and HawserKit.reach(c, "R") == 5, "Extra Cable moves every reach")
	print("Hawser smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)


func test_whip() -> void:
	a.position = Vector3.RIGHT * 5.2
	b.position = a.position + Vector3.BACK * 0.3
	third.position = Vector3.LEFT
	c.hp = 500
	c.hawser.cast(c, c.abilities.Q, Vector3.RIGHT)
	check(is_equal_approx(a.max_hp - a.hp, 65 * 1.25) and b.hp < b.max_hp and third.hp == third.max_hp, "Whipcrack hits only the forward arc and adds tip damage")
	check(seen("tip", a) == 1 and seen("tip", b) == 1 and seen("tip", third) == 0, "one tip event per qualifying target")
	check(c.hp == 530 and a.is_slowed(), "two tip Voyagers heal once and are slowed")
	a.parry_time = 1.0
	b.position = Vector3.LEFT * 10
	a.slow_time = 0.0
	a._slow_durations.clear()
	c.hp = 500
	c.hawser.cast(c, c.abilities.Q, Vector3.RIGHT)
	check(a.parry_time == 0.0 and c.hp == 500 and not a.is_slowed(), "parried tip grants no heal or slow")
	c.stun_time = 0.0
	a.position = Vector3.RIGHT
	a.slow_time = 0
	c.hawser.cast(c, c.abilities.Q, Vector3.RIGHT)
	check(not a.is_slowed(), "inner cable hit does not slow")
	pick(10, 1)
	check(is_equal_approx(HawserKit.tip_mult(c), 1.35), "Weighted Tip grants 35 percent")
	var small := Monster.new()
	add_child(small)
	c.hp = 500
	HawserKit.tip_effect(c, small, false)
	check(c.hp == 500, "small monsters grant no tip healing")
	small._lead = true
	HawserKit.tip_effect(c, small, false)
	check(c.hp == 530, "large monsters grant tip healing")
	small.free()


func test_snag() -> void:
	a.position = Vector3.RIGHT * 5
	b.position = Vector3.RIGHT * 7
	third.position = Vector3.LEFT * 20
	snag()
	check(c.hawser.snagged == a and c.hawser.snag_left == 2, "Snag tethers the first contact for two seconds")
	check(seen("snag", a) == 1 and seen("snag", b) == 0 and events.back().dur == 2, "Snag publishes its target and duration")
	c.velocity = Vector3(0.02, 3, 0)
	check(c.cast("W", a.position) and is_equal_approx(a._knock_target.x, 2.5) and c.cooldowns.W > 0, "drift with vertical velocity Yanks 2.5 m and starts cooldown")
	check(seen("yank", a) == 1 and seen("snag_end", a) == 1, "Yank and detach events identify their target")
	a.knocked = false
	pick(15, 0)
	snag()
	c.velocity = Vector3.RIGHT
	check(c.cast("W", a.position) and is_equal_approx(c._dash_target.x, 3), "moving toward the target Reels to two meters short")
	check(seen("reel", a) == 1 and seen("snag_end", a) == 1, "first Double Snag Reel keeps the tether")
	c._tick_dash(1)
	check(not c.hawser.snag_recast(c, "reel") and c.hawser.snag_recast(c, "yank"), "Double Snag requires the other recast")
	c.position = Vector3.ZERO
	a.knocked = false
	pick(15, 1)
	snag()
	check(a.is_slowed(), "Barbed Snag slows while tethered")
	a.position.x = 10.1
	c.hawser.tick(c, 0.1)
	check(c.hawser.snagged == null and not a.is_slowed() and seen("snag_end", a) == 3, "tether and slow break beyond ten meters")
	a.position = Vector3.RIGHT * 4
	snag()
	c.hawser.tick(c, 2.0)
	check(seen("snag_end", a) == 4 and c.cooldowns.W > 0, "Snag timeout detaches once")
	snag()
	a.die(null)
	check(seen("snag_end", a) == 5 and c.hawser.snagged == null, "target death detaches immediately")
	a.revive_now()
	a.max_hp = 4000
	a.hp = a.max_hp
	a.armor = 0


func test_belay() -> void:
	c.hawser.cast(c, c.abilities.E, Vector3.RIGHT)
	c.knock_to(Vector3.RIGHT * 3, 10)
	c.apply_leash(a, 2, 2, 1)
	check(not c.knocked and not c.apply_knockup(1) and c.leash_time <= 0.0, "Belay blocks hostile displacement")
	c.apply_stun(1)
	check(c.is_stunned(), "Belay still allows stun")
	c.stun_time = 0
	var before := c.hp
	c.take_damage(100, null, Unit.DMG_TRUE)
	check(is_equal_approx(before - c.hp, 80), "Belay reduces damage by 20 percent")
	a.position = Vector3.RIGHT * 4
	b.position = Vector3(3.8, 0, 1.2)
	third.position = Vector3.LEFT * 3
	before = b.hp
	var behind := third.hp
	c.hp = 300
	c._release_attack(a)
	check(is_equal_approx(c.hp, 330), "a multi-target tip sweep heals just once")
	check(b.hp < before and third.hp == behind and is_equal_approx(c.attack_range + c.attack_reach_bonus(), 3.5), "Belay attacks sweep the forward arc at 3.5 m")
	var field := AreaEffect.new()
	var pull := AbilityData.new()
	pull.drag_speed = 2.0
	field.setup(a, 0, 4, 1, pull)
	add_child(field)
	field.position = c.position + Vector3.RIGHT * 2
	var start := c.position
	field._drag(0.25)
	check(c.position.is_equal_approx(start), "Belay prevents Singularity drag")
	c.hawser.tick(c, 3)
	field._drag(0.25)
	check(c.position.x > start.x, "Singularity drags again when Belay ends")
	c.position = start
	field.free()


func test_fling() -> void:
	a.position = Vector3.RIGHT
	b.position = Vector3.RIGHT * 2
	third.position = Vector3.RIGHT * 3
	c.hawser.cast(c, c.abilities.R, Vector3.BACK)
	c.apply_stun(1)
	check(not c.hard_over_winding() and not a.knocked, "CC cancels the windup")
	c.stun_time = 0
	c.hawser.cast(c, c.abilities.R, Vector3.BACK)
	c.hawser.tick(c, 0.5)
	check(a.knocked and b.knocked and not third.knocked, "Hard Over hooks the nearest two")
	var before := a.hp
	a._tick_knock(0.51)
	b._tick_knock(0.51)
	check(seen("hard_over_land", a) == 1 and seen("hard_over_land", b) == 1 and events.back().wall, "each paired landing publishes its collision bonus")
	check(is_equal_approx(a.position.z, 5) and is_equal_approx(before - a.hp, 250) and is_equal_approx(a.stun_time, 1.5), "paired landing applies the collision bonus once")
	a.position = Vector3.RIGHT
	b.position = Vector3.RIGHT * 2
	b.parry_time = 1.0
	third.position.x = 30
	a.stun_time = 0.0
	c.hawser.fling(c)
	before = a.hp
	a._tick_knock(1.0)
	check(b.parry_time == 0.0 and not b.knocked and is_zero_approx(a.position.x) and is_equal_approx(before - a.hp, 150.0) and is_equal_approx(a.stun_time, 1.0), "a parried partner leaves a centered solo fling without collision damage or stun")
	c.stun_time = 0.0
	b.position.x = 30
	third.position.x = 30
	a.position = Vector3.RIGHT
	a.stun_time = 0
	pick(25, 1)
	c.hawser.fling(c)
	before = a.hp
	a._tick_knock(0.51)
	check(not events.back().wall, "clear solo landing publishes wall false")
	check(is_equal_approx(before - a.hp, 150 + a.max_hp * 0.04) and is_equal_approx(a.stun_time, 1), "single Rope Burn landing adds percent health and base stun")
	a.position = Vector3.RIGHT
	b.position = Vector3.RIGHT * 2
	third.position = Vector3.RIGHT * 3
	pick(25, 0)
	c.hawser.fling(c)
	check(a.knocked and b.knocked and third.knocked, "Three Lines hooks three Voyagers")
	for victim in [a, b, third]:
		victim._tick_knock(1.0)
	a.position = Vector3.RIGHT
	b.position.x = 30
	third.position.x = 30
	var wall := Construct.new()
	wall.kind = "blast"
	wall.team = a.team
	wall.a = Vector3(-5, 0, 2)
	wall.b = Vector3(5, 0, 2)
	wall._up = true
	Construct.barriers.append(wall)
	c.hawser.fling(c)
	before = a.hp
	a._tick_knock(1.0)
	check(a.position.z < 2 and is_equal_approx(before - a.hp, 250) and is_equal_approx(a.stun_time, 1.5), "wall truncates a single flight and grants collision damage")
	a.position = Vector3.BACK * 3
	c.position = Vector3.ZERO
	c.hawser.snagged = a
	c.hawser.snag_left = 2
	c.hawser.snag_recast(c, "yank")
	check(a._knock_target.z > 2, "a Blast Wall stops Yank")
	Construct.barriers.erase(wall)
	wall.free()


func test_replication() -> void:
	var net := DedicatedServer.new()
	var client := Replica.new()
	c.set_meta("net_id", 41)
	a.set_meta("net_id", 42)
	c.hawser.snagged = a
	c.hawser.snag_left = 1.5
	c._recast_until.W = Game.match_time + 1.5
	c.belay_time = 2.5
	c.hawser.windup = 0.3
	var state := net._hawser_state(-1)
	check(state[41][0] == (HawserKit.BELAY_BIT | HawserKit.SNAG_BIT) and state[41][1] == 42, "spectator snapshot identifies anchor and tether endpoints")
	var replica := voyager("hawser", Game.TEAM_BLUE)
	var target := voyager("glass", Game.TEAM_RED)
	replica.set_meta("net_id", 41)
	target.set_meta("net_id", 42)
	client._units = {41: replica, 42: target}
	client._apply_hawser(state)
	check(replica.belay_time > 0 and replica.hawser.snagged == target and replica.hard_over_winding(), "client restores Belay, Snag and windup")
	var previous_vision = Game.vision
	Game.vision = FogFixture.new()
	replica.set_meta("net_id", 43)
	var friendly := net._hawser_state(c.team)
	replica.set_meta("net_id", 41)
	client._apply_hawser(friendly)
	check(replica._recast_until.W == c._recast_until.W and replica.hawser.snagged == null, "friendly snapshot retains recast without revealing a hidden target")
	Game.vision = previous_vision
	client._apply_hawser({})
	check(replica.belay_time == 0 and replica.hawser.snagged == null and target.hawser_lines.is_empty(), "client clears absent status and tether")
	var ev := FxDirector.describe("passive", c, c.position, {"effect":"hard_over_land", "target":a, "wall":true})
	var packed := FxDirector.encode(ev, net._id_of)
	var decoded := FxDirector.decode(packed, func(id): return client._units.get(id))
	check(decoded.get("pe") == "hard_over_land" and decoded.get("wall") == true and decoded.get("tgt") == target, "landing collision and target survive the network event")
	client.free()
	net.free()


func test_prediction() -> void:
	var recorder := CastRecorder.new()
	var local := NetChampion.new()
	local.apply_data(load("res://data/hawser.tres"), Game.TEAM_BLUE)
	local.net = recorder
	add_child(local)
	local.ranks.W = 1
	local._refresh_ability("W")
	check(local.cast("W", a.position) and recorder.keys == ["W"], "client sends initial Snag")
	check(local.cooldowns.W == 0 and not local._predicted_fx.is_empty(), "initial throw predicts its effect and leaves cooldown to server")
	local._predicted_fx.clear()
	check(not local.cast("W", a.position) and local._predicted_fx.is_empty() and recorder.keys == ["W"], "a second press before confirmation cannot replay Snag")
	local._recast_until.W = Game.match_time + 2
	check(local.cast("W", a.position) and recorder.keys == ["W", "W"], "client sends Snag recast")
	check(local._predicted_fx.is_empty() and local.cooldowns.W == 0, "recast skips throw presentation and cooldown prediction")
	local.free()
	recorder.free()


func test_tooltips() -> void:
	var q := c.abilities.Q.duplicate() as AbilityData
	q.cable_rules = {"tip_slow": 0.42, "slow_seconds": 2}
	check("42% for 2 s" in AbilityText.effect(c.base_abilities.Q, 1, false, q), "tip slow text reads the active ability data")
	pick(20, 0)
	var tooltip := AbilityText.effect(c.base_abilities.E, 1, false, c.abilities.E)
	check("4 s" in tooltip, "Long Belay tooltip reflects learned duration")
	pick(20, 1)
	tooltip = AbilityText.effect(c.base_abilities.E, 1, false, c.abilities.E)
	check("15%" in tooltip, "Sweep Lash tooltip shows its slow")
	pick(25, 0)
	tooltip = AbilityText.effect(c.base_abilities.R, 1, false, c.abilities.R)
	check("3 nearby Voyagers" in tooltip, "Three Lines tooltip shows three targets")
	pick(25, 1)
	tooltip = AbilityText.effect(c.base_abilities.R, 1, false, c.abilities.R)
	check("2 nearby Voyagers" in tooltip and "4% of its maximum health" in tooltip, "Rope Burn tooltip shows target count and health damage")
