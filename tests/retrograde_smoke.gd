extends Node3D
## Retrograde: the path everyone walked (what is kept, what starts it over),
## his passive, four abilities and eight talents, what a stun or a death in the
## middle of each one does, his bot, and what clients are shown.

const STEP := 1.0 / 60.0
const HOME := Vector3(0, 0, 200)

var failures := 0
var c: Champion
var foe: Champion
var ally: Champion
var kit: RetrogradeKit


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, slack := 0.6) -> bool:
	return absf(a - b) <= slack


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = HOME
	u.global_position = at
	return u


## One frame of the whole match: Voyagers, then the ring.
func frame() -> void:
	Game.match_time += STEP
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Champion and not u.puppet:
			u._simulate(STEP)
	for z in KitZone.active.duplicate():
		if not z.visual_only and not z.is_queued_for_deletion():
			z._process(STEP)


func run(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		frame()


## Walks `u` in a straight line to `to` over `seconds`, by hand.
func walk(u: Champion, to: Vector3, seconds: float) -> void:
	var from := u.global_position
	var n := roundi(seconds / STEP)
	for i in n:
		u.global_position = from.lerp(to, float(i + 1) / n)
		frame()


func fresh(at := Vector3.ZERO, foe_at := Vector3(4, 0, 0)) -> void:
	for z in KitZone.active.duplicate():
		if not z.is_queued_for_deletion():
			z.queue_free()
	for u in [c, foe, ally]:
		if u.carry != null:
			u.carry.finish()
		if not u.alive:
			u.revive_at(at, 1.0, 1.0)
		u.cleanse(0.0)
		u.cc_immune_time = 0.0
		u.cancel_dash()
		u.stop()
		u.max_hp = 5000.0
		u.hp = 5000.0
		u.mana = u.max_mana
		u.armor = 0.0
		u.energy_resist = 0.0
		u.tenacity = 0.0
		u.ability_power = 0.0
		u.targetable = true
		u.hp_regen = 0.0
		for k in u.cooldowns:
			u.cooldowns[k] = 0.0
	c.global_position = at
	foe.global_position = foe_at
	ally.global_position = at + Vector3(0, 0, -40)
	kit.steps.clear()
	kit.hurt.clear()
	kit.primed.clear()
	kit.rested.clear()
	kit.winding = {}
	kit.walking = {}
	kit.cut = {}
	kit.undone = null
	kit.on_path = false


func pick(tier: int, option: int) -> void:
	c.talent_picks = {c.data.talents[tier].level: option}
	for k in c.ability_order:
		c._refresh_ability(k)


func no_talents() -> void:
	c.talent_picks = {}
	for k in c.ability_order:
		c._refresh_ability(k)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("retrograde", Game.TEAM_BLUE, Vector3.ZERO)
	foe = voyager("glass", Game.TEAM_RED, Vector3(4, 0, 0))
	ally = voyager("glass", Game.TEAM_BLUE, Vector3(-40, 0, 0))
	kit = c.kit
	for u in [c, foe, ally]:
		u.set_process(false)
		for k in u.ability_order:
			u.ranks[k] = 1
			u._refresh_ability(k)
	test_steps()
	test_passive()
	test_ring()
	test_take_back()
	test_cut()
	test_walk_back()
	test_stops()
	test_talents()
	test_text()
	test_bot()
	test_online()
	print("Retrograde smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


# ----------------------------------------------------------------------- steps

func test_steps() -> void:
	fresh()
	walk(foe, Vector3(4, 0, 6), 2.0)
	walk(foe, Vector3(10, 0, 6), 2.0)
	var path := kit.route(foe, 3.0, 25.0)
	check(near(path[-1].x, 4.0, 0.2) and near(path[-1].z, 3.0, 0.2), "the path ends where they were 3 s ago (%s)" % path[-1])
	check(near(RetrogradeKit.length_of(path), 9.0, 0.3), "and follows the corner they walked (%.1f m)" % RetrogradeKit.length_of(path))
	check(kit.steps[foe].at.size() < 60, "only about four seconds are kept (%d spots)" % kit.steps[foe].at.size())
	# A blink is on the path.
	fresh()
	walk(foe, Vector3(5, 0, 0), 0.5)
	foe.global_position = Vector3(5, 0, 8)
	walk(foe, Vector3(6, 0, 8), 0.5)
	path = kit.route(foe, 3.0, 25.0)
	check(near(RetrogradeKit.length_of(path), 10.0, 0.4) and near(path[-1].z, 0.0, 0.1), "a blink is undone too (%.1f m)" % RetrogradeKit.length_of(path))
	check(near(RetrogradeKit.length_of(kit.route(foe, 3.0, 4.0)), 4.0, 0.05), "a limit cuts the path short")
	# Relay Transit and the trip to base start it over; so does a death.
	fresh()
	walk(foe, Vector3(5, 0, 0), 0.5)
	foe.channel_teleport = "transit"
	frame()
	foe.channel_teleport = ""
	foe.global_position = Vector3(60, 0, 0)
	frame()
	walk(foe, Vector3(61, 0, 0), 0.5)
	path = kit.route(foe, 3.0, 100.0)
	check(path[-1].x > 59.0, "nobody is walked back through a Relay Transit (%.1f)" % path[-1].x)
	foe.die(null)
	frame()
	check(kit.route(foe, 3.0, 100.0).size() == 1, "nor through a death")
	foe.revive_at(Vector3(4, 0, 0), 1.0, 1.0)
	# Fountains.
	fresh()
	var old: Dictionary = Game.map_info
	Game.map_info = {Game.TEAM_RED: {"fountain": Vector3(20, 0, 0)}, Game.TEAM_BLUE: {"fountain": Vector3(-90, 0, 0)}}
	foe.global_position = Vector3(18, 0, 0)
	kit.steps.clear()
	walk(foe, Vector3(6, 0, 0), 2.0)
	path = kit.route(foe, 3.0, 25.0)
	check(near(path[-1].x, 20.0 - Champion.FOUNTAIN_RADIUS - foe.radius, 0.1), "the path stops at the edge of a fountain (%.2f)" % path[-1].x)
	Game.map_info = old
	# Fog.
	fresh()
	var eyes := Blinkers.new()
	var was = Game.vision
	Game.vision = eyes
	walk(foe, Vector3(4, 0, 4), 0.8)
	eyes.hidden = foe
	walk(foe, Vector3(8, 0, 4), 0.8)
	eyes.hidden = null
	walk(foe, Vector3(8, 0, 6), 0.4)
	path = kit.route(foe, 3.0, 25.0)
	check(near(path[-1].x, 8.0, 0.3) and path[-1].z > 3.8, "a path stops where nobody saw them (%s)" % path[-1])
	var spots := []
	for piece in kit.paths().get(foe, []):
		spots.append_array(Array(piece))
	check(not spots.is_empty() and spots.all(func(p): return p.x < 4.4 or p.x > 7.6), "and shows nothing of the way through the fog")
	Game.vision = was
	eyes.free()


class Blinkers extends Node:
	var hidden = null
	var serial := 0

	func is_visible_to(_team: int, u) -> bool:
		return u != hidden

	func point_seen(_team: int, _p: Vector2, _r := 0.0) -> bool:
		return true


# --------------------------------------------------------------------- passive

func test_passive() -> void:
	fresh(Vector3(0, 0, 0), Vector3(-1, 0, 0))
	run(0.3)
	check(not kit.on_path, "someone standing still leaves no path")
	walk(foe, Vector3(5, 0, 0), 1.2)
	check(kit.on_path and near(c.current_move_speed() / c.move_speed, 1.15, 0.01), "on a path he moves 15%% faster (%.2f)" % (c.current_move_speed() / c.move_speed))
	var a: AbilityData = c.abilities["E"]
	var before := foe.hp
	AbilityRunner.hit(c, foe, 100.0, a)
	check(near(before - foe.hp, 130.0, 0.1), "the next ability deals 30 more (%.1f)" % (before - foe.hp))
	frame()
	before = foe.hp
	AbilityRunner.hit(c, foe, 100.0, a)
	check(near(before - foe.hp, 100.0, 0.1), "once every 4 s for each enemy")
	run(3.0)
	walk(foe, Vector3(0.5, 0, 0), 1.2)
	c.level = 6
	c.ability_power = 100.0
	before = foe.hp
	AbilityRunner.hit(c, foe, 100.0, a)
	check(near(before - foe.hp, 180.0, 0.1), "it grows with level and NRG (%.1f)" % (before - foe.hp))
	c.level = 1
	fresh(Vector3(0, 0, 5), Vector3(-1, 0, 0))
	walk(foe, Vector3(5, 0, 0), 1.2)
	check(not kit.on_path and kit.paths().has(foe), "beside the path he sees it, but gets nothing")
	c.global_position = Vector3(0, 0, 40)
	frame()
	check(kit.paths().is_empty(), "paths farther than 12 m don't show")


# ------------------------------------------------------------------------- ring

func ring() -> RetrogradeKit.Ring:
	for z in KitZone.active:
		if z is RetrogradeKit.Ring and not z.visual_only and not z.is_queued_for_deletion():
			return z
	return null


func test_ring() -> void:
	fresh()
	var before := foe.hp
	check(c.cast("Q", Vector3(7, 0, 0)) and ring() != null and kit.ring_out(), "Return Path throws the ring")
	run(0.45)
	check(near(before - foe.hp, 50.0, 0.1), "it hits on the way out (%.1f)" % (before - foe.hp))
	var far := 0.0
	c.global_position = Vector3(0, 0, 5)
	foe.global_position = Vector3(3.5, 0, 2.5)
	for i in 150:
		frame()
		if ring() == null:
			break
		far = maxf(far, ring().global_position.x)
	check(near(far, 7.6, 0.1), "it flies 7 m out (%.2f)" % far)
	check(near(before - foe.hp, 100.0, 0.1), "and hits again on its way to where he is now (%.1f)" % (before - foe.hp))
	check(ring() == null and not kit.ring_out(), "then it is back")
	# It ends with him.
	fresh()
	c.cast("Q", Vector3(7, 0, 0))
	run(0.1)
	c.die(null)
	run(0.05)
	check(ring() == null, "the ring drops when he dies")
	fresh()
	c.cast("Q", Vector3(7, 0, 0))
	run(0.1)
	c.apply_stun(1.0)
	run(2.0)
	check(ring() == null and near(5000.0 - foe.hp, 100.0, 0.1), "a stun doesn't stop a ring already thrown")


# ------------------------------------------------------------------- take back

func test_take_back() -> void:
	fresh()
	c.global_position = Vector3(-6, 0, 0)
	kit.steps.clear()
	walk(c, Vector3(6, 0, 0), 4.0)
	c.take_damage(400.0, foe)
	run(0.2)
	check(near(kit.way_back().x, -2.5, 0.8), "the copy stands where he was 3 s ago (%.1f)" % kit.way_back().x)
	var spot := kit.way_back()
	var before := c.hp
	check(c.cast("W", Vector3.ZERO) and Game.flat_dist(c.global_position, spot) < 0.2, "Take It Back returns him there")
	check(near(c.hp - before, 100.0, 1.0), "and heals 25%% of what he lost since (%.1f)" % (c.hp - before))
	fresh()
	c.take_damage(400.0, foe)
	run(3.2)
	before = c.hp
	c.cast("W", Vector3.ZERO)
	check(near(c.hp, before, 0.1), "older damage stays")
	fresh()
	c.apply_root(2.0)
	check(not c.can_cast("W") and not c.can_cast("E"), "a root holds him")
	fresh()
	walk(c, Vector3(5, 0, 0), 1.0)
	c.die(null)
	run(0.1)
	c.revive_at(HOME, 1.0, 1.0)
	run(0.5)
	check(Game.flat_dist(kit.way_back(), HOME) < 1.0, "he can't go back to before he died")


# ------------------------------------------------------------------------- cut

func test_cut() -> void:
	fresh(Vector3.ZERO, Vector3(2, 0, 0.5))
	var before := foe.hp
	check(c.cast("E", Vector3(5, 0, 0)), "Cut Ahead goes off")
	run(0.5)
	check(near(c.global_position.x, 5.0, 0.4), "he dashes 5 m (%.1f)" % c.global_position.x)
	check(near(before - foe.hp, 60.0, 0.1) and kit.cut.is_empty(), "everyone on the way is hit once (%.1f)" % (before - foe.hp))
	fresh(Vector3.ZERO, Vector3(4.5, 0, 0))
	before = foe.hp
	c.cast("E", Vector3(5, 0, 0))
	run(0.05)
	c.knock_to(Vector3(0, 0, -2), 20.0)
	run(0.6)
	check(near(before, foe.hp, 0.1) and kit.cut.is_empty(), "knocked out of the dash, it hits nobody else")


# ------------------------------------------------------------------- walk back

func test_walk_back() -> void:
	fresh(Vector3.ZERO, Vector3(12, 0, 0))
	check(AbilityRunner._why_no_target(c, c.abilities["R"], Vector3(4, 0, 0)) != "" and not c.cast("R", Vector3(4, 0, 0)), "out of reach: refused")
	fresh(Vector3.ZERO, Vector3(4, 0, 8))
	walk(foe, Vector3(4, 0, 0), 2.0)
	var before := foe.hp
	check(c.cast("R", Vector3(4, 0, 0)), "Walk It Back goes off")
	run(0.3)
	check(foe.carry == null and is_equal_approx(before, foe.hp), "nothing happens for 0.35 s")
	run(0.1)
	check(foe.carry != null and foe.is_stunned() and not foe.can_cast("Q"), "then they walk and can't act")
	# 1.6 s of walking at 4 m/s is left inside the 2 s.
	var share := (before - foe.hp) / 150.0 - 1.0
	check(near(share, 0.32, 0.04), "5%% more damage for every meter (%.2f)" % share)
	foe.order_move(Vector3(20, 0, 0))
	run(1.0)
	check(foe.carry == null and near(foe.global_position.z, 6.5, 0.4) and near(foe.global_position.x, 4.0, 0.1), "they end up where they were 2 s before (%s)" % foe.global_position)
	check(not foe.is_stunned(), "and are free again")
	# A long escape: more damage, up to half again.
	fresh(Vector3.ZERO, Vector3(20, 0, 0))
	run(0.5)
	foe.global_position = Vector3(4, 0, 0)
	run(0.2)
	before = foe.hp
	c.cast("R", Vector3(4, 0, 0))
	run(0.4)
	check(near((before - foe.hp) / 150.0, 1.5, 0.01), "at most 50%% more (%.2f)" % ((before - foe.hp) / 150.0))
	run(1.1)
	check(near(foe.global_position.x, 20.0, 0.3), "a blink is undone (%.1f)" % foe.global_position.x)
	# Someone who stood still is held.
	fresh()
	run(1.0)
	before = foe.hp
	c.cast("R", foe.global_position)
	run(0.5)
	check(foe.carry != null and near(before - foe.hp, 150.0, 0.5) and Game.flat_dist(foe.global_position, Vector3(4, 0, 0)) < 0.1, "someone who stood still only stands there")


func test_stops() -> void:
	# Whatever removes stuns ends the walk.
	fresh(Vector3.ZERO, Vector3(4, 0, 8))
	walk(foe, Vector3(4, 0, 0), 2.0)
	c.cast("R", Vector3(4, 0, 0))
	run(0.6)
	foe.cleanse(0.0)
	run(0.05)
	check(foe.carry == null and kit.walking.is_empty() and foe.global_position.z < 4.0, "a cleanse ends the walk")
	fresh(Vector3.ZERO, Vector3(4, 0, 8))
	walk(foe, Vector3(4, 0, 0), 2.0)
	foe.cc_immune_time = 5.0
	var before := foe.hp
	c.cast("R", Vector3(4, 0, 0))
	run(0.6)
	check(foe.carry == null and foe.hp < before, "someone immune to stuns is only hit")
	fresh(Vector3.ZERO, Vector3(4, 0, 8))
	walk(foe, Vector3(4, 0, 0), 2.0)
	foe.tenacity = 0.5
	c.cast("R", Vector3(4, 0, 0))
	run(0.95)
	check(foe.carry == null and foe.global_position.z > 5.5, "tenacity makes it quicker, not shorter (%.1f)" % foe.global_position.z)
	fresh(Vector3.ZERO, Vector3(4, 0, 8))
	walk(foe, Vector3(4, 0, 0), 2.0)
	before = foe.hp
	c.cast("R", Vector3(4, 0, 0))
	run(0.1)
	c.apply_stun(0.5)
	run(0.6)
	check(foe.carry == null and is_equal_approx(foe.hp, before), "a stun in the wind-up stops it")
	fresh(Vector3.ZERO, Vector3(4, 0, 8))
	walk(foe, Vector3(4, 0, 0), 2.0)
	c.cast("R", Vector3(4, 0, 0))
	run(0.6)
	c.die(null)
	run(0.05)
	check(foe.carry == null and not foe.is_stunned(), "his death lets them go")
	fresh(Vector3.ZERO, Vector3(4, 0, 8))
	walk(foe, Vector3(4, 0, 0), 2.0)
	c.cast("R", Vector3(4, 0, 0))
	run(0.6)
	foe.die(c)
	run(0.05)
	check(foe.carry == null and kit.walking.is_empty(), "their death ends it")
	foe.revive_at(Vector3(4, 0, 0), 1.0, 1.0)


# --------------------------------------------------------------------- talents

func test_talents() -> void:
	c.level = 25
	fresh()
	pick(0, 0)
	c.cast("Q", Vector3(7, 0, 0))
	check(near(ring().radius, 1.2, 0.001), "Wide Ring: half again as wide (%.2f)" % ring().radius)
	fresh()
	pick(0, 1)
	check(near(kit.look_back(), 4.0, 0.001), "Older Footprints: 4 s")
	fresh()
	walk(foe, Vector3(4, 0, 9), 4.2)
	check(near(kit.paths()[foe][0][-1].z, 0.4, 0.4), "and the path really is that long")
	pick(1, 0)
	fresh()
	walk(c, Vector3(5, 0, 0), 2.0)
	c.apply_slow(0.5, 5.0)
	c.apply_root(3.0)
	check(c.can_cast("W") and not c.can_cast("E"), "Clean Slate: Take It Back works while rooted")
	check(c.cast("W", Vector3.ZERO) and not c.is_rooted() and not c.is_slowed() and c.global_position.x < 1.0, "and removes slows and roots")
	fresh()
	c.apply_grounded(2.0)
	check(not c.can_cast("W"), "but not while grounded by something else")
	pick(1, 1)
	fresh()
	var before := foe.hp
	c.level = 25
	c.cast("Q", Vector3(7, 0, 0))
	run(2.0)
	check(near(before - foe.hp, 112.5, 0.2), "Sharp Return: 25%% more on the way back (%.1f)" % (before - foe.hp))
	pick(2, 0)
	check(c.abilities["E"].charges == 2, "Cut Twice: two charges")
	fresh()
	c.charges["E"] = 2
	check(c.cast("E", Vector3(5, 0, 0)), "the first dash")
	run(0.6)
	check(c.cast("E", Vector3(0, 0, 0)), "and the second right after")
	run(0.6)
	pick(2, 1)
	check(near(c.abilities["W"].cooldown, 16.0, 0.01), "Undo Button: 4 s off (%.1f)" % c.abilities["W"].cooldown)
	pick(3, 0)
	check(near(c.abilities["R"].num("seconds"), 3.0, 0.001), "Long Way Home: 1 s more")
	pick(3, 1)
	fresh()
	walk(foe, Vector3(4, 0, 3), 1.0)
	c.cast("R", foe.global_position)
	run(1.0)
	c.cooldowns["R"] = 80.0
	kit.takedown(ally)
	check(is_equal_approx(c.cooldowns["R"], 80.0), "Never Happened: not for somebody else")
	kit.takedown(foe)
	check(near(c.cooldowns["R"], 20.0, 0.5), "60%% of the cooldown comes back (%.1f left)" % c.cooldowns["R"])
	fresh()
	walk(foe, Vector3(4, 0, 3), 1.0)
	c.cast("R", foe.global_position)
	run(4.6)
	c.cooldowns["R"] = 80.0
	kit.takedown(foe)
	check(is_equal_approx(c.cooldowns["R"], 80.0), "not after 4 s")
	no_talents()


func test_text() -> void:
	for a: AbilityData in c.data.abilities:
		var text := AbilityText.effect(a, 1)
		check(not text.contains("{") and not text.contains("}") and text.length() > 30, "%s: %s" % [a.display_name, text])
	var p := AbilityText.passive_text(c.data.passive, c)
	check(not p.contains("{"), p)


# ------------------------------------------------------------------------- bot

func test_bot() -> void:
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	fresh(Vector3.ZERO, Vector3(5, 0, 0))
	run(0.2)
	ai.enemy = foe
	check(kit.bot(ai, 1.0) and ring() != null, "a bot throws the ring at someone in reach")
	fresh(Vector3.ZERO, Vector3(4, 0, 0))
	walk(foe, Vector3(2, 0, 0), 0.5)
	foe.start_dash(Vector3(2, 0, 5), 20.0)
	run(0.4)
	check(kit.bot(ai, 1.0) and not kit.winding.is_empty() and kit.winding.t == foe, "it walks back someone who just dashed away")
	fresh(Vector3.ZERO, Vector3(2, 0, 0))
	c.global_position = Vector3(-6, 0, 0)
	kit.steps.clear()
	walk(c, Vector3(0, 0, 0), 3.0)
	c.hp = 2000.0
	c.take_damage(1500.0, foe)
	c.hp = 1200.0
	check(kit.bot(ai, 0.24) and c.global_position.x < -4.0, "it takes a burst back")
	ai.free()


# ---------------------------------------------------------------------- online

func test_online() -> void:
	fresh()
	run(0.2)
	c.set_meta("net_id", 1)
	foe.set_meta("net_id", 2)
	var server := DedicatedServer.new()
	var copy := voyager("retrograde", c.team, c.global_position)
	var them := voyager("glass", foe.team, foe.global_position)
	for u in [copy, them]:
		u.puppet = true
		u.set_process(false)
	var units := {1: copy, 2: them}
	var client := ClientWorld.new()
	var everyone := Game.units.duplicate()
	add_child(client)  # it starts a new match, which clears the unit list
	Game.units.assign(everyone)
	client.set_process(false)
	client._units = units
	c.cast("Q", Vector3(7, 0, 0))
	run(0.2)
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(foe.team))))
	check(is_equal_approx(copy.kit.threat, 2.0), "enemies are told his ultimate is ready")
	var shown: Array = KitZone.active.filter(func(z): return z.visual_only and not z.is_queued_for_deletion())
	check(shown.size() == 1 and shown[0] is RetrogradeKit.Ring and copy.kit.ring_out() and near(shown[0].global_position.x, ring().global_position.x, 0.02), "clients see the ring")
	run(0.6)
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(foe.team))))
	check(shown[0].homing() == ring().homing() and shown[0].homing(), "and that it is coming back")
	run(1.5)
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(foe.team))))
	check(not copy.kit.ring_out(), "and that it is home")
	# The client keeps the same steps from the puppets it is shown.
	for i in 120:
		Game.match_time += STEP
		them.global_position = Vector3(4, 0, 4.0 * (i + 1) / 120.0)
		copy.kit.present(STEP)
	var path: PackedVector3Array = copy.kit.route(them, 3.0, 25.0)
	check(near(RetrogradeKit.length_of(path), 4.0, 0.3), "a client works out the same path (%.1f m)" % RetrogradeKit.length_of(path))
	c.cooldowns["R"] = 50.0
	run(0.05)
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(foe.team))))
	check(copy.kit.threat == 0.0, "the warning goes when his ultimate is used")
	# The walk itself.
	fresh(Vector3.ZERO, Vector3(4, 0, 6))
	walk(foe, Vector3(4, 0, 0), 2.0)
	c.cast("R", foe.global_position)
	run(0.6)
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(foe.team))))
	check(them.carry != null and them.carry.mode == Carry.PATH and them.pad_locked(), "clients know who is being walked back")
	run(1.2)
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(foe.team))))
	check(them.carry == null, "and when it is over")
	client.free()
	server.free()
