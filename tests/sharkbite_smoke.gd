extends Node3D

var c: Champion
var foe: Champion
var second: Champion
var failures := 0

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func voyager(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	for key in u.ability_order:
		u.ranks[key] = 1
		u._refresh_ability(key)
	return u

func shoot(a: AbilityData, point: Vector3) -> void:
	c.shark.cast(c, a, point)
	for child in get_children():
		if child is Skillshot and not child.is_queued_for_deletion():
			child._process(1)

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("sharkbite", Game.TEAM_BLUE)
	var rider := ChampionModel.create(c.data, Color.BLUE)
	add_child(rider)
	rider.set("_form", 1.0)
	rider.on_death()
	rider.on_revive()
	check(rider.hips.position.y < rider.hip_height + 0.1, "revive poses Sharkbite on foot immediately")
	rider.free()
	foe = voyager("glass", Game.TEAM_RED)
	second = voyager("glass", Game.TEAM_RED)
	second.position = Vector3.RIGHT * 20
	foe.position = Vector3.RIGHT * 3
	foe.max_hp = 5000
	foe.hp = 5000
	foe.energy_resist = 0
	var k := c.shark
	c.mana = 100
	check(c.mana == 0 and c.max_mana == 100, "mana restoration cannot fill the starting bar")
	for key in c.abilities:
		check(c.abilities[key].mana_cost == 0 and c.inactive_abilities[key].mana_cost == 0, key + " is free in both forms")
	k.attack_landed(c, foe)
	k.gain(c, "attack_other")
	k.gain(c, "ability_other")
	check(c.mana == 20, "Voyager attack, other attack and other ability grant 9, 5 and 6")
	k.combat(c, foe)
	k.tick(c, 1)
	check(c.mana == 20, "Voyager combat postpones drain")
	Game.match_time += 9
	k.tick(c, 1)
	check(c.mana == 17.5, "bar drains 2.5 per second after eight seconds")
	var creep := voyager("glass", Game.TEAM_RED)
	creep.is_champion = false
	k.combat(c, creep)
	Game.match_time += 7
	k.tick(c, 1)
	check(c.mana == 17.5 and k.combat_at > 0.0, "fighting a non-Voyager also holds off the drain")
	var tower_at := k.combat_at
	Game.match_time += 1
	var post := voyager("glass", Game.TEAM_RED)
	post.is_champion = false
	post.is_structure = true
	k.combat(c, post)
	check(k.combat_at == tower_at, "hitting a structure does not hold off the drain")
	post.free()
	creep.free()
	StackMarks.consume(c, foe)
	var plain := c.outgoing_damage_mult(foe)
	k.mark(c, foe, 3)
	check(is_equal_approx(c.outgoing_damage_mult(foe), plain * 1.15), "three Bite Marks add 15 percent damage on foot")
	StackMarks.consume(c, foe)
	c.talent_picks[15] = 0
	k.gain(c, "ability_voyager")
	check(is_equal_approx(c.mana, 40.0), "Hungry increases an 18-bar hit to 22.5")
	c.talent_picks.clear()
	k.bar = 0
	var dome := ShelterDome.new()
	dome.configure(foe.team, 0.5, 500.0, 4.0)
	add_child(dome)
	dome.position = Vector3.RIGHT * 1.5
	shoot(c.abilities.Q, foe.position)
	check(k.stuck == foe and dome.hp == dome.max_hp, "Javelin sweeps through a Shelter Dome to the Voyager behind it")
	dome.free()
	check(c.mana == 18 and StackMarks.count(c, foe) == 1 and k.stuck == foe, "Q hits and sticks to the first Voyager")
	check(c.cast("Q", foe.position), "Q recasts during the stick window")
	c._tick_dash(1)
	check(StackMarks.count(c, foe) == 2, "reaching an impaled Voyager applies a second mark")
	c.position = Vector3.ZERO
	shoot(c.abilities.Q, Vector3.FORWARD * 12)
	check(k.stuck == null and is_equal_approx(k.stick_point.length(), 9), "missed javelin sticks at nine meters")
	c.cast("Q", Vector3.ZERO)
	c._tick_dash(1)
	check(c.position.is_equal_approx(Vector3.FORWARD * 9), "ground recast dashes to the stick point")
	c.position = Vector3.ZERO
	c.talent_picks[10] = 0
	c._refresh_ability("Q")
	StackMarks.consume(c, foe)
	shoot(c.abilities.Q, foe.position)
	check(StackMarks.count(c, foe) == 2, "Barbed Javelin applies two marks on the throw")
	k.cast(c, c.abilities.W, foe.position)
	check(c.stealthed and c.reveal_radius == 2 and k.lunge_left == 4, "Circling camouflages and primes a lunge")
	k.attack_landed(c, foe)
	c._tick_dash(1)
	check(StackMarks.count(c, foe) == 3 and k.lunge_left == 0, "Circling lunges once and marks cap at three")
	Game.match_time += 8.1
	check(StackMarks.count(c, foe) == 0, "marks expire after eight seconds")
	c.position = Vector3.ZERO
	foe.position = Vector3.RIGHT * 4.5
	second.position = Vector3.RIGHT * 7
	k.bar = 0
	k.cast(c, c.abilities.E, foe.position)
	c._tick_dash(1)
	c._tick_dash(1)
	check(is_equal_approx(c.position.x, 7) and k.bar == 18 and StackMarks.count(c, second) == 1, "Fin Hop bounces once and grants bar only once")
	c.position = Vector3.ZERO
	shoot(c.abilities.R, foe.position)
	check(k.bar == 58 and foe.is_revealed_to(c.team) and StackMarks.count(c, foe) == 3, "Blood Trail grants 40 bar, reveals, and applies three marks")
	c.move_target = foe.position
	check(k.move_mult(c) >= 1.3, "Blood Trail speeds movement toward its target")
	k.bar = 99
	k.gain(c, "attack_other")
	foe.position = Vector3.RIGHT
	c.hp = c.max_hp / 2
	var hp_before := c.max_hp
	var victim_hp := foe.hp
	c.cooldowns.R = 80
	c.cooldowns.Q = 5
	check(c.cast("W", foe.position), "valid cast at full bar surfaces immediately")
	check(c.shark_form == "jarvis" and c.shield > 0 and c.abilities.W.kind == "thrash", "the triggering cast fires the Jarvis variant")
	check(c.max_hp == hp_before + 180 and is_equal_approx(c.hp / c.max_hp, 0.59), "surface preserves HP fraction and three marks heal 9 percent")
	check(foe.hp < victim_hp and foe.slow_time > 0 and foe.stun_time > 0 and StackMarks.count(c, foe) == 0, "surface slows and Thrash consumes marks and stuns")
	check(is_equal_approx(c.attack_range, 1.8) and c.armor == c.data.armor + 12 and c.energy_resist == c.data.energy_resist + 12, "Jarvis range and both resists")
	check(c.cooldowns.Q == 5 and c.cooldowns.R == 0 and c.inactive_cooldowns.R == 80, "Q cooldown shared and R independent")
	k.tick(c, 6)
	k.gain(c, "ability_voyager")
	check(k.bar == 50, "ride bar declines linearly and cannot be refilled by a hit")
	var minion := voyager("glass", Game.TEAM_RED)
	minion.is_champion = false
	c._on_damage_dealt(minion, 10.0)
	check(k.bar == 50, "a hit on a non-Voyager does not reset the ride")
	minion.free()
	c._on_damage_dealt(foe, 10.0)
	check(is_equal_approx(k.ride_left, c.passive_value("duration")) and k.bar == 100, "a hit on a Voyager while riding resets the ride to full")
	k.tick(c, 6)
	k.cast(c, c.abilities.E, Vector3.RIGHT)
	check(c.in_stasis(), "Deep Dive goes untargetable")
	k.tick(c, 0.5)
	c._tick_status(0.5)
	check(c.position.is_equal_approx(Vector3.RIGHT) and foe.airborne_until > Game.match_time, "Deep Dive surfaces and knocks up")
	k.mark(c, foe, 3)
	foe.hp = foe.max_hp * 0.19
	c.cooldowns.R = 90
	k.cast(c, c.abilities.R, foe.position)
	k.tick(c, 0.75)
	check(not foe.alive and c.cooldowns.R == 45 and k.ride_left > 8, "Last Bite executes after the hold, extends the ride, and refunds half cooldown")
	var bite := c.abilities.R.duplicate() as AbilityData
	bite.takedown_extension = 3.0
	bite.refund_on_kill = 0.25
	var text := AbilityText.effect(bite, 1, false, bite)
	check("by 3 s" in text and "refunds 25%" in text, "Last Bite describes the configured takedown rewards")
	k.tick(c, 12)
	k.gain(c, "attack_voyager")
	check(c.shark_form == "sharkbite" and k.spent_left == 12 and k.bar == 0, "dismount applies Spent and blocks gains")
	k.tick(c, 12)
	k.gain_amount(c, 100)
	k.tick(c, 4)
	check(c.shark_form == "jarvis", "four seconds at full bar transforms automatically")
	k.reset(c)
	check(k.bar == 0 and k.spent_left == 0 and c.shark_form == "sharkbite", "death reset clears the ride and Spent")
	test_talents_and_cash()
	test_wall_and_sync()
	test_resource_items()
	test_chomp_and_invalid_cast()
	var surfacer := voyager("sharkbite", Game.TEAM_BLUE)
	var parrier := voyager("glass", Game.TEAM_RED)
	surfacer.position = Vector3(12, 0, 12)
	parrier.position = surfacer.position + Vector3.RIGHT
	parrier.parry_time = 1.0
	parrier.parry_stun = 0.5
	surfacer.shark.gain_amount(surfacer, 100)
	check(surfacer.cast("Q", parrier.position) and surfacer.is_stunned() and not surfacer.dashing and surfacer.cooldowns.Q == 0, "parrying the surface stops Chomp before it spends cooldown")
	surfacer.stun_time = 0
	parrier.parry_time = 1.0
	surfacer.shark.cast(surfacer, surfacer.abilities.E, parrier.position)
	var delay: float = surfacer.abilities.E.delay
	surfacer.shark.tick(surfacer, delay)
	check(surfacer.in_stasis() and parrier.parry_time > 0, "Deep Dive waits for stasis to end")
	surfacer._tick_status(delay)
	check(not surfacer.in_stasis() and surfacer.is_stunned() and parrier.parry_time == 0, "Parry stuns Sharkbite on the surfacing frame")
	var mirror := voyager("albedo", Game.TEAM_RED)
	mirror.position = parrier.position
	surfacer.stun_time = 0
	surfacer.shield = 0
	var dive_hp := surfacer.hp
	surfacer.shark.cast(surfacer, surfacer.abilities.E, mirror.position)
	surfacer.shark.tick(surfacer, delay)
	surfacer._tick_status(delay)
	check(surfacer.hp < dive_hp, "Albedo reflects Deep Dive damage back to Sharkbite")
	mirror.free()
	surfacer.free()
	parrier.free()
	test_parry_fog_and_freed_pull()
	test_nightfall_shard()
	test_parried_cash_and_stasis_pull()
	test_parried_foot_abilities()
	print("Sharkbite smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))

func test_parried_cash_and_stasis_pull() -> void:
	var owner := voyager("sharkbite", Game.TEAM_BLUE)
	var target := voyager("glass", Game.TEAM_RED)
	target.position = owner.position + Vector3.RIGHT * 3
	owner.shark.mark(owner, target, 1)
	owner.shark.stick(owner, target, target.position, 3.0)
	check(owner.cast("Q", target.position), "recast starts before stasis")
	target.enter_stasis(2)
	owner._tick_dash(1)
	check(StackMarks.count(owner, target) == 1, "recast cannot mark an untargetable Voyager")
	target.stasis_time = 0
	target.targetable = true
	owner.shark.form(owner, "jarvis")
	owner.hp = owner.max_hp * 0.5
	for key in ["Q", "W", "E"]:
		var hp_before := owner.hp
		var target_before := target.hp
		target.parry_time = 1.0
		target.parry_stun = 0.5
		owner.stun_time = 0.0
		owner.shark.cash_hit(owner, target, owner.abilities[key])
		check(target.parry_time == 0 and target.hp == target_before and owner.hp == hp_before and StackMarks.count(owner, target) == 1, "parried %s preserves the mark and gives no heal" % key)
		check(owner.stun_time > 0 and target.stun_time == 0 and target.slow_time == 0 and target.airborne_until <= Game.match_time, "parried %s only controls the attacker" % key)

func test_talents_and_cash() -> void:
	var k := c.shark
	c.level = 6
	c.talent_picks = {10: 1, 15: 1, 20: 1, 25: 1}
	c.recalculate_stats()
	for key in c.ability_order:
		c._refresh_ability(key)
	check(c.abilities.Q.cast_range == 11, "Light Javelin increases throw and pull range")
	var base := c.max_hp
	k.surface(c)
	check(c.max_hp == base + 280 and k.ride_left == 15, "level six adds 280 mounted HP and Big Lungs lasts 15 seconds")
	check(c.abilities.E.cast_range == 7 and c.abilities.E.stun_duration == 0.75, "Deep Water extends the dive and knock-up")
	k.tick(c, 9)
	second.position = c.position + Vector3.RIGHT
	second.energy_resist = 0
	second.hp = second.max_hp
	StackMarks.consume(c, second)
	for key in ["Q", "W", "E", "R"]:
		var a: AbilityData = c.abilities[key]
		second.hp = second.max_hp
		c.hp = c.max_hp * 0.3
		var before := c.hp
		var their_hp := second.hp
		k.mark(c, second, 1)
		k.cash_hit(c, second, a)
		check(is_equal_approx(c.hp, before + 0.03 * c.max_hp) and is_equal_approx(their_hp - second.hp, AbilityRunner.scaled_damage(c, a) + c.data.passive.amount_for(c)), key + " adds scaled mark damage and heals 3 percent")
	k.mark(c, second, 3)
	second.hp = 1
	k.finish_bite(c, second, c.abilities.R)
	check(k.ride_left == 15, "Endless Hunger refills the mounted timer")
	k.tick(c, 15)
	check(k.spent_left == 6, "Endless Hunger shortens Spent to six seconds")
	c.talent_picks = {20: 0, 25: 0}
	k.surface(c)
	var a: AbilityData = c.abilities.R
	check(is_equal_approx(a.execute_threshold, 0.16), "Blood Frenzy raises rank-one execute threshold by four points")
	check(AbilityText.describe(c.base_abilities.R.form_variant, c, 1).contains("[16]"), "Last Bite displays the talented execute threshold")
	c.ranks.R = 3
	c._refresh_ability("R")
	check(is_equal_approx(c.abilities.R.execute_threshold, 0.20), "rank-three Blood Frenzy starts at twenty percent")
	check(c.abilities.W.execute_stacks == 1 and c.abilities.W.stun_duration == 1, "Thrash Harder stuns with one mark for a second")
	k.reset(c)

func test_wall_and_sync() -> void:
	c.position = Vector3.ZERO
	c.cooldowns.Q = 0
	var wall := Construct.new()
	wall.kind = "fence"
	wall.team = Game.TEAM_RED
	wall.a = Vector3(3, 0, -5)
	wall.b = Vector3(3, 0, 5)
	wall._up = true
	Construct.barriers.append(wall)
	c.shark.stick(c, null, Vector3.RIGHT * 8, 4)
	c.cast("Q", Vector3.RIGHT * 8)
	c._tick_dash(1)
	check(is_equal_approx(c.position.x, 8), "javelin pull goes over an enemy wall")
	Construct.barriers.erase(wall)
	wall.free()
	var net := DedicatedServer.new()
	var client := ClientWorld.new()
	c.set_meta("net_id", 71)
	var replica := voyager("sharkbite", c.team)
	replica.puppet = true
	replica.set_meta("net_id", 72)
	client._units = {71: replica}
	var point := Vector3.RIGHT * 7
	c.shark.stick(c, null, point, 4)
	var state := net._sharkbite_state(-1)
	replica.set_meta("net_id", 71)
	client._apply_sharkbite(state)
	check(replica.shark.stick_point == point and replica._recast_until.Q == Game.match_time + 4, "client receives ground stick and recast deadline")
	c.shark.surface(c)
	replica.max_hp = c.max_hp
	replica.hp = c.hp
	replica.set_meta("net_id", 72)
	state = net._sharkbite_state(-1)
	replica.set_meta("net_id", 71)
	client._apply_sharkbite(state)
	check(replica.shark_form == "jarvis" and replica.abilities.R.kind == "last_bite" and replica.hp == c.hp and replica.max_hp == c.max_hp, "puppet receives Jarvis abilities without applying mounted HP twice")
	check(not replica._recast_until.has("Q"), "puppet drops stale javelin on form change")
	net.free()
	client.free()

func test_parried_foot_abilities() -> void:
	Game.reset()
	Game.world = self
	var owner := voyager("sharkbite", Game.TEAM_BLUE)
	var target := voyager("glass", Game.TEAM_RED)
	owner.position = Vector3.ZERO
	target.position = Vector3.RIGHT * 3
	for key in ["Q", "R", "E"]:
		target.parry_time = 1.0
		target.parry_stun = 0.5
		owner.stun_time = 0.0
		var hp_before := target.hp
		if key == "E":
			var ally := voyager("glass", Game.TEAM_BLUE)
			ally.position = target.position
			owner.shark.cast(owner, owner.abilities.E, target.position)
			check(owner.dashing, "Fin Hop starts before the parry")
			owner._tick_dash(1)
			check(not owner.dashing, "a parried Fin Hop cannot bounce off an overlapping ally while stunned")
		else:
			owner.shark.cast(owner, owner.abilities[key], target.position)
			for child in get_children():
				if child is Skillshot and child.caster == owner and not child.is_queued_for_deletion():
					child._process(1)
		check(target.parry_time == 0 and owner.is_stunned() and target.hp == hp_before, "%s triggers the parry" % key)
		check(StackMarks.count(owner, target) == 0 and owner.mana == 0, "parried %s grants no marks or bar" % key)
		check(owner.shark.stuck == null and not owner._recast_until.has("Q") and owner.shark.quarry == null, "parried %s cannot attach or track" % key)

func test_resource_items() -> void:
	var user := voyager("sharkbite", Game.TEAM_BLUE)
	var cell: ItemData = load("res://data/items/flux_battery.tres")
	user.shark.bar = 42
	user.shark.combat_at = Game.match_time
	user.inventory.add(cell)
	user.recalculate_stats()
	check(user.ability_power == cell.ability_power and user.max_mana == 100 and user.mana == 42, "mana equipment retains its NRG without changing the bar")
	var ampoule: ItemData = load("res://data/items/plasma_ampoule.tres")
	user.inventory.add(ampoule)
	check(not user.inventory.use_consumable(ampoule) and user.inventory.consumable_count(ampoule.id) == 1, "mana-only consumables keep their charge")
	user._simulate(0.1)
	check(user.mana == 42 and user.mana_regen == 0, "fountain and regeneration cannot restore Shark Bar")

func test_chomp_and_invalid_cast() -> void:
	var owner := voyager("sharkbite", Game.TEAM_BLUE)
	var front := voyager("glass", Game.TEAM_RED)
	var behind := voyager("glass", Game.TEAM_RED)
	var other := voyager("sharkbite", Game.TEAM_BLUE)
	owner.position = Vector3(-15, 0, 0)
	front.position = owner.position + Vector3.RIGHT * 15
	behind.position = front.position
	owner.shark.gain_amount(owner, 100)
	check(not owner.cast("R", front.position) and owner.shark_form == "sharkbite" and owner.mana == 100, "an out-of-range Last Bite cannot spend a full bar")
	front.position = owner.position + Vector3.RIGHT * 4.5
	behind.position = owner.position + Vector3.RIGHT * 1.5
	owner.shark.mark(owner, front, 2)
	other.shark.mark(other, front, 1)
	owner.hp = owner.max_hp * 0.5
	var before := front.hp
	check(owner.cast("Q", front.position), "at full bar Q casts Chomp")
	var rear_hp := behind.hp
	owner._tick_dash(1)
	check(is_equal_approx(owner.position.x, -12) and front.hp < before and behind.hp == rear_hp, "Chomp lunges three meters and bites only its forward cone")
	check(StackMarks.count(owner, front) == 0 and StackMarks.count(other, front) == 1, "cash-in consumes only this Sharkbite's marks")
	owner.die(front)
	check(owner.shark_form == "sharkbite" and owner.mana == 0 and owner.shark.spent_left == 0, "an actual death clears Jarvis form and Spent")

func test_parry_fog_and_freed_pull() -> void:
	var owner := voyager("sharkbite", Game.TEAM_BLUE)
	var target := voyager("glass", Game.TEAM_RED)
	owner.position = Vector3(0, 0, 30)
	target.position = owner.position + Vector3.RIGHT * 2
	owner.shark.lunge_left = 4
	var marks := StackMarks.count(owner, target)
	owner._on_attack_landed(target, 0.0)
	check(owner.mana == 0 and owner.shark.lunge_left == 4 and StackMarks.count(owner, target) == marks, "a parried swing feeds no bar, lunge or marks")
	var client := ClientWorld.new()
	var replica := voyager("sharkbite", owner.team)
	replica.puppet = true
	replica.set_meta("net_id", 81)
	client._units = {81: replica}
	replica.shark.stuck = target
	replica.shark.stick_point = Vector3.RIGHT
	replica._recast_until.Q = Game.match_time + 4
	client._apply_sharkbite({})
	check(replica.shark.stuck == null and not replica._recast_until.has("Q"), "client drops the javelin of a Sharkbite gone into fog")
	client.free()
	var bait := voyager("glass", Game.TEAM_RED)
	bait.position = owner.position + Vector3.RIGHT * 6
	owner.shark.stick(owner, bait, bait.position, 4)
	owner.cast("Q", bait.position)
	bait.free()
	owner._tick_dash(1)
	check(owner.shark.stuck == null or not is_instance_valid(owner.shark.stuck), "Q pull survives its target being freed mid-dash")

func test_nightfall_shard() -> void:
	var owner := voyager("sharkbite", Game.TEAM_BLUE)
	var target := voyager("glass", Game.TEAM_RED)
	owner.position = Vector3(0, 0, 12)
	target.position = owner.position + Vector3.RIGHT * 4
	target.max_hp = 5000
	target.hp = 5000
	owner.inventory.add(load("res://data/items/nightfall_shard.tres"))
	owner.recalculate_stats()
	c = owner
	shoot(owner.abilities.Q, target.position)
	var after_throw := target.hp
	check(owner.shark.stuck == target, "Nightfall test: the javelin sticks")
	owner.cast("Q", target.position)
	owner._tick_dash(1)
	check(target.hp < after_throw, "Nightfall Shard procs from the javelin throw then its recast")
	# A recast that reaches a target in stasis does not spend the shard.
	var other := voyager("glass", Game.TEAM_RED)
	other.position = owner.position + Vector3(4, 0, 4)
	owner.inventory._double_tap_cooldown = 0.0
	owner.inventory._tap_last.clear()
	owner.inventory._tap_last[other.get_instance_id()] = ["Q", Game.match_time]
	other.enter_stasis(2.0)
	owner.inventory.note_ability_hit(other, "Q2")
	check(owner.inventory._double_tap_cooldown == 0.0, "a recast onto a target in stasis keeps Nightfall Shard ready")
	Unit.pending_source = "attack"
	owner.inventory.note_ability_hit(target, "Q2")
	Unit.pending_source = null
