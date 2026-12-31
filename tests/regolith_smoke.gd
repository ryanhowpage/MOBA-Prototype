extends Node3D
## Regolith: every ability and talent, what stops them, what clients are sent,
## and what their bot does. Run from the project folder:
##   godot --headless --path . res://tests/regolith_smoke.tscn

const STEP := 1.0 / 60.0
const FAR := Vector3(0, 0, 40)

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, by := 0.6) -> bool:
	return absf(a - b) <= by


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50)
	u.set_physics_process(false)
	put(u, at)
	return u


## Fresh and unhurt at `at`, with nothing on it.
func put(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	if u.carry != null:
		u.carry.finish()
	u.cancel_charge()
	u.cleanse(0.0)
	u.cc_immune_time = 0.0
	u.targetable = true
	u.safe_until = 0.0
	u.shield = 0.0
	u.shield_time = 0.0
	u.haste_time = 0.0
	u.last_hit_by = null
	u.max_hp = 2000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	u.velocity = Vector3.ZERO
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	for k in u.charges:
		u.charges[k] = u.abilities[k].charges
	u.stop()


## Everything back to the start: Regolith in the middle, the ally at `a`, the
## enemy at `f`, nothing on the ground and no ore stored.
func fresh(a := FAR, f := -FAR) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	c.kit._store(0)
	put(c, Vector3.ZERO)
	put(ally, a)
	put(foe, f)


func talent(tier: int, pick: int) -> void:
	c.level = 25
	c.talent_picks.clear()
	if tier > 0:
		c.talent_picks[tier] = pick
	for k in c.ability_order:
		c._refresh_ability(k)


func ranks(n: int) -> void:
	for k in c.ability_order:
		c.ranks[k] = mini(n, 3 if k == "R" else 4)
		c._refresh_ability(k)


func run(seconds: float, step := STEP) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += step
		for u in Game.units.duplicate():
			if is_instance_valid(u) and not u.is_queued_for_deletion():
				u._simulate(step)
		for z in KitZone.active.duplicate():
			if is_instance_valid(z) and not z.is_queued_for_deletion():
				z._process(step)
		t += step


func zones(kind: String) -> Array:
	return KitZone.active.filter(func(z): return z.kind == kind and not z.visual_only and not z.is_queued_for_deletion())


## Taps W at once, whether or not a charge already waits.
func tap() -> bool:
	c.cooldowns.W = 0.0
	var ok := c.cast("W", c.global_position)
	if c.is_charging():
		ok = c.release_charge()
	return ok


func hold() -> bool:
	if not c.cast("W", c.global_position):
		return false
	run(0.35)
	return not c.is_charging()


func _ready() -> void:
	await get_tree().process_frame
	set_process(false)
	Game.world = self
	Game.match_time = 100.0
	c = voyager("regolith", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("ballast", Game.TEAM_BLUE, FAR)
	foe = voyager("ballast", Game.TEAM_RED, -FAR)
	for u in [c, ally, foe]:
		u.set_process(false)
	c.level = 1
	ranks(1)
	for part in [test_ore, test_burrow, test_burrow_stopped, test_charge, test_hold, test_wall, test_wall_path, test_drill, test_shaft, test_talents, test_text, test_online, test_client_press, test_bot]:
		part.call()
	print("Regolith: %s" % ("all passed" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures > 0 else 0)


func test_ore() -> void:
	fresh()
	check(c.cast("W", Vector3.ZERO), "a press plants at once while nothing is in the ground")
	var bits := zones("ore")
	check(bits.size() == 1 and near(Game.flat_dist(bits[0].global_position, c.global_position), 1.8, 0.1), "an ability breaks one piece of ore loose beside them")
	c.global_position = bits[0].global_position
	run(STEP * 2)
	check(c.kit.ore == 1 and zones("ore").is_empty(), "walking over it stores it")
	check(near(c.shield, 10.0 + 0.01 * c.max_hp, 0.5), "and gives 10 plus 1%% of max health as a shield (%.1f)" % c.shield)
	run(3.0)
	c.kit._break_ore(c.global_position, 2)
	for z in zones("ore"):
		z.global_position = c.global_position
	run(STEP * 2)
	check(near(c.shield, 3.0 * (10.0 + 0.01 * c.max_hp), 1.0) and c.shield_time > 4.8, "the shields stack and refresh (%.1f)" % c.shield)
	for i in 8:
		c.kit._break_ore(c.global_position, 1)
	for z in zones("ore"):
		z.global_position = c.global_position
	run(STEP * 2)
	check(c.kit.ore == 6, "six pieces are the most they store")
	fresh()
	c.kit._break_ore(Vector3(20, 0, 0), 1)
	run(7.8, 0.05)
	check(zones("ore").size() == 1, "a piece lies there")
	run(0.4, 0.05)
	check(zones("ore").is_empty(), "for 8 s")
	fresh(Vector3.ZERO)
	c.global_position = FAR
	c.kit._break_ore(Vector3.ZERO, 1)
	zones("ore")[0].global_position = Vector3.ZERO
	run(0.1)
	check(zones("ore").size() == 1, "nobody else can take it")
	c.level = 11
	check(near(c.kit.pnum("shield"), 30.0, 0.01), "the shield grows by 2 a level")
	c.level = 1


func test_burrow() -> void:
	ranks(1)
	fresh(FAR, Vector3(6.5, 0, 1.0))
	var mana := c.mana
	check(c.cast("Q", Vector3(6, 0, 0)), "Burrow goes")
	check(not c.targetable and not c.hidden_in_peak_drop() and c.pad_locked(), "out of reach at once, but still seen diving in")
	check(near(c.cooldowns.Q, 14.0, 0.1) and near(mana - c.mana, 60.0, 0.1), "14 s cooldown and 60 mana")
	run(0.2)
	check(near(c.global_position.x, 0.0, 0.05), "on the spot")
	run(0.04)
	check(c.hidden_in_peak_drop() and not c.targetable, "then they are out of sight")
	var before := c.hp
	c.take_damage(100.0, foe)
	check(c.hp == before, "nothing hurts them there")
	var m := zones("mound")
	check(m.size() == 1 and m[0].always_seen and near(m[0].front().x, c.global_position.x, 0.3), "the moving earth is over them, for everyone to see")
	check(near(m[0].radius, 1.8, 0.01), "with the true size of the burst")
	run(0.45)
	check(c.targetable == false, "6 m takes more than 0.65 s")
	run(0.3)
	check(c.targetable and near(c.global_position.x, 6.0, 0.1) and c.carry == null, "and less than 0.95 s")
	check(near(foe.max_hp - foe.hp, 75.0 + 0.4 * c.ability_power, 1.0), "whoever is at the exit takes 75 (%.0f)" % (foe.max_hp - foe.hp))
	check(foe.is_stunned(), "and is thrown up")
	check(zones("ore").size() == 2, "a hit on a Voyager breaks two pieces loose")
	run(0.8)
	check(not foe.is_stunned(), "for 0.6 s")
	fresh()
	c.cast("Q", Vector3(1.0, 0, 0))
	run(0.53)
	check(c.carry == null, "the shortest dig takes 0.5 s")
	check(zones("ore").size() == 1, "a dig that hits nobody breaks one piece loose")
	fresh()
	c.cast("Q", Vector3(30, 0, 0))
	run(1.0)
	check(near(c.global_position.x, 7.0, 0.05), "7 m is the farthest")
	fresh()
	c.grounded_time = 1.0
	check(not c.can_cast("Q") and not c.can_cast("R") and c.can_cast("W"), "Grounded keeps them above ground")


func test_burrow_stopped() -> void:
	fresh(FAR, Vector3(5, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.2)
	foe.apply_stun(2.0)
	c.apply_stun(1.0)
	run(1.0)
	check(c.targetable and near(c.global_position.x, 5.0, 0.1), "a stun can't leave them stuck underground")
	fresh(FAR, Vector3(5, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.2)
	var hp := foe.hp
	c.die(foe)
	run(1.0)
	check(c.carry == null and foe.hp == hp, "dying underground ends it with no burst")
	c.revive_now()
	run(0.1)
	check(c.targetable and c.alive and not c.hidden_in_peak_drop(), "and they come back whole")


func test_charge() -> void:
	fresh(FAR, Vector3(2.4, 0, 0))
	check(c.cast("W", Vector3.ZERO) and zones("charge").size() == 1, "a charge lies at their feet")
	check(near(c.cooldowns.W, 8.0, 0.1), "8 s cooldown")
	var hp := foe.hp
	run(0.5)
	check(foe.hp == hp, "it does nothing by itself")
	for i in 3:
		c.global_position = Vector3(0, 0, 3.0 * (i + 1))
		check(tap(), "tap %d plants another" % (i + 2))
	check(zones("charge").size() == 3 and not zones("charge").any(func(z): return z.global_position == Vector3.ZERO), "only three stay; the oldest goes")
	run(9.7, 0.05)
	check(zones("charge").size() == 3, "they last")
	run(0.5, 0.05)
	check(zones("charge").is_empty(), "10 s")
	fresh()
	tap()
	c.die(foe)
	check(zones("charge").is_empty(), "their charges go with them")
	c.revive_now()


func test_hold() -> void:
	fresh(FAR, Vector3(2.4, 0, 0))
	tap()
	var mana := c.mana
	check(c.cooldowns.W > 7.0 and c.can_cast("W") and hold(), "holding works while W is on cooldown")
	check(c.mana >= mana and c.cooldowns.W > 7.0 and c.cooldowns.W < 8.0, "it costs nothing and starts no cooldown")
	check(near(foe.max_hp - foe.hp, 50.0 + 0.3 * c.ability_power, 1.0), "one charge deals 50 (%.0f)" % (foe.max_hp - foe.hp))
	check(near(foe.slow_pct, 0.4, 0.01) and not foe.is_stunned(), "slows by 40% and doesn't stun")
	check(zones("charge").is_empty() and zones("ore").size() == 2, "the charge is gone, and the hit broke ore loose")
	check(not c.can_cast("W"), "with nothing planted the key waits for its cooldown")
	fresh(FAR, Vector3(1.0, 0, 0))
	tap()
	c.global_position = Vector3(2.0, 0, 0)
	tap()
	hold()
	check(near(foe.max_hp - foe.hp, 100.0 + 0.6 * c.ability_power, 1.0) and foe.is_stunned(), "two at once hit twice and stun")
	run(0.85)
	check(foe.is_stunned(), "the stun lasts")
	run(0.25)
	check(not foe.is_stunned(), "1 s")
	fresh()
	tap()
	check(c.cast("W", Vector3.ZERO) and c.is_charging(), "a press waits to see if it is held")
	run(0.1)
	check(not c.release_charge() and zones("charge").size() == 1, "a tap on cooldown does nothing")
	c.cast("W", Vector3.ZERO)
	run(0.1)
	c.apply_stun(0.5)
	run(0.3)
	check(not c.is_charging() and zones("charge").size() == 1, "a stun in the middle of a hold sets nothing off")
	fresh(FAR, Vector3(1, 0, 0))
	tap()
	c.global_position = Vector3(30, 0, 0)
	check(hold() and foe.hp < foe.max_hp, "charges go off from any distance")


func test_wall() -> void:
	fresh(FAR, Vector3(3, 0, 0.2))
	check(c.cast("E", Vector3(3, 0, 0)), "Ore Wall goes")
	var w: RegolithKit.Wall = zones("wall")[0]
	check(near(w.radius * 2.0, 3.0, 0.01) and near(w.total, 2.5, 0.01), "with no ore it is 3 m wide for 2.5 s")
	check(near(c.shield, 60.0 + 0.2 * c.ability_power, 1.0) and near(c.shield_time, 3.0, 0.05), "60 shield for 3 s")
	run(0.2)
	check(absf(foe.global_position.x - 3.0) > 0.85, "nobody is left standing in it (%.2f)" % foe.global_position.x)
	run(2.5)
	check(zones("wall").is_empty(), "it crumbles")
	fresh()
	c.kit._store(4)
	c.cast("E", Vector3(9, 0, 0))
	w = zones("wall")[0]
	check(near(w.radius * 2.0, 5.0, 0.01) and near(w.total, 3.5, 0.01) and near(w.global_position.x, 5.0, 0.01), "four ore: 5 m wide for 3.5 s, up to 5 m away")
	check(c.kit.ore == 0 and near(c.abilities.E.width, 3.0, 0.01), "the ore is spent")
	check(zones("ore").size() == 1, "and one new piece breaks loose")


func test_wall_path() -> void:
	fresh(FAR, Vector3(7, 0, 0))
	c.kit._store(6)
	c.cast("E", Vector3(4, 0, 0))
	foe.order_move(Vector3(0, 0, 0))
	var most := 0.0
	var through := false
	for i in 200:
		run(STEP)
		most = maxf(most, absf(foe.global_position.z))
		if absf(foe.global_position.x - 4.0) < 0.3 and absf(foe.global_position.z) < 2.9:
			through = true
		if foe.global_position.x < 1.0:
			break
	check(not through and most > 3.0, "an enemy walks around it (%.1f m out)" % most)
	for z in zones("wall"):
		z.finish()
	foe.global_position = Vector3(7, 0, 0)
	foe.order_move(Vector3.ZERO)
	most = 0.0
	for i in 60:
		run(STEP)
		most = maxf(most, absf(foe.global_position.z))
	check(most < 0.2 and KitZone.solid_circles().is_empty(), "and straight through once it is gone")


func test_drill() -> void:
	ranks(1)
	fresh(FAR, Vector3(12, 0, 3.0))
	check(c.cast("R", Vector3(20, 0, 0)), "Core Drill goes")
	run(0.9)
	check(not c.targetable, "the ride takes 1 s")
	run(0.15)
	check(c.targetable and near(c.global_position.x, 12.0, 0.05), "and reaches 12 m")
	check(near(foe.max_hp - foe.hp, 160.0 + 0.6 * c.ability_power, 1.0) and foe.is_stunned(), "160 to everyone within 3.4 m, thrown up")
	run(0.85)
	check(foe.is_stunned(), "for")
	run(0.3)
	check(not foe.is_stunned(), "1 s")
	check(zones("shaft").size() == 1 and zones("ore").size() == 2, "the shaft stands open and ore lies there")


func test_shaft() -> void:
	fresh(Vector3(0.5, 0, 0))
	c.cast("R", Vector3(10, 0, 0))
	run(1.05)
	check(KitZone.usable_by(ally) != null and KitZone.usable_by(ally).use_text(ally) != "", "an ally at the mouth is offered the shaft")
	check(KitZone.usable_by(c) == null and KitZone.usable_by(foe) == null, "Regolith and enemies aren't")
	check(KitZone.use_near(ally) and not ally.targetable, "the ally goes in")
	run(0.65)
	check(ally.targetable and near(ally.global_position.x, 10.0, 0.1), "and is through after 0.6 s")
	check(KitZone.use_near(ally), "it works the other way too")
	run(0.3)
	c.die(foe)
	run(0.4)
	check(ally.targetable and near(ally.global_position.x, 0.0, 0.1), "and carries them to the end if Regolith dies")
	c.revive_now()
	run(3.7, 0.05)
	check(zones("shaft").is_empty() and not KitZone.use_near(ally), "it closes after 5 s")
	fresh(Vector3(0.5, 0, 0))
	c.cast("R", Vector3(10, 0, 0))
	run(1.05)
	KitZone.use_near(ally)
	run(0.1)
	ally.die(foe)
	run(1.0)
	check(ally.carry == null, "an ally who dies in there is let go")
	ally.revive_now()
	ally.root_until = Game.match_time + 1.0
	ally.global_position = Vector3(0.5, 0, 0)
	check(KitZone.usable_by(ally) == null, "a rooted ally can't use it")
	ally.root_until = 0.0
	ally.die(foe)
	ally.revive_at(Vector3(0.5, 0, 0), 1.0, 1.0, 1.2)
	check(KitZone.use_near(ally), "one just called back may use it")
	run(0.7)
	check(ally.carry == null and not ally.targetable, "and stays safe when they come out")
	run(0.6)
	check(ally.targetable, "until that is over")


func test_talents() -> void:
	ranks(1)
	talent(10, 0)
	fresh()
	c.cast("Q", Vector3(2, 0, 0))
	run(1.0)
	check(c.can_cast("Q") and c.cast("Q", Vector3(5, 0, 0)) and near(c.abilities.Q.cooldown, 17.0, 0.01), "Double Burrow holds two, with 3 s more cooldown")
	run(1.0)
	check(not c.can_cast("Q"), "and no third")
	talent(10, 1)
	fresh()
	c.cast("Q", Vector3(30, 0, 0))
	run(1.0)
	check(near(c.global_position.x, 9.5, 0.05), "Long Tunnel reaches 9.5 m")
	talent(15, 0)
	fresh(FAR, Vector3(3.6, 0, 0))
	tap()
	tap()
	hold()
	check(near(c.abilities.W.radius, 3.4, 0.01) and foe.is_stunned(), "Tremor reaches 0.8 m farther")
	run(1.15)
	check(foe.is_stunned(), "and stuns")
	run(0.2)
	check(not foe.is_stunned(), "for 1.25 s")
	talent(15, 1)
	fresh(FAR, Vector3(1, 0, 0))
	tap()
	hold()
	foe.hp = 500.0
	foe.heal(100.0, null)
	check(near(foe.hp, 560.0, 1.0), "Shattered Ground cuts healing by 40%% (%.0f)" % (foe.hp - 500.0))
	talent(20, 0)
	fresh()
	var slow := c.current_move_speed()
	c.cast("E", Vector3(3, 0, 0))
	check(near(c.current_move_speed(), slow * 1.3, 0.05), "Ore Rush gives 30% move speed")
	run(3.1)
	check(near(c.current_move_speed(), slow, 0.05), "for 3 s")
	talent(20, 1)
	fresh()
	check(c.kit.cap() == 9, "Dense Ore stores 9")
	talent(25, 0)
	check(near(c.abilities.R.radius, 4.6, 0.01), "Deep Core bursts 1.2 m wider")
	talent(25, 1)
	check(near(c.abilities.R.cooldown, 60.0, 0.01), "Drill Through is 30 s shorter")
	talent(0, 0)
	c.level = 1


func test_text() -> void:
	var bad := []
	for k in ["Q", "W", "E", "R"]:
		var t := VoyagerKit.text_of(c.data.abilities[["Q", "W", "E", "R"].find(k)], 1)
		if "{" in t or " 0 " in t:
			bad.append(t)
	var p := VoyagerKit.passive_text_of(c.data.passive, c)
	check(bad.is_empty() and not "{" in p and "10" in p and "1%" in p, "every number in the tooltips is filled in %s" % [bad])


func _copy_of(kind: String, team: int) -> KitZone:
	var id_of := func(u): return u.get_instance_id() if u != null and is_instance_valid(u) else 0
	var unit_of := func(id): return instance_from_id(id) if id != 0 else null
	KitZone.apply_rows(KitZone.rows(team, id_of), self, unit_of)
	for z in KitZone.active:
		if z.visual_only and z.kind == kind and not z.is_queued_for_deletion():
			return z
	return null


func test_online() -> void:
	ranks(1)
	fresh(Vector3(0.5, 0, 0))
	c.kit._store(4)
	var states: Dictionary = c.kit.public_state(Game.TEAM_RED, Callable())
	var client := RegolithKit.new()
	client.c = foe
	client.apply_public(states, Callable())
	check(client.ore == 4, "clients know how much ore is stored")
	var had := [client._told, client._poses]
	client.rewound()
	check(had == [true, c.kit._poses] and not client._told, "an old pose isn't played by whoever has just arrived, or jumped in a replay")
	c.cast("Q", Vector3(6, 0, 0))
	run(0.3)
	var m: RegolithKit.Mound = _copy_of("mound", Game.TEAM_RED)
	var real: RegolithKit.Mound = zones("mound")[0]
	check(m != null and near(m.front().x, real.front().x, 0.05) and m.info.k == "Q", "the other team's screen has the moving earth")
	var row := Carry.from_row(c, c.carry.describe(func(_u): return 0, true), func(_i): return null)
	check(row.hides() and row.locks(), "a client hides whoever is underground")
	run(1.0)
	KitZone.apply_rows({}, self, func(_i): return null)
	c.global_position = Vector3.ZERO
	c.cast("E", Vector3(4, 0, 0))
	var w: RegolithKit.Wall = _copy_of("wall", Game.TEAM_RED)
	check(w != null and w.walk_circles() == zones("wall")[0].walk_circles(), "a client's wall blocks the same ground")
	KitZone.apply_rows({}, self, func(_i): return null)
	fresh(Vector3(0.5, 0, 0))
	c.cast("R", Vector3(10, 0, 0))
	run(1.05)
	var s: RegolithKit.Shaft = _copy_of("shaft", Game.TEAM_BLUE)
	check(s != null and s.use_text(ally) != "" and s.use_text(foe) == "", "an ally's screen offers the shaft")
	KitZone.apply_rows({}, self, func(_i): return null)
	tap()
	var w2: RegolithKit.Charge = _copy_of("charge", Game.TEAM_BLUE)
	check(w2 != null and w2.caster == c and near(w2.radius, 2.6, 0.01), "a client's charge has its owner and size")
	KitZone.apply_rows({}, self, func(_i): return null)


## The press as Regolith's own online client sees it.
func test_client_press() -> void:
	fresh()
	var me := NetChampion.new()
	me.apply_data(c.data, Game.TEAM_BLUE)
	me.net = StubNet.new()
	add_child(me)
	me.ranks.W = 1
	me._refresh_ability("W")
	me.mana = 300.0
	check(me.cast("W", Vector3.ZERO) and not me.is_charging() and me.cooldowns.W > 7.0, "a client's first press plants at once")
	var z := RegolithKit.Charge.new()
	z.kind = "charge"
	z.visual_only = true
	z.caster = me
	add_child(z)
	check(me.cast("W", Vector3.ZERO) and me.is_charging(), "with one planted it waits for a hold, on cooldown or not")
	var cd: float = me.cooldowns.W
	var mana := me.mana
	me.server_charge_event({"e": "charge_start", "key": "W"})
	me.server_charge_event({"e": "charge_end", "key": "W", "fired": true})
	check(not me.is_charging() and me.cooldowns.W == cd and me.mana == mana, "a full hold spends nothing on the client either")
	z.free()
	me.net.free()
	me.free()


class StubNet extends DedicatedServer:
	func send_cast(_key: String, _p: Vector3, _shift_request := 0, _charge_request := 0) -> void: pass
	func send_release_charge(_key: String, _p: Vector3) -> void: pass
	func round_trip_ms() -> float: return 40.0


func test_bot() -> void:
	ranks(4)
	c.level = 12
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	fresh(FAR, Vector3(5.5, 0, 0))
	ai.enemy = foe
	check(ai._enemy_valid() and c.kit.bot(ai, 1.0) and c.carry != null, "a healthy bot burrows at an enemy 5.5 m away")
	fresh(FAR, Vector3(3.5, 0, 0))
	c.kit.bot(ai, 1.0)
	check(zones("charge").size() == 1, "closer in it plants a charge first")
	run(0.1)
	c.kit.bot(ai, 1.0)
	check(c.carry != null, "and then burrows")
	fresh(FAR, Vector3(1.5, 0, 0))
	c.cooldowns.Q = 9.0
	c.kit.bot(ai, 1.0)
	c.cooldowns.W = 0.0
	run(0.1)
	c.kit.bot(ai, 1.0)
	run(0.1)
	c.cooldowns.W = 5.0
	c.cooldowns.E = 9.0
	c.cooldowns.R = 9.0
	c.kit.bot(ai, 1.0)
	run(0.4)
	check(foe.is_stunned(), "it sets two charges off under the same enemy")
	fresh(FAR, Vector3(3, 0, 0))
	foe.hp = 500.0
	foe.velocity = Vector3(4, 0, 0)
	c.kit._bot_wall(ai)
	check(zones("wall").size() == 1 and zones("wall")[0].global_position.x > 3.5, "it walls off a hurt enemy who runs")
	fresh(Vector3(2, 0, 0), Vector3(4.6, 0, 0))
	ally.hp = 400.0
	foe.attack_target = ally
	c.kit._bot_wall(ai)
	check(zones("wall").size() == 1 and zones("wall")[0].global_position.x > 2.5 and zones("wall")[0].global_position.x < 4.6, "and stands one between a hurt ally and the chaser")
	foe.attack_target = null
	var third := voyager("ballast", Game.TEAM_BLUE, Vector3(-1, 0, 0))
	third.set_process(false)
	fresh(Vector3(1, 0, 0), Vector3(9, 0, 0))
	c.cooldowns.Q = 9.0
	check(c.kit._bot_drill(ai, 1.0) and c.carry != null, "with two allies beside it, it opens Core Drill")
	run(1.05)
	var mate := BotAI.new()
	mate.champ = ally
	add_child(mate)
	mate.set_physics_process(false)
	check(KitZone.bots(mate) and ally.carry != null, "an allied bot follows through the shaft")
	fresh(FAR, Vector3(5, 0, 0))
	c.kit._break_ore(c.global_position, 1)
	check(c.kit._bot_ore(ai) and c.move_target != null, "it steps onto ore in a fight")
	ai.free()
	mate.free()
	third.free()
