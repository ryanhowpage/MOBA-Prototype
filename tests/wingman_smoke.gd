extends Node3D
## Wingman: his passive, four abilities and eight talents, dying and being
## stunned in the middle of each, what bots do with him and what clients are
## sent.

const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var k: WingmanKit
var leader: Champion
var other: Champion
var foe: Champion
var foe2: Champion
var everyone := []
var told := []


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func voyager(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(-60 if team == Game.TEAM_BLUE else 60, 0, 0)
	u.set_process(false)
	u.set_physics_process(false)
	return u


## Runs the match for `seconds`: every Voyager, shot and zone.
func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		for u in everyone:
			u._simulate(STEP)
		for n in get_children():
			if n.is_queued_for_deletion():
				continue
			if n is Skillshot or n is Projectile or n is KitZone:
				n._process(STEP)
		t += STEP


func reset() -> void:
	Game.match_time += 20.0
	for n in get_children():
		if n is Skillshot or n is Projectile or n is KitZone:
			n.free()
	var spots := [Vector3.ZERO, Vector3(-3, 0, 0), Vector3(-3, 0, 5), Vector3(5, 0, 0), Vector3(5, 0, 5)]
	for i in everyone.size():
		var u: Champion = everyone[i]
		if not u.alive:
			u.revive_at(spots[i], 1.0, 0.0, 0.0)
		if u.carry != null:
			u.carry.finish("test")
		u.cleanse(0.0)
		u.cc_immune_time = 0.0
		u.stun_time = 0.0
		u.root_until = 0.0
		u.knocked = false
		u.stop()
		u.cancel_dash()
		u.global_position = spots[i]
		u._last_pos = spots[i]
		u.rotation.y = 0.0
		u.max_hp = 5000.0
		u.hp = 5000.0
		u.shield = 0.0
		u.armor = 0.0
		u.energy_resist = 0.0
		u.crit_chance = 0.0
		u.hp_regen = 0.0
		u.damage_cut_time = 0.0
		u.damage_cut = 0.0
		u.targetable = true
		u.max_mana = 1000.0
		u.mana = 1000.0
		u._hastes.clear()
		u._refresh_haste()
		u.remove_meta(WingmanKit.COVERED)
	c.talent_picks.clear()
	c._recast_until.clear()
	k.marks.clear()
	k.escorts.clear()
	k._shots.clear()
	k._bursts.clear()
	k._cover_at = 0.0
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
		c.cooldowns[key] = 0.0


func pick(level: int, index: int) -> void:
	c.talent_picks[level] = index
	for key in c.ability_order:
		c._refresh_ability(key)


func told_of(what: String) -> int:
	return told.filter(func(n): return n == what).size()


func _heard(kind: String, _unit, _pos, info) -> void:
	if kind == "kit":
		told.append(info.name)


func lost(u: Champion, act: Callable) -> float:
	var before := u.hp
	act.call()
	return before - u.hp


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	Game.fx.connect(_heard)
	c = voyager("wingman", Game.TEAM_BLUE)
	leader = voyager("photon", Game.TEAM_BLUE)
	other = voyager("rivet", Game.TEAM_BLUE)
	foe = voyager("glass", Game.TEAM_RED)
	foe2 = voyager("rivet", Game.TEAM_RED)
	everyone = [c, leader, other, foe, foe2]
	k = c.kit
	check(k is WingmanKit, "Wingman runs his own kit")
	test_cover_fire()
	test_marker_burst()
	test_foil_cloud()
	test_form_up()
	test_breaking_off()
	test_scramble()
	test_talents()
	test_death()
	test_bots()
	test_reach_ring()
	# Last: a ClientWorld empties Game.units when it starts.
	test_online()
	test_text()
	print("Wingman smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_cover_fire() -> void:
	reset()
	leader.take_damage(50.0, foe)
	check(k._shots.size() == 1, "Cover Fire answers a hit on an ally near him")
	var hurt := lost(foe, run.bind(0.3))
	check(is_equal_approx(hurt, k.pnum("damage") + 0.2 * c.ability_power), "for its damage (%.1f)" % hurt)
	leader.take_damage(50.0, foe2)
	check(k._shots.is_empty(), "not again before it is ready")
	run(1.3)
	leader.take_damage(50.0, foe2)
	check(k._shots.size() == 1, "and again after 1.5 s")
	reset()
	leader.global_position = Vector3(-7, 0, 0)
	leader.take_damage(50.0, foe)
	check(k._shots.is_empty(), "an ally more than 5 m away is not covered")
	reset()
	foe.global_position = Vector3(9, 0, 0)
	leader.take_damage(50.0, foe)
	check(k._shots.is_empty(), "nor is an enemy more than 7 m away hit")
	reset()
	c.take_damage(50.0, foe)
	check(k._shots.is_empty(), "he does not answer hits on himself")
	c.apply_stun(1.0)
	leader.take_damage(50.0, foe)
	check(k._shots.is_empty(), "nor while stunned")
	reset()
	leader.take_damage(50.0, foe)
	foe.die(leader)
	run(0.3)
	check(k._shots.is_empty(), "a shot at someone who just died goes nowhere")


func test_marker_burst() -> void:
	reset()
	check(c.cast("Q", foe.global_position), "Marker Burst casts")
	var hurt := lost(foe, run.bind(0.5))
	check(is_equal_approx(hurt, 60.0 + 0.45 * c.ability_power), "hits for %.1f" % hurt)
	check(k.marks.has(foe) and not k.marks.has(foe2), "and marks who it hit")
	told.clear()
	leader.attack_damage = 100.0
	leader.projectile_speed = 0.0
	# Close up, where Photon's Focal Length adds nothing.
	leader.global_position = foe.global_position - Vector3(1.5, 0, 0)
	hurt = lost(foe, func(): leader._release_attack(foe))
	check(is_equal_approx(hurt, 130.0 + 0.2 * c.ability_power), "the next ally's attack deals 30 more (%.1f)" % hurt)
	check(not k.marks.has(foe) and told_of("paid") == 1, "once")
	check(leader._hastes.size() > 0, "and the ally speeds up")
	hurt = lost(foe, func(): leader._release_attack(foe))
	check(is_equal_approx(hurt, 100.0), "the attack after it is a plain one")
	k.ability_hit(foe)
	check(k.marks.is_empty(), "nothing but the burst marks (%s)" % [k._bursts])
	reset()
	c.cast("Q", foe.global_position)
	run(3.6)
	check(k.marks.is_empty(), "a mark runs out after 3 s")
	reset()
	c.cast("Q", foe.global_position)
	run(0.5)
	c._release_attack(foe)
	run(0.5)
	check(k.marks.has(foe), "his own attacks don't use the mark")


func test_foil_cloud() -> void:
	reset()
	check(c.cast("W", leader.global_position), "Foil Cloud casts")
	var clouds := KitZone.active.filter(func(z): return z is WingmanKit.FoilCloud and not z.is_queued_for_deletion())
	check(clouds.size() == 1 and clouds[0].host == leader, "on the ally at the cursor")
	told.clear()
	check(is_zero_approx(lost(leader, _attack.bind(foe, leader))) and told_of("miss") == 1, "an attack from 8 m away misses")
	foe.global_position = Vector3(-3, 0, 2)
	check(lost(leader, _attack.bind(foe, leader)) > 0.0, "one from 2 m away hits")
	foe.global_position = Vector3(5, 0, 0)
	check(lost(leader, func(): leader.take_damage_as(foe.abilities.Q, 40.0, foe, Unit.DMG_ENERGY)) > 0.0, "abilities hit")
	leader.global_position = Vector3(-6, 0, -4)
	run(STEP)
	check(Game.flat_dist(clouds[0].global_position, leader.global_position) < 0.1, "the cloud moves with the ally")
	check(is_zero_approx(lost(leader, _attack.bind(foe, leader))), "and still works there")
	var tower := Tower.new()
	tower.configure(Game.TEAM_RED)
	add_child(tower)
	tower.set_process(false)
	tower.global_position = Vector3(2, 0, -4)
	check(not KitZone.attack_lost(tower, leader), "towers don't miss")
	tower.free()
	run(1.2)
	check(lost(leader, _attack.bind(foe, leader)) > 0.0, "it is over after 1 s")
	reset()
	c.cast("W", c.global_position)
	check(KitZone.attack_lost(foe, c), "he can drop it on himself")
	c.apply_stun(1.0)
	run(0.1)
	check(KitZone.attack_lost(foe, c), "a stun does not end the cloud")
	c.die(foe)
	run(0.1)
	check(not KitZone.active.any(func(z): return z is WingmanKit.FoilCloud and not z.is_queued_for_deletion()), "a cloud on a dead Voyager ends")


## A basic attack from start to landing.
func _attack(by: Champion, at: Champion) -> void:
	by._release_attack(at)
	run(1.0 if by.projectile_speed > 0.0 else 0.0)


func test_form_up() -> void:
	reset()
	leader.global_position = Vector3(-6, 0, 0)
	told.clear()
	check(c.cast("E", leader.global_position) and k.on_wing(), "Form Up starts")
	run(0.1)
	check(c.global_position.x < -0.5 and c.global_position.x > -5.0, "he flies there, he does not blink (%.1f)" % c.global_position.x)
	check(leader.shield <= 0.0, "no shield before he arrives")
	run(0.4)
	check(told_of("e_land") == 1 and leader.shield > 69.0, "the ally is shielded when he arrives (%.0f)" % leader.shield)
	var seat := WingmanKit.SEAT
	check(Game.flat_dist(c.global_position, leader.global_position + seat) < 0.1, "he sits at the ally's shoulder")
	leader.global_position += Vector3(4, 0, 3)
	run(STEP)
	check(Game.flat_dist(c.global_position, leader.global_position + seat) < 0.1, "he goes along with a blink")
	leader.rotation.y = PI / 2.0
	run(STEP)
	check(Game.flat_dist(c.global_position, leader.global_position + seat) < 0.4, "a turn does not throw him around")
	run(1.0)
	check(Game.flat_dist(c.global_position, leader.global_position + seat.rotated(Vector3.UP, PI / 2.0)) < 0.1, "he swings round to the ally's new side")
	check(c.targetable and c.can_cast("Q") and c.can_cast("W"), "he can be hit, and can cast")
	foe.global_position = c.global_position + Vector3(3, 0, 0)
	c.projectile_speed = 0.0
	c.attack_target = foe
	check(lost(foe, run.bind(1.8)) > 0.0, "he attacks from the wing")
	c.projectile_speed = c.data.projectile_speed
	run(1.6)
	check(not k.on_wing(), "he leaves when the time is up")
	reset()
	other.global_position = Vector3(-20, 0, 0)
	leader.global_position = Vector3(-12, 0, 0)
	var mana := c.mana
	check(not c.cast("E", leader.global_position) and c.mana == mana and c.cooldowns["E"] <= 0.0, "with nobody in reach nothing is spent")
	reset()
	var second := voyager("wingman", Game.TEAM_BLUE)
	second.global_position = Vector3(-4, 0, 1)
	second.ranks["E"] = 1
	second._refresh_ability("E")
	second.mana = 500.0
	other.global_position = Vector3(30, 0, 0)
	c.cast("E", leader.global_position)
	check(second.kit._wing_for(second.abilities.E, leader.global_position) == null, "a wing holds one Wingman")
	second.free()


func test_breaking_off() -> void:
	var ways := {
		"a stun": func(): c.apply_stun(0.5),
		"a root": func(): c.apply_root(0.5),
		"a knock-up": func(): c.apply_knockup(0.5),
		"a long teleport": func(): leader.global_position += Vector3(13, 0, 0),
		"the ally's fountain": func(): leader.global_position = leader.spawn_point + Vector3(Champion.FOUNTAIN_RADIUS - 1.0, 0, 0),
		"the ally's death": func(): leader.die(foe),
		"his own death": func(): c.die(foe),
	}
	for on_the_way in [true, false]:
		for what in ways:
			reset()
			if what == "the ally's fountain":
				# Close enough that it isn't a long jump as well.
				for u in [c, leader]:
					u.global_position += leader.spawn_point + Vector3(Champion.FOUNTAIN_RADIUS + 5.0, 0, 0)
			c.cast("E", leader.global_position)
			run(0.05 if on_the_way else 0.6)
			check(k.on_wing(), "on the wing before %s" % what)
			ways[what].call()
			run(STEP * 2)
			check(not k.on_wing() and not c._recast_until.has("E"), "%s breaks Form Up%s" % [what, " on the way in" if on_the_way else ""])
	reset()
	c.cast("E", leader.global_position)
	run(0.2)
	c.cast("E", Vector3.ZERO)
	check(k.on_wing(), "a nervous second tap does nothing")
	run(0.4)
	c.cast("E", Vector3.ZERO)
	check(not k.on_wing(), "a second press breaks off")
	check(c.cooldowns["E"] > 0.0, "and the cooldown runs")


func test_scramble() -> void:
	reset()
	other.global_position = Vector3(-3, 0, 14)
	check(c.cast("R", Vector3.ZERO), "Scramble casts")
	check(k.escorts.has(leader) and not k.escorts.has(other) and not k.escorts.has(c), "every ally within 10 m gets a fighter")
	check(leader.shield > 119.0, "and a shield (%.0f)" % leader.shield)
	c.global_position = Vector3(-30, 0, 0)
	foe.global_position = Vector3(3, 0, 0)
	leader.take_damage(200.0, foe)
	check(k._shots.size() == 1, "the fighter fires Cover Fire far from Wingman")
	check(is_equal_approx(lost(foe, run.bind(0.3)), k.pnum("damage") + 0.2 * c.ability_power), "for the same damage")
	reset()
	foe.global_position = Vector3(2, 0, 2)
	c.cast("R", Vector3.ZERO)
	leader.take_damage(200.0, foe)
	other.take_damage(200.0, foe)
	check(k._shots.size() == 1, "an enemy is hit by one shot at a time, however many fighters")
	run(0.55)
	other.take_damage(200.0, foe)
	check(k._shots.size() == 1, "and by the next one half a second later")
	run(5.6)
	check(k.escorts.is_empty(), "the fighters leave after 6 s")
	reset()
	leader.global_position = Vector3(-15, 0, 0)
	other.global_position = Vector3(-15, 0, 5)
	check(not c.cast("R", Vector3.ZERO) and c.cooldowns["R"] <= 0.0, "with no ally in reach nothing is spent")


func test_talents() -> void:
	reset()
	pick(10, 0)
	check(is_equal_approx(c.abilities.Q.cast_range, 11.0), "Long Burst: Marker Burst reaches 11 m")
	foe.global_position = Vector3(10.5, 0, 0)
	c.cast("Q", foe.global_position)
	check(lost(foe, run.bind(0.7)) > 0.0, "and hits there")
	reset()
	pick(10, 1)
	leader.take_damage(10.0, foe)
	run(1.12)
	leader.take_damage(10.0, foe)
	check(k._shots.size() == 1, "Itchy Trigger: Cover Fire is back after 1.1 s")
	reset()
	pick(15, 0)
	c.cast("W", leader.global_position)
	run(1.4)
	check(KitZone.attack_lost(foe, leader), "Thick Foil: the cloud lasts 1.5 s")
	run(0.2)
	check(not KitZone.attack_lost(foe, leader), "and no longer")
	reset()
	pick(15, 1)
	c.cast("E", leader.global_position)
	run(3.0)
	check(is_equal_approx(lost(leader, func(): leader.take_damage(100.0, foe)), 90.0), "Wing To Wing: the ally takes 10% less damage")
	c.cast("E", Vector3.ZERO)
	run(0.3)
	check(is_equal_approx(lost(leader, func(): leader.take_damage(100.0, foe)), 100.0), "until he leaves")
	reset()
	leader.apply_damage_cut(0.3, 1.0)
	pick(15, 1)
	c.cast("E", leader.global_position)
	run(1.1)
	check(leader.damage_cut <= 0.11 or leader.damage_cut_time <= 0.0, "a stronger cut from elsewhere is not stretched")
	reset()
	pick(20, 0)
	leader.global_position = Vector3(-10.5, 0, 0)
	other.global_position = Vector3(30, 0, 0)
	check(c.cast("E", leader.global_position), "Quick Join: Form Up reaches 11 m")
	reset()
	pick(20, 1)
	var speed := leader.current_move_speed()
	c.cast("E", leader.global_position)
	run(0.6)
	var now := leader.current_move_speed()
	check(is_equal_approx(now, speed * 1.12), "Fuel Share: the ally is 12% faster")
	c.cast("E", Vector3.ZERO)
	run(0.3)
	check(leader._hastes.is_empty(), "until he leaves")
	reset()
	pick(25, 0)
	other.global_position = Vector3(0, 0, 14)
	c.cast("R", Vector3.ZERO)
	check(k.escorts.has(other), "Full Squadron: Scramble reaches 15 m")
	reset()
	pick(25, 1)
	leader.global_position = Vector3(-3, 0, 0)
	c.global_position = Vector3(-3, 0, -4)
	c.cast("R", Vector3.ZERO)
	told.clear()
	for shot in 2:
		var before := leader.hp + leader.shield
		var s := Skillshot.new()
		s.setup(foe, Vector3(-1, 0, 0), 300.0, 20.0, 12.0, 0.6, foe.abilities.Q)
		add_child(s)
		s.global_position = foe.global_position + Vector3(0, 1, 0)
		run(0.8)
		var hurt := before - leader.hp - leader.shield
		check(hurt < 1.0 if shot == 0 else hurt > 100.0, "Ace Pilots: %s skillshot %s (%.0f)" % [["the first", "the second"][shot], ["is blocked", "hits"][shot], hurt])
	check(told_of("block") == 1, "one block per fighter")


func test_death() -> void:
	for key in ["Q", "W", "E", "R"]:
		reset()
		c.cast(key, foe.global_position if key == "Q" else leader.global_position)
		leader.take_damage(10.0, foe)
		c.die(foe)
		run(1.0)
		check(k.escorts.is_empty() and k._shots.is_empty() and c.carry == null, "dying during %s leaves nothing running" % key)
		reset()
		c.cast(key, foe.global_position if key == "Q" else leader.global_position)
		c.apply_stun(1.0)
		run(0.5)
		check(c.carry == null, "a stun during %s is safe" % key)
	reset()
	c.cast("Q", foe.global_position)
	run(0.5)
	c.die(foe)
	leader.projectile_speed = 0.0
	leader._release_attack(foe)
	check(k.marks.is_empty(), "his marks go with him")


func test_bots() -> void:
	reset()
	var ai := BotAI.new()
	add_child(ai)
	ai.set_process(false)
	ai.champ = c
	ai.enemy = foe
	c.mana = 1000.0
	foe.global_position = Vector3(20, 0, 0)
	foe2.global_position = Vector3(20, 0, 5)
	check(k.bot(ai, 1.0) and k.on_wing() and c.carry.host == leader, "a bot joins the allied Mage, not the Fighter")
	run(0.6)
	c.hp = 500.0
	foe.global_position = c.global_position + Vector3(2, 0, 0)
	check(k.bot_urgent(ai) and not k.on_wing(), "badly hurt with an enemy close, it breaks off")
	reset()
	for u in [foe, foe2]:
		u.projectile_speed = 20.0
		u.attack_target = leader
	c.cooldowns["R"] = 50.0
	check(k.bot(ai, 1.0) and c.cooldowns["W"] > 0.0, "it covers an ally two ranged enemies shoot at")
	foe2.projectile_speed = foe2.data.projectile_speed
	reset()
	check(k.bot(ai, 1.0) and c.cooldowns["R"] > 0.0, "it scrambles when three of them meet two enemies")
	reset()
	for key in ["W", "E", "R"]:
		c.cooldowns[key] = 50.0
	check(k.bot(ai, 1.0) and c.cooldowns["Q"] > 0.0, "it fires Marker Burst at its target")
	ai.free()


func test_online() -> void:
	reset()
	var server := DedicatedServer.new()
	pick(25, 1)
	c.cast("Q", foe.global_position)
	run(0.5)
	c.cast("R", Vector3.ZERO)
	c.cast("W", leader.global_position)
	c.cast("E", leader.global_position)
	run(0.1)
	var units := {}
	for i in everyone.size():
		var u: Champion = everyone[i]
		u.set_meta("net_id", i + 1)
		var copy := voyager(u.data.id(), u.team)
		copy.puppet = true
		copy.global_position = u.global_position
		units[i + 1] = copy
	var sent: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(c.team)))
	check(not c.kit.public_state(foe.team, server._id_of).is_empty(), "enemies who see them are told too")
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	client._apply_kits(sent)
	var copy_kit: WingmanKit = units[1].kit
	check(copy_kit.marks.has(units[4]), "marks reach clients")
	check(copy_kit.escorts.size() == 2 and copy_kit.escorts[units[2]].blocks == 1, "fighters reach clients")
	check(copy_kit.on_wing() and units[1].carry.host == units[2], "Form Up reaches clients")
	var clouds := KitZone.active.filter(func(z): return z.visual_only and z is WingmanKit.FoilCloud and not z.is_queued_for_deletion())
	check(clouds.size() == 1 and clouds[0].host == units[2], "the cloud reaches clients")
	client._apply_kits({})
	check(copy_kit.marks.is_empty() and copy_kit.escorts.is_empty() and not copy_kit.on_wing() and clouds[0].is_queued_for_deletion(), "and everything clears")
	client.free()
	server.free()
	for u in units.values():
		u.free()


## Shows him for half a second and returns how bright Cover Fire's ring is.
func ring_light() -> float:
	for i in 30:
		k.present(STEP)
	return k.reach_ring.get_meta(&"lit") if is_instance_valid(k.reach_ring) and k.reach_ring.visible else 0.0


func test_reach_ring() -> void:
	reset()
	AbilityFx.force = true
	check(ring_light() == 0.0, "only the player flying him sees Cover Fire's reach")
	Game.player = c
	check(ring_light() == 1.0, "a ring shows it with an ally near")
	# What a client is told: no more than the shot itself.
	var root := Node3D.new()
	add_child(root)
	root.global_position = foe.global_position
	FxKit.script_for(FxCatalog.recipe("passive:wingman", "", c)).moment("passive", {"px": 0.0, "pz": 0.0, "n": 1}, c, foe, root, {})
	check(ring_light() == 1.0, "a fighter's shot leaves it bright")
	FxKit.script_for(FxCatalog.recipe("passive:wingman", "", c)).moment("passive", {"px": 0.0, "pz": 0.0, "n": 0}, c, foe, root, {})
	check(is_equal_approx(ring_light(), 0.3), "it dims once he has fired")
	Game.match_time += k.pnum("every")
	check(ring_light() == 1.0, "and lights up when the next shot is ready")
	leader.global_position = Vector3(-30, 0, 0)
	other.global_position = Vector3(-30, 0, 5)
	check(ring_light() == 0.0, "no ring with nobody to cover")
	reset()
	check(ring_light() == 1.0, "it comes back with them")
	c.die(foe)
	check(ring_light() == 0.0, "no ring while he is dead")
	root.free()
	SkinKit.painting = null
	Game.player = null
	AbilityFx.force = false


func test_text() -> void:
	reset()
	for key in c.ability_order:
		var text := VoyagerKit.text_of(c.data.abilities.filter(func(a): return a.key == key)[0])
		check(not "{" in text and text.length() > 40, "%s: %s" % [key, text])
	var text := VoyagerKit.passive_text_of(c.data.passive)
	check(not "{" in text, "passive: " + text)
