extends Node3D

var c: Champion
var a: Champion
var b: Champion
var failures := 0
var cracks: Array = []
var knockups: Array = []

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func champ(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.energy_resist = 0
	u.max_hp = 10000
	u.hp = u.max_hp
	return u

func reset() -> void:
	c.geyser = GeyserKit.new()
	c.position = Vector3.ZERO
	c.stats = MatchStats.new()
	c.talent_picks.clear()
	c.max_hp = c.data.max_hp + 100
	c.shield = 0
	c.jump_time = 0
	c.stasis_time = 0
	c.targetable = true
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
	for u in [a, b]:
		u.position = Vector3.RIGHT * 20
		u.hp = u.max_hp
		u.belay_time = 0
		u.cc_immune_time = 0
		u.tenacity = 0
	Game.match_time += 10
	cracks.clear()
	knockups.clear()

func cast(key: String, point := Vector3.RIGHT * 20) -> void:
	AbilityRunner.execute(c, c.abilities[key], point)

func knockup_seconds() -> float:
	return knockups.reduce(func(sum: float, k: Dictionary) -> float: return sum + k.duration, 0.0)

func step(t: float) -> void:
	Game.match_time += t
	c.geyser.tick(c, t)

func pick(level: int, option: int) -> void:
	c.talent_picks[level] = option
	for key in c.ability_order:
		c._refresh_ability(key)

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = champ("geyser", Game.TEAM_BLUE)
	a = champ("glass", Game.TEAM_RED)
	b = champ("glass", Game.TEAM_RED)
	Game.fx.connect(func(kind, source, pos, info):
		if kind == "passive" and source == c and info.get("effect") == "crack":
			cracks.append({"pos": pos, "delay": info.dur})
		if kind == "passive" and source == c and info.get("effect") == "knockup":
			knockups.append({"target": info.target, "duration": info.dur}))
	test_line()
	test_mantle()
	test_jump()
	test_volcano()
	test_caps()
	test_replication()
	test_tooltips()
	print("Geyser smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))

func test_line() -> void:
	reset()
	a.position = Vector3.RIGHT * 4
	b.position = Vector3.RIGHT * 8
	cast("Q")
	check(cracks.size() == 1 and cracks[0].pos == b.position and cracks[0].delay == 1.25, "Q places one crack at 8 m")
	step(0.99)
	check(a.hp == a.max_hp and b.hp == b.max_hp, "full second of warning")
	step(0.01)
	check(a.max_hp - a.hp == 75 and b.max_hp - b.hp == 75, "line hits both enemies with bonus health scaling")
	step(0.25)
	check(b.hp < a.hp and knockups.size() == 3, "delayed crust erupts")
	var health := b.hp
	var hits := knockups.size()
	a.position = b.position + Vector3.BACK * 1.51
	c.geyser.crack(c, b.position)
	step(1.25)
	check(b.hp < health and knockups.size() == hits and a.hp == a.max_hp - 75, "crust ICD preserves damage and radius")
	step(6)
	check(c.geyser.try_knockup(c, b, 0.5, "crust"), "crust recovers after six seconds")
	pick(10, 0)
	cast("Q")
	check(cracks.back().pos == Vector3.RIGHT * 10, "Long Crack reaches ten meters")
	pick(10, 1)
	cast("W")
	check(cracks.back().delay == 1.0, "Quick Crack shortens the warning")

func test_mantle() -> void:
	reset()
	a.position = Vector3.RIGHT * 1.9
	b.position = Vector3.RIGHT * 2.01
	cast("W")
	check(c.shield == 88 and cracks.size() == 1 and cracks[0].pos == c.position, "mantle shield and crack origin")
	step(1)
	check(a.hp == a.max_hp - 16 and b.hp == b.max_hp, "one scald within two meters")
	# Riding Blowhole's jet (stasis): the mantle holds and doesn't scald.
	c.stasis_time = 1.0
	var held: float = c.geyser.mantle_left
	step(1)
	check(a.hp == a.max_hp - 16 and is_equal_approx(c.geyser.mantle_left, held), "mantle pauses while airborne")
	c.stasis_time = 0.0
	c.shield = 0
	step(1)
	check(a.hp == a.max_hp - 16 and c.geyser.mantle_left == 0, "broken mantle stops scalding")
	pick(15, 0)
	cast("W")
	step(1)
	check(a.hp == a.max_hp - 40, "Scalding Mantle adds fifty percent")
	pick(15, 1)
	cast("W")
	check(c.shield == 151, "Thick Mantle bonus scales with health")

func test_jump() -> void:
	reset()
	pick(20, 1)
	a.position = Vector3.RIGHT * 4
	b.position = a.position
	b.parry_time = 1.0
	b.slow_time = 0.0
	b._slow_durations.clear()
	cast("E")
	check(c.in_stasis() and not c.targetable and c.jump_dest == a.position and cracks.is_empty(), "Blowhole takes off and clamps destination")
	c._tick_long_jump(0.74)
	check(c.in_stasis() and c.position == Vector3.ZERO, "still airborne before 0.75 s")
	c._tick_long_jump(0.011)
	check(c.targetable and c.position == a.position and a.hp == a.max_hp - 54 and a.is_slowed(), "landing deals damage and slows")
	check(b.parry_time == 0.0 and not b.is_slowed() and b.hp == b.max_hp, "parried Blowhole skips the landing slow and damage")
	check(cracks.size() == 1 and cracks[0].pos == c.position and is_equal_approx(knockup_seconds(), 0.4), "Hot Landing and one landing crack")
	pick(20, 0)
	cast("E")
	check(Game.flat_dist(c.position, c.jump_dest) == 6, "High Jet reaches six meters")

func test_volcano() -> void:
	reset()
	pick(25, 1)
	var center := Vector3.RIGHT * 8
	a.position = center + Vector3.BACK
	b.position = center + Vector3.BACK * 5
	cast("R")
	check(cracks.size() == 1 and cracks[0].pos == center, "volcano clamps the center to eight meters")
	step(0.49)
	check(a.hp == a.max_hp, "rings wait for their eruption")
	step(0.01)
	check(a.hp == a.max_hp - 64 and b.hp == b.max_hp, "inner ring only")
	a.position = center + Vector3.BACK * 3
	step(0.5)
	a.position = center + Vector3.BACK * 5
	step(0.5)
	check(a.hp == a.max_hp - 192 and b.hp == b.max_hp - 64, "moving enemy takes three hits, stationary enemy takes one")
	check(knockups.size() == 3 and knockups.filter(func(k): return k.target == a).size() == 2, "only two ring knock-ups per enemy and cast")
	check(a.is_slowed() and b.is_slowed(), "Frost Haze slows the zone")
	a.position = center
	for u in [a, b]:
		u.slow_time = 0.0
		u._slow_durations.clear()
		u.parry_time = 1.0
	c.geyser.resolve(c, {"kind": "ring", "i": 3, "hits": {}, "pos": center, "ability": c.abilities.R})
	check(a.is_slowed() and a.parry_time > 0.0 and not b.is_slowed() and b.parry_time == 0.0, "only an actual parried outer-ring hit blocks Frost Haze")
	a.parry_time = 0.0
	pick(25, 0)
	check(c.abilities.R.radius == 7, "Big Eruption scales rings to seven meters")

func test_caps() -> void:
	reset()
	var kit := c.geyser
	kit.try_knockup(c, a, 0.75, "line")
	kit.try_knockup(c, a, 0.5, "crust")
	var hits := {}
	kit.try_knockup(c, a, 0.5, "ring", hits)
	kit.try_knockup(c, a, 0.5, "ring", hits)
	check(knockup_seconds() == 2 and knockups.back().duration == 0.25, "last ring truncated at the rolling cap")
	check(not kit.try_knockup(c, a, 0.4, "landing"), "empty window budget skips landing")
	step(4)
	a.belay_time = 1
	check(not kit.try_knockup(c, a, 0.75, "line"), "Belay blocks knock-up")
	a.belay_time = 0
	a.cc_immune_time = 1
	check(not kit.try_knockup(c, a, 0.75, "line"), "CC immunity blocks knock-up")
	a.cc_immune_time = 0
	var caps = c.data.passive
	var old: float = caps.window_max_s
	caps.window_max_s = 0.3
	check(kit.try_knockup(c, a, 0.75, "line") and is_equal_approx(knockups.back().duration, 0.3), "cap reads the data and rolls off at four seconds")
	caps.window_max_s = old
	step(4)
	var old_ring: int = caps.ring_cap
	caps.ring_cap = 1
	hits.clear()
	check(kit.try_knockup(c, a, 0.5, "ring", hits) and not kit.try_knockup(c, a, 0.5, "ring", hits), "ring count reads the data")
	caps.ring_cap = old_ring
	var old_crust: float = caps.crust_cap_s
	caps.crust_cap_s = 1
	kit.try_knockup(c, a, 0.5, "crust")
	step(1)
	check(kit.try_knockup(c, a, 0.5, "crust"), "crust interval reads the data")
	caps.crust_cap_s = old_crust
	Game.match_time += caps.window_s
	a.cc_immune_time = 1.0
	check(not kit.try_knockup(c, a, 0.5, "line"), "a resisted retry can empty an expired target history")
	a.cc_immune_time = 0.0
	step(30)
	check(kit.recent.is_empty() and kit.crust_at.is_empty(), "expired knock-up records clear without another hit")
	a.parry_time = 1.0
	kit.resolve(c, {"kind": "crust", "pos": a.position})
	check(a.parry_time == 0.0 and not kit.recent.has(a.get_instance_id()), "parrying Thin Crust prevents its knock-up")

func test_replication() -> void:
	reset()
	var net := DedicatedServer.new()
	var client := ClientWorld.new()
	c.set_meta("net_id", 41)
	cast("Q")
	cast("W")
	cast("E")
	var state := net._geyser_state(c.team)
	check(state.hulls[41][0] == 3 and state.hulls[41][1] == 0.75 and not state.has("lines"), "snapshot includes mantle and airborne; Crackline's line rides the fx events")
	var replica := champ("geyser", c.team)
	replica.puppet = true
	replica.set_meta("net_id", 41)
	client._units = {41: replica}
	client._apply_geyser(state)
	check(StatusFx.active(replica).has("steam_mantle") and replica.jump_time == 0.75 and replica.geyser.pending.is_empty(), "puppet shows statuses without scheduling damage")
	client._apply_geyser({"hulls": {}, "lines": []})
	check(replica.geyser.mantle_left == 0 and replica.jump_time == 0, "missing hull clears both statuses")
	client.free()
	net.free()

func test_tooltips() -> void:
	reset()
	var p = c.data.passive
	var pt := AbilityText.passive_text(p, c)
	check(pt.contains("once every %s s" % AbilityText._n(p.crust_cap_s)) and pt.contains("twice per cast") and pt.contains("stop at %s s in any %s s" % [AbilityText._n(p.window_max_s), AbilityText._n(p.window_s)]), "Thin Crust tooltip names all three knock-up limits")
	check(pt.contains("Right now:"), "Thin Crust tooltip shows its damage right now")
	for key in ["Q", "W", "E", "R"]:
		var text := AbilityText.describe(c.base_abilities[key], c, 1).replace("\n", " ")
		check(text.contains("Right now:") and text.contains("bonus health"), "%s tooltip shows its numbers and Right now" % key)
	check(AbilityText.describe(c.base_abilities.W, c, 1).replace("\n", " ").contains("per second"), "Steam Mantle's scald reads per second")
	check(AbilityText.describe(c.base_abilities.R, c, 1).replace("\n", " ").contains("0.5, 1 and 1.5 s, reaching 2, 4 and 6 m"), "Cryovolcano tooltip lists ring times and reach")
	c.talent_picks = {10: 1, 15: 0, 20: 1, 25: 1}
	for key in c.ability_order:
		c._refresh_ability(key)
	check(AbilityText.passive_text(p, c).contains("After 1 s"), "Thin Crust displays the talented delay")
	var mantle := AbilityText.describe(c.base_abilities.W, c, 1).replace("\n", " ")
	check(mantle.contains("Scalds deal 50% more"), "Steam Mantle displays the talented scald")
	var scald := int(AbilityRunner.scaled_damage(c, c.abilities.W) * 1.5)
	check(mantle.contains("Right now: %d energy damage per second" % scald), "the live scald damage includes the talent")
	check(AbilityText.describe(c.base_abilities.E, c, 1).replace("\n", " ").contains("knocks them up for 0.4 s"), "Blowhole displays the talented knock-up")
