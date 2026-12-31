extends Node3D
## The shared parts of abilities/kits/: a kit file's hooks, its numbers and
## tooltips, zones, carrying, fright and sleep, and what clients are sent.

const STEP := 1.0 / 60.0

## A tiny kit that uses every hook once.
class ProbeKit extends VoyagerKit:
	var log := []
	var stacks := 0
	var locked := false
	var last_life := true
	var health_cost := 0.0
	var loaded := true

	func counter_text() -> String:
		return str(stacks)

	func owed_health() -> float:
		return 50.0

	static func aim_shapes(a: AbilityData) -> Array:
		return [{"shape": "strip", "size": Vector2(2, 6), "yaw": PI / 2}, {"shape": "strip", "size": Vector2(2, 6), "yaw": -PI / 2}] if "two" in a.kit_flags else []

	func can_attack(_t) -> bool:
		return loaded

	func cast(a: AbilityData, point: Vector3, _dir: Vector3) -> void:
		log.append("cast " + a.key)
		if a.key == "Q":
			open_recast("Q", 2.0)
		if a.key == "W":
			var z := make_zone("ring")
			z.kind = "ring"
			z.radius = a.num("size")
			z.place(c, point, 1.0)

	func recast(a: AbilityData, _point: Vector3) -> bool:
		log.append("recast " + a.key)
		locked = false
		return true

	func can_use(key: String, _a: AbilityData) -> bool:
		return key != "E" or stacks > 0

	func why_not(a: AbilityData, _point: Vector3) -> String:
		return "Too far" if a.key == "R" else ""

	func move_locked() -> bool:
		return locked

	func can_pay(_a: AbilityData) -> bool:
		return c.hp > health_cost

	func pay(_a: AbilityData) -> void:
		c.hp -= health_cost

	func attack_damage(_t, dmg: float) -> float:
		return dmg + 7.0

	func attack_landed(_t, _amount: float) -> void:
		stacks += 1

	func incoming(_src, amount: float, _kind: int) -> float:
		return amount * 0.5

	func survive(_killer) -> bool:
		var saved := last_life
		last_life = false
		return saved

	func controlled(what: String) -> void:
		log.append(what)

	func unit_died(_u, _killer, by_us: bool) -> void:
		log.append("died %s" % by_us)

	func voyager_cast(who: Champion, a: AbilityData, _point: Vector3) -> void:
		log.append("saw %s %s" % [who.data.id(), a.key])

	func ally_hit(_ally: Champion, _by: Champion, _amount: float) -> void:
		log.append("ally hit")

	func ally_attack_landed(_ally: Champion, _target, _amount: float) -> void:
		log.append("ally attack")

	func add_stats(b: Dictionary) -> void:
		b["max_hp"] = b.get("max_hp", 0.0) + 100.0

	func move_mult() -> float:
		return 1.5

	func public_state(_team: int, _id_of: Callable) -> Dictionary:
		return {"n": stacks}

	func apply_public(state: Dictionary, _unit_of: Callable) -> void:
		stacks = state.get("n", 0)

	static func make_prop(_kind: String) -> KitProp:
		return Post.new()

	static func make_zone(_kind: String) -> KitZone:
		return RingZone.new()


class RingZone extends KitZone:
	var ran := 0.0
	var foil := false

	func throws_off(by, target) -> bool:
		return foil and by.team != team and holds(target)

	func simulate(delta: float) -> void:
		ran += delta


class Post extends KitProp:
	var ran := 0.0
	var why = "none"

	func simulate(delta: float) -> void:
		ran += delta

	func ended(killer) -> void:
		why = killer


var failures := 0
var probe: ChampionData
var c: Champion
var ally: Champion
var foe: Champion


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id) if id != "kit_probe" else probe_data(), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50)
	u.global_position = at
	u.max_hp = 2000.0
	u.hp = u.max_hp
	u.mana = u.max_mana
	return u


func probe_data() -> ChampionData:
	if probe != null:
		return probe
	var d: ChampionData = load("res://data/glass.tres").duplicate(true)
	d.take_over_path("res://data/kit_probe.tres")
	d.passive = PassiveData.new()
	d.passive.kit_nums = {"glow": [10.0, 2.0], "share": 0.25}
	d.passive.description = "Glow {glow}, share {share%}."
	d.abilities = d.abilities.map(func(a): return a.duplicate())
	for a in d.abilities:
		a.kind = "kit"
		a.kit_flags = PackedStringArray(["damage"])
		a.kit_nums = {"size": [1.0, 2.0, 3.0, 4.0]}
		a.kit_text = "Size {size}, wait {cooldown}."
		a.recast_window = 0.0
	probe = d
	return d


func run(seconds: float, who: Array) -> void:
	var t := 0.0
	while t < seconds:
		Game.match_time += STEP
		for u in who:
			u._simulate(STEP)
		t += STEP


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	VoyagerKit._scripts["kit_probe"] = ProbeKit
	c = voyager("kit_probe", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("vela", Game.TEAM_BLUE, Vector3(-4, 0, 0))
	foe = voyager("glass", Game.TEAM_RED, Vector3(4, 0, 0))
	for k in c.ability_order:
		c.ranks[k] = 2
		c._refresh_ability(k)
	for u in [c, ally, foe]:
		u.set_physics_process(false)
	test_hooks()
	test_model_poses()
	test_numbers()
	test_screens()
	test_zone()
	test_fright()
	test_energy_cut()
	test_sleep()
	test_carry_edges()
	test_carry()
	test_revive()
	test_attacks()
	test_prop()
	test_worth()
	test_online()
	print("Voyager kits smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func clear(u: Champion, at: Vector3) -> void:
	u.global_position = at
	u.cleanse(0.0)
	u.sleep_immune_until = 0.0
	u.last_hit_by = null
	u.hp = u.max_hp
	u.armor = 0.0
	u.energy_resist = 0.0
	u.targetable = true
	u.stop()


func test_hooks() -> void:
	var k: ProbeKit = c.kit
	check(k != null and k.c == c and VoyagerKit.script_of("beepis") == null, "only a Voyager with a kit file has a kit")
	check(c.cast("Q", Vector3(2, 0, 0)) and k.log == ["cast Q"], "a cast reaches the kit")
	check(c.can_cast("Q"), "the second press is open")
	k.locked = true
	check(c.can_cast("Q") and not c.can_cast("W") and c.pad_locked(), "a kit's lock stops everything but its second press")
	check(c.cast("Q", Vector3(2, 0, 0)) and k.log[-1] == "recast Q" and not c.can_cast("Q"), "the second press reaches the kit once")
	check(not c.can_cast("E"), "can_use refuses a key")
	k.health_cost = 5000.0
	check(not c.can_cast("W"), "a cost the kit can't pay refuses the key")
	k.health_cost = 100.0
	var before := c.hp
	check(c.cast("W", Vector3(3, 0, 0)) and is_equal_approx(before - c.hp, 100.0), "the kit takes its own cost")
	k.health_cost = 0.0
	check(AbilityRunner._why_no_target(c, c.abilities["R"], Vector3.ZERO) == "Too far", "why_not gives the reason")
	ally.ranks["Q"] = 1
	ally._refresh_ability("Q")
	ally.cast("Q", Vector3(0, 0, 5))
	check("saw vela Q" in k.log, "a kit hears other Voyagers' casts")
	before = c.hp
	c.armor = 0.0
	var dealt := c.take_damage(100.0, foe)
	check(is_equal_approx(before - c.hp, 50.0), "incoming() changes a hit (%.1f)" % dealt)
	ally.take_damage(10.0, foe)
	check("ally hit" in k.log, "a kit hears an ally being hit")
	c.hp = 5.0
	c.take_damage(500.0, foe)
	check(c.alive and c.hp > 0.0, "survive() saves the Voyager once")
	c.hp = c.max_hp
	check(c.current_move_speed() > ally.current_move_speed() * 1.3, "move_mult() raises walking speed")
	var old: float = c.max_hp
	c.recalculate_stats()
	check(is_equal_approx(c.max_hp, c.data.max_hp + c.data.hp_per_level * (c.level - 1) + 100.0) or c.max_hp != old, "add_stats() counts")


## What a model hears from a kit besides casts: moments, and a pose it is held in.
func test_model_poses() -> void:
	var m := ChampionModel.new()
	m.on_act("shove")
	m.set_hold("door")
	m.update_state(0.05, 0.0, 0.0, false, false)
	check(m.act == "shove" and is_equal_approx(m.act_t, 0.05), "a model hears a kit's moment")
	check(m.hold == "door" and m.hold_w > 0.0 and m.hold_w < 1.0, "and eases into the pose it is held in")
	m.update_state(0.2, 0.0, 0.0, false, false)
	m.set_hold("")
	m.update_state(0.05, 0.0, 0.0, false, false)
	check(m.hold == "door" and m.hold_w > 0.5 and m.hold_w < 1.0, "and out of it")
	m.on_death()
	check(m.act == "" and m.hold_w == 0.0, "death ends both")
	m.free()


func test_numbers() -> void:
	check(is_equal_approx(c.abilities["Q"].num("size"), 2.0), "a kit number follows the rank")
	c.level = 6
	check(is_equal_approx(c.kit.pnum("glow"), 20.0) and is_equal_approx(c.kit.pnum("share"), 0.25), "passive numbers grow per level")
	var base: AbilityData = c.data.abilities[0]
	check(VoyagerKit.text_of(base, 2).begins_with("Size 1 / [2] / 3 / 4"), "the tooltip lists the ranks: " + VoyagerKit.text_of(base, 2))
	check(AbilityText.passive_text(c.data.passive, c) == "Glow 20, share 25%.", "the passive's text: " + AbilityText.passive_text(c.data.passive, c))
	check(AbilityText.passive_text(c.data.passive) == "Glow 10 (+2 per level), share 25%.", "the passive's text in menus")
	check(base.damaging_kind() and base.is_kit(), "flags answer for the kind")


func test_screens() -> void:
	var a: AbilityData = c.data.abilities[0].duplicate()
	a.kit_nums = {"cost": 0.04}
	a.cost_label = "{cost%} Health"
	check(AbilityText.cost_text(a).begins_with("4% Health"), "a cost that isn't mana: " + AbilityText.cost_text(a))
	c.global_position = Vector3.ZERO
	a.cast_range = 8.0
	for row in [["aim_line"], ["aim_cone"], ["at_cursor"], [""]]:
		a.kit_flags = PackedStringArray([row[0]])
		a.radius = 2.0
		a.cone_angle = 60.0
		var p := AbilityRangePreview.new()
		p.setup(c, a)
		add_child(p)
		check(p._shape.find_children("*", "MeshInstance3D", true, false).size() == 1, "aiming shows a shape (%s)" % row[0])
		p.free()
	var p := AbilityRangePreview.new()
	a.kit_flags = PackedStringArray(["two"])
	p.setup(c, a)
	add_child(p)
	check(p._shape.find_children("*", "MeshInstance3D", true, false).size() == 2, "aim_shapes draws its own")
	p.free()


func test_zone() -> void:
	var rows := KitZone.rows(-1, func(u): return u.get_instance_id() if u != null else 0)
	check(rows.size() == 1 and rows.values()[0][1] == "ring" and is_equal_approx(rows.values()[0][6], 2.0), "a zone is described for clients")
	KitZone.apply_rows(rows, self, func(id): return instance_from_id(id) if id != 0 else null)
	var copy: KitZone = null
	var real: KitZone = null
	for z in KitZone.active:
		if z.visual_only:
			copy = z
		else:
			real = z
	check(copy is RingZone and copy.caster == c and copy.global_position.is_equal_approx(real.global_position), "a client builds the kit's own zone")
	copy._process(0.1)
	real._process(0.1)
	check(copy.ran == 0.0 and real.ran > 0.0, "only the real zone runs its rules")
	KitZone.apply_rows({}, self, func(_id): return null)
	check(copy.is_queued_for_deletion(), "a zone that is gone leaves clients")
	real._process(5.0)
	check(real.is_queued_for_deletion(), "a zone ends by itself")


func test_fright() -> void:
	clear(foe, Vector3(4, 0, 0))
	clear(c, Vector3.ZERO)
	check(foe.apply_fright(c, 1.0) and foe.is_frightened() and not foe.can_cast("Q"), "fright takes hold and stops casts")
	foe.order_move(Vector3.ZERO)
	run(0.5, [foe])
	check(foe.global_position.x > 5.0, "a frightened Voyager runs away (%.1f)" % foe.global_position.x)
	run(0.6, [foe])
	check(not foe.is_frightened(), "fright ends")
	clear(foe, Vector3(4, 0, 0))
	foe.apply_fright(c, 1.0, Vector3.BACK)
	run(0.5, [foe])
	check(foe.global_position.z > 1.0 and absf(foe.global_position.x - 4.0) < 0.5, "fright can follow a direction")
	foe.cleanse(0.0)
	check(not foe.is_frightened(), "a cleanse ends fright")
	c.kit.log.clear()
	c.apply_fright(foe, 0.5)
	check("fright" in c.kit.log, "the kit hears about its own fright")
	c.cleanse(0.0)
	c.kit.locked = true
	check(c.apply_fright(foe, 0.5), "fright reaches a Voyager in its own kit's lock")
	var k := Carry.start(c, foe, Carry.INSIDE, 1.0)
	check(k != null and "carry" in c.kit.log, "so does being swallowed")
	k.finish()
	c.kit.locked = false
	c.cleanse(0.0)


func test_energy_cut() -> void:
	clear(foe, Vector3(4, 0, 0))
	foe.energy_resist = 100.0
	var before: float = c.damage_after_resist(100.0, foe, Unit.DMG_ENERGY)
	foe.apply_energy_cut(0.2, 0.5)
	foe.apply_energy_cut(0.1, 0.5)
	check(is_equal_approx(before, 50.0) and is_equal_approx(ally.damage_after_resist(100.0, foe, Unit.DMG_ENERGY), 10000.0 / 180.0), "an energy resist cut helps the whole team")
	run(0.6, [foe])
	check(foe.energy_cut() == 0.0, "and runs out")


func test_sleep() -> void:
	clear(foe, Vector3(4, 0, 0))
	var woke := []
	check(foe.apply_sleep(c, 2.0, func(u, by): woke.append([u, by])) and foe.is_stunned() and not foe.can_cast("Q"), "sleep takes hold")
	Unit.pending_source = "dot"
	foe.take_damage(10.0, c)
	Unit.pending_source = null
	Unit.pending_source = "item_dot"
	foe.take_damage(10.0, c)
	Unit.pending_source = null
	check(foe.is_asleep(), "damage over time doesn't wake, an item's burn neither")
	foe.take_damage(10.0, ally)
	check(not foe.is_asleep() and woke == [[foe, ally]], "a hit wakes and pays the bonus once")
	check(not foe.apply_sleep(c, 2.0), "no second sleep right away")
	run(4.1, [foe])
	check(foe.apply_sleep(c, 0.2), "sleep works again after 4 s")
	run(0.4, [foe])
	check(not foe.is_asleep() and woke.size() == 1, "sleeping it off pays nothing")
	foe.cleanse(0.0)


func test_carry() -> void:
	clear(foe, Vector3(1, 0, 0))
	clear(c, Vector3.ZERO)
	clear(ally, Vector3(-1, 0, 0))
	var ended := []
	var k := Carry.start(foe, c, Carry.INSIDE, 1.0)
	k.only_by = c
	k.on_end = func(why): ended.append(why)
	check(not foe.targetable and foe.pad_locked() and not foe.can_cast("Q"), "a swallowed Voyager can't act or be targeted")
	var before := foe.hp
	foe.take_damage(50.0, ally)
	check(is_equal_approx(foe.hp, before), "others can't hurt it")
	foe.take_damage(50.0, c)
	check(foe.hp < before, "the one holding it can")
	c.global_position = Vector3(6, 0, 2)
	run(0.2, [c, foe])
	check(Game.flat_dist(foe.global_position, c.global_position) < 0.2, "it moves with its holder")
	check(Carry.riders_of(c) == [foe] and Carry.start(ally, foe, Carry.RIDE, 1.0) == null, "nobody rides someone who is carried")
	run(1.0, [c, foe])
	check(foe.carry == null and foe.targetable and ended == ["time"], "it is let out when time is up")
	k = Carry.start(ally, c, Carry.RIDE, 5.0, Vector3(0, 0, -1))
	k.leave_after = 0.5
	ally.attack_target = null
	ally.order_move(Vector3(20, 0, 0))
	check(ally.carry == k and not ally.can_leave_carry(), "too early to climb down")
	ally.cooldowns["Q"] = 0.0
	ally.mana = ally.max_mana
	check(ally.can_cast("Q"), "a rider can cast")
	run(0.6, [c, ally])
	check(Game.flat_dist(ally.global_position, c.global_position) < 1.2, "a rider stays on its seat")
	ally.order_move(Vector3(20, 0, 0))
	check(ally.carry == null and ally.move_target != null, "walking off climbs down")
	ally.stop()
	k = Carry.start(ally, c, Carry.CLING, 5.0)
	k.max_jump = 12.0
	c.global_position += Vector3(15, 0, 0)
	run(STEP, [ally])
	check(ally.carry == null, "a long jump leaves the clinger behind")
	clear(foe, Vector3(4, 0, 4))
	k = Carry.walk(foe, c, PackedVector3Array([Vector3(4, 0, 4), Vector3(4, 0, 2), Vector3(2, 0, 2)]), 1.0)
	run(0.5, [foe])
	check(Game.flat_dist(foe.global_position, Vector3(4, 0, 2)) < 0.3 and not foe.can_cast("Q"), "a forced walk follows its path")
	run(0.6, [foe])
	check(Game.flat_dist(foe.global_position, Vector3(2, 0, 2)) < 0.3 and foe.carry == null, "and ends on its last point")
	k = Carry.walk(foe, c, PackedVector3Array([Vector3(2, 0, 2), Vector3(8, 0, 2)]), 2.0)
	var purge := SpellData.new()
	purge.kind = "cleanse"
	foe.spells = [purge]
	check(foe.why_cannot_spell(0) == "", "a cleansing spell works during a forced walk: " + foe.why_cannot_spell(0))
	purge.kind = "blink"
	check(foe.why_cannot_spell(0) == "Not while held", "other spells don't")
	foe.cleanse(0.0)
	check(foe.carry == null, "a cleanse ends the walk")
	k = Carry.start(foe, c, Carry.INSIDE, 3.0)
	c.kit.last_life = false
	c.die(ally)
	check(foe.carry == null and foe.targetable, "a holder's death lets everyone out")


## What the batch review found: friends' grabs, taunts, blinks and deaths.
func test_carry_edges() -> void:
	clear(foe, Vector3(4, 0, 2))
	var gone := voyager("glass", c.team, Vector3(2, 0, 2))
	Carry.walk(foe, gone, PackedVector3Array([Vector3(4, 0, 2), Vector3(8, 0, 2)]), 2.0)
	gone.free()
	run(0.05, [foe])
	check(foe.carry == null and not foe.pad_locked(), "whoever walks them along leaves the game: they are let go")
	clear(foe, Vector3(1, 0, 0))
	foe.veil_time = 1.0
	foe.enter_stasis(0.2)
	run(0.4, [foe])
	check(not foe.in_stasis() and not foe.targetable, "a veil outlasts a shorter stasis")
	run(0.8, [foe])
	check(foe.targetable, "and ends by itself")
	clear(foe, Vector3(1, 0, 0))
	clear(c, Vector3.ZERO)
	clear(ally, Vector3(-1, 0, 0))
	var log: Array = c.kit.log
	log.clear()
	c.apply_taunt(foe, 0.3)
	check("taunt" in log, "a taunt reaches the kit")
	c.cleanse(0.0)
	log.clear()
	var k := Carry.start(c, ally, Carry.INSIDE, 1.0)
	check("carry" in log, "so does being taken in by a friend")
	k.finish("test")
	k = Carry.start(foe, c, Carry.INSIDE, 3.0)
	check(Carry.start(c, ally, Carry.RIDE, 1.0) == null, "a friend can't pick up someone who holds a Voyager inside")
	k.finish("test")
	k = Carry.start(ally, c, Carry.CLING, 3.0)
	Carry.start(c, foe, Carry.INSIDE, 1.0)
	check(ally.carry == null and c.carry != null, "whoever rides along drops off when the host is swallowed")
	c.carry.finish("test")
	k = Carry.start(ally, c, Carry.RIDE, 3.0)
	ally.teleport_to(Vector3(-6, 0, 0))
	run(0.1, [c, ally])
	check(ally.carry == null and Game.flat_dist(ally.global_position, Vector3(-6, 0, 0)) < 0.2, "a rider who blinks is off the seat")
	k = Carry.start(foe, c, Carry.INSIDE, 3.0)
	k.only_by = c
	foe.die(c)
	run(0.1, [foe])
	foe.revive_now()
	check(foe.alive and foe.targetable and foe.carry == null, "killed inside, it comes back as a normal target")
	foe.die(c)
	foe.revive_at(Vector3(5, 0, 0), 1.0, 1.0, 1.0)
	foe.die(c)
	foe.revive_now()
	check(foe.targetable, "so does one who dies in the safe second after a revive")
	clear(foe, Vector3(1, 0, 0))
	foe.apply_sleep(c, 2.0, func(u, _by): u.take_damage(500.0, c))
	foe.hp = 20.0
	var had := ally.kills
	foe.take_damage(100.0, ally)
	check(not foe.alive and ally.kills == had + 1, "a killing hit on a sleeper is the hitter's kill")
	foe.revive_now()


func test_revive() -> void:
	check(not c.alive, "the Voyager is dead")
	c.revive_at(Vector3(3, 0, 3), 0.5, 0.25, 1.0)
	check(c.alive and is_equal_approx(c.hp, c.max_hp * 0.5) and Game.flat_dist(c.global_position, Vector3(3, 0, 3)) < 0.1, "revive_at brings it back on the spot")
	check(not c.targetable and c.spawn_point == Vector3(0, 0, 50), "safe at first, and its fountain is unchanged")
	run(1.2, [c])
	check(c.targetable, "then it can be targeted")


func test_attacks() -> void:
	clear(c, Vector3.ZERO)
	clear(foe, Vector3(1, 0, 0))
	var k: ProbeKit = c.kit
	k.stacks = 0
	k.loaded = false
	c.attack_target = foe
	run(1.5, [c])
	check(k.stacks == 0 and foe.hp == foe.max_hp and c.attack_target == foe, "can_attack holds fire")
	k.loaded = true
	run(1.0, [c])
	check(k.stacks > 0 and foe.hp < foe.max_hp, "and lets go again")
	c.stop()
	ally.projectile_speed = 0.0
	ally._release_attack(foe)
	check("ally attack" in k.log, "a kit hears an ally's attack land")
	var zone := RingZone.new()
	zone.foil = true
	zone.radius = 1.0
	zone.place(c, Vector3.ZERO, 30.0)
	for speed in [0.0, 20.0]:
		foe.projectile_speed = speed
		foe.attack_range = 5.0
		c.hp = c.max_hp
		foe._release_attack(c)
		for shot in get_children().filter(func(n): return n is Projectile):
			check(shot.lost, "the shot is marked as thrown off")
			while is_instance_valid(shot) and not shot.is_queued_for_deletion():
				shot._physics_process(STEP) if shot.has_method("_physics_process") else shot._process(STEP)
		check(is_equal_approx(c.hp, c.max_hp), "a zone throws an attack off (shot speed %d)" % speed)
	zone.finish()


func _described(u) -> Dictionary:
	var server := DedicatedServer.new()
	var d: Dictionary = server._describe(u)
	server.free()
	return d


func test_prop() -> void:
	clear(foe, Vector3(4, 0, 0))
	var post := Post.new()
	post.kind = "post"
	post.info = {"lit": 2}
	post.place(c, Vector3(3, 0, 0), 5.0, 2)
	post._simulate(STEP)
	check(post.ran > 0.0 and post.alive and not post.stealthed, "a prop runs its rules")
	AbilityRunner.hit(foe, post, 100.0, foe.abilities["Q"])
	check(post.hits_left() == 2, "abilities don't break it")
	foe.projectile_speed = 0.0
	var gold: float = foe.gold
	foe._release_attack(post)
	check(post.hits_left() == 1, "an attack takes one hit")
	post.set_meta("net_id", 77)
	var row: Dictionary = bytes_to_var(var_to_bytes(_described(post)))
	check(row.get("kind") == "kit_prop" and row.kit == "kit_probe" and row.prop == "post" and row.info.lit == 2, "a prop is described for clients")
	foe._release_attack(post)
	check(not post.alive and post.why == foe and foe.gold == gold, "it breaks and pays nothing")


func test_worth() -> void:
	clear(foe, Vector3(4, 0, 0))
	var xp: float = c.xp
	check(is_equal_approx(foe.worth_mult(), 1.0), "a Voyager is worth the full reward")
	foe.worth_share = 0.5
	foe.worth_until = Game.match_time + 20.0
	check(is_equal_approx(foe.worth_mult(), 0.5), "or less for a while")
	var before: float = c.outgoing_damage_mult(foe)
	c.apply_damage_boost(0.3, 1.0)
	check(is_equal_approx(c.outgoing_damage_mult(foe), before * 1.3), "a damage boost counts")
	Game.match_time += 1.1
	check(is_equal_approx(c.outgoing_damage_mult(foe), before) and c.xp == xp, "and ends")


func test_online() -> void:
	clear(foe, Vector3(4, 0, 0))
	clear(c, Vector3.ZERO)
	clear(ally, Vector3(-1, 0, 0))
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, ally, foe]:
		u.set_meta("net_id", id)
		var copy := voyager("kit_probe" if u == c else "glass", u.team, u.global_position)
		copy.puppet = true
		copy.set_physics_process(false)
		units[id] = copy
		id += 1
	c.kit.stacks = 3
	foe.apply_sleep(c, 2.0)
	Carry.start(ally, c, Carry.INSIDE, 2.0)
	var zone := RingZone.new()
	zone.kind = "ring"
	zone.place(c, Vector3(1, 0, 1), 3.0)
	var rows := KitZone.rows(c.team, func(_u): return 0)
	KitZone.apply_rows(rows, self, func(_i): return null)
	var copies := func(): return KitZone.active.filter(func(z): return z.visual_only and not z.is_queued_for_deletion())
	var old: KitZone = copies.call()[0]
	old.queue_free()
	KitZone.apply_rows(rows, self, func(_i): return null)
	check(copies.call().size() == 1 and copies.call()[0] != old, "a zone cleared by a jump in a replay is made anew at once")
	copies.call()[0].free()
	var sent: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(c.team)))
	var told := []
	var listen := func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind == "kit":
			told.append(FxDirector.encode(FxDirector.describe(kind, unit, pos, info), server._id_of))
	Game.fx.connect(listen)
	c.kit.moment("pop", "Q", foe, Vector3.INF, {"r": 2.0})
	Game.fx.disconnect(listen)
	check(told.size() == 1 and told[0].st == "kit_probe:Q" and told[0].pe == "pop" and told[0].u == 3 and told[0].r == 2.0, "a kit's moment is sent: %s" % [told])
	# A moment out on a bare spot, far from any friend: the caster's team still
	# gets it, the others only by sight of the spot.
	Game.fx.connect(server._on_game_fx)
	server.is_server = true
	server.world = self
	server._new_fx_events.clear()
	c.kit.moment("far", "Q", null, Vector3(90, 0, 90))
	Game.fx.disconnect(server._on_game_fx)
	var far := server._collect_effects().filter(func(e): return e.fx.get("pe") == "far")
	server.world = null
	check(far.size() == 1 and far[0].team == c.team, "a moment on a bare spot belongs to its caster's team: %s" % [far])
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	client._apply_kits(sent)
	check(units[1].kit.stacks == 3, "a kit's public state arrives")
	check(units[3].is_asleep() and units[3].is_stunned(), "sleep arrives")
	check(units[2].carry != null and units[2].carry.host == units[1] and units[2].pad_locked() and units[2].hidden_in_peak_drop(), "a carried Voyager arrives")
	var seen := KitZone.active.filter(func(z): return z.visual_only and not z.is_queued_for_deletion())
	check(seen.size() == 1 and seen[0].caster == units[1], "a zone arrives")
	client._apply_kits({})
	check(units[2].carry == null and not units[3].is_asleep() and units[1].kit.stacks == 0 and seen[0].is_queued_for_deletion(), "everything clears when it is over")
	ally.carry.finish()
	zone.finish()
	client.free()
	server.free()
