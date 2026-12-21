extends Node3D

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func spawn(id: String, x: float) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), Game.TEAM_BLUE)
	add_child(c)
	c.position.x = x
	return c

func drop(c: Champion, key: String, point: Vector3) -> Array:
	var before := Pickup.owned_by(c)
	c.cooldowns[key] = 0
	c.mana = c.max_mana
	check(c.cast(key, point), "%s casts" % key)
	return Pickup.owned_by(c).filter(func(k): return not before.has(k))

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := spawn("capcom", 0)
	var ally := spawn("rover", 8)
	var far := spawn("kite", 12)
	c.ranks.W = 1
	var bonus = drop(c, "W", far.position).front()
	check(bonus.kind == "crate_heal" and bonus.position == c.position and bonus.amount == AbilityRunner.crate_amount(c, c.abilities.Q, "crate_heal", 1), "W before learning Q drops a rank-one Heal at Capcom's feet")
	c.ranks.Q = 3
	c.ranks.R = 1
	c.ranks.E = 1
	ally.position.x = 7
	far.position.x = 6
	var q := drop(c, "Q", Vector3.LEFT * 4)
	check(q.size() == 2 and q[0].kind == "crate_shield" and q[1].kind == "crate_speed" and q[1].position == far.position and c.supply_next == 0, "Q takes its type before the bonus at the nearest ally")
	far.position.x = 14
	c.level = 20
	c.skill_points = 3
	c.talent_picks = {10: 1, 15: 0}
	check(c.order_pick_talent(1) and is_equal_approx(c.abilities.E.beacon_power_bonus, 0.2), "Strong Signal improves beacon deliveries")
	var eb := drop(c, "E", ally.position)
	check(eb.size() == 1 and eb[0].homing_target == ally, "the new tag receives E's bonus crate")
	ally.position.x = 8
	ally.hp = 50
	var old_hp := ally.hp
	var heal: float = AbilityRunner.ally_amount(c, ally, AbilityRunner.crate_amount(c, c.abilities.Q, "crate_heal", 3) * 1.2)
	eb[0]._process(0.76)
	check(eb[0]._taken and eb[0].position == ally.position and is_equal_approx(ally.hp-old_hp, heal), "a moving tagged ally opens a rank-three Heal with Strong Signal")
	var tagged_q := drop(c, "Q", Vector3.LEFT * 4)
	for k in tagged_q:
		k._process(0.76)
	check(tagged_q.all(func(k): return k._taken and k.position == ally.position) and is_equal_approx(ally.haste_move_pct, 0.36), "both Q drops auto-open, including strengthened Speed")
	var r := drop(c, "R", c.position)
	check(r.size() == 4 and r.filter(func(k): return k.manifest_bonus).size() == 1, "R creates three Resupply crates and one bonus")
	var aura_ally := spawn("glass", 7)
	c.hp = 40
	aura_ally.hp = 40
	far.hp = 40
	var credited := c.stats.healing_allies
	var shields := c.stats.shielding_allies
	for k in r:
		k._process(0.39)
	check(c.hp == 40 and aura_ally.hp == 40, "Resupply waits for the crates to land")
	for k in r:
		k._process(0.02)
	check(r.filter(func(k): return k._taken and k.position == ally.position).size() == 3, "all three Resupply crates land on the tagged ally")
	var rh := AbilityRunner.crate_amount(c, c.abilities.R, "crate_heal", 1) * 0.25
	var rs := AbilityRunner.crate_amount(c, c.abilities.R, "crate_shield", 1) * 0.25
	check(is_equal_approx(c.hp, 40 + rh) and is_equal_approx(aura_ally.hp, 40 + AbilityRunner.ally_amount(c, aura_ally, rh)) and far.hp == 40, "aura heals Capcom and allies up to seven metres around the caster")
	check(is_equal_approx(aura_ally.shield, AbilityRunner.ally_amount(c, aura_ally, rs)) and is_equal_approx(aura_ally.haste_move_pct, 0.15) and is_equal_approx(aura_ally.haste_time, 3), "aura grants a quarter shield and three seconds of speed")
	check(c.stats.healing_allies > credited and c.stats.shielding_allies > shields, "allied healing and shielding receive match credit")
	r.back()._process(0.36)
	check(r.back()._taken, "R's bonus opens after the usual Q delay")
	var late := drop(c, "Q", c.position)
	c.supply_beacon._process(5)
	ally.position.x = 14
	aura_ally.position.x = 2
	late[0]._process(0.8)
	check(not late[0]._taken and late[0].is_landed() and late[0].position.x == 8, "an expired tag leaves the crate at its last tracked position")
	c.talent_picks.erase(20)
	check(c.order_pick_talent(0) and is_equal_approx(c.abilities.E.duration, 6), "Long Beacon lasts six seconds")
	ally.position.x = 5
	var orphan := drop(c, "E", ally.position)
	ally.alive = false
	orphan[0]._process(0.8)
	check(orphan[0].is_landed() and not orphan[0]._taken, "a dead recipient leaves an ordinary crate")
	var self_drop := drop(c, "E", c.position)
	check(c.supply_beacon.target == c and self_drop[0].homing_target == c, "Capcom can tag self")
	var count_before := Pickup.owned_by(c).size()
	check(not c.cast("E", c.position) and Pickup.owned_by(c).size() == count_before, "an unavailable spell drops no bonus crate")
	far.position.x = 20
	aura_ally.position.x = 20
	ally.alive = true
	ally.position.x = 9.1
	drop(c, "E", ally.position)
	check(c.supply_beacon.target == c, "a Voyager beyond nine metres cannot be tagged")
	ally.position.x = 9
	drop(c, "E", ally.position)
	check(c.supply_beacon.target == ally, "a Voyager exactly nine metres away can be tagged")
	print("Capcom rework failures: ", failures)
	get_tree().quit(int(failures > 0))
