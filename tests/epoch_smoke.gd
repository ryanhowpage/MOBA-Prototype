extends Node3D

var failures := 0


func check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1


func spawn(path: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load(path), team)
	add_child(c)
	c.position = at
	c.energy_resist = 0
	c.hp = 2000
	return c


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var epoch := spawn("res://data/epoch.tres", Game.TEAM_BLUE, Vector3.ZERO)
	var other := spawn("res://data/epoch.tres", Game.TEAM_BLUE, Vector3.LEFT)
	var near := spawn("res://data/glass.tres", Game.TEAM_RED, Vector3.RIGHT * 4)
	var far := spawn("res://data/glass.tres", Game.TEAM_RED, Vector3.RIGHT * 14)
	var escaping := spawn("res://data/glass.tres", Game.TEAM_RED, Vector3.RIGHT * 8)
	var clock := EpochClock.on(near, epoch, 12)
	check(EpochClock.on(near, null, 12) == clock and EpochClock.find(near, other, 12) == clock, "clock identity survives a hidden or replaced caster")
	check(EpochClock.find(near, null, 13) == null, "hidden casters keep distinct clock identities")
	clock.queue_free()
	var q := epoch.data.abilities[0] as AbilityData
	var w := epoch.data.abilities[1] as AbilityData
	var e := epoch.data.abilities[2] as AbilityData
	var r := epoch.data.abilities[3] as AbilityData
	var p := epoch.data.passive
	AbilityRunner.hit(epoch, near, q.damage, q)
	var marks := epoch.clocks
	check(marks.active[near].end == 3 and marks.active[near].chimes == 1, "Second Hand sets a three-second, one-chime clock")
	check(marks.strike_hit.key != q.key, "Double Tap distinguishes Strike the Hour from Second Hand")
	var before := near.hp
	marks.tick(epoch, 3.0)
	check(is_equal_approx(before - near.hp, p.amount_for(epoch)) and marks.active.is_empty(), "expiry strikes once for passive damage without starting another clock")
	AbilityRunner.hit(epoch, near, w.damage, w)
	check(marks.active[near].end - marks.time == 3 and marks.active[near].chimes == 1, "Wind Up starts a fresh clock")
	AbilityRunner.hit(epoch, near, w.damage, w)
	check(marks.active[near].end - marks.time == 4 and marks.active[near].chimes == 2, "Wind Up adds a second and a chime")
	for i in 4:
		AbilityRunner.hit(epoch, near, w.damage, w)
	check(marks.active[near].end - marks.time == 6 and marks.active[near].chimes == 4, "both clock caps hold")
	AbilityRunner.hit(other, near, q.damage, q)
	check(other.clocks.active[near].chimes == 1 and marks.active[near].chimes == 4, "two Epochs keep independent clocks")
	AbilityRunner.hit(epoch, far, q.damage, q)
	AbilityRunner.hit(epoch, escaping, q.damage, q)
	before = near.hp
	AbilityRunner.execute(epoch, r, epoch.position)
	marks.tick(epoch, 0.5)
	check(near.hp == before, "Midnight waits before striking")
	escaping.position = Vector3.RIGHT * 14
	marks.tick(epoch, 0.5)
	check(is_equal_approx(before - near.hp, p.amount_for(epoch) * 4 * 2), "Midnight strikes in-range clocks at double strength")
	check(marks.active.has(far) and marks.active.has(escaping), "range is checked at detonation, including a target that left")
	check(other.clocks.active.has(near), "Midnight leaves the other Epoch's clock alone")
	check(r.at_rank(2).strike_mult == 2.25 and r.at_rank(3).strike_mult == 2.5, "Midnight scales by rank")
	before = near.hp
	AbilityRunner.execute(epoch, e, near.position)
	check(near.hp == before and not marks.active.has(near), "Leap Second deals no damage and sets no clock")
	escaping.die(null)
	check(not marks.active.has(escaping), "target death immediately clears its clock")
	before = far.hp
	var frozen := p.amount_for(epoch)
	epoch.die(null)
	epoch.ability_power += 500
	var late_before := near.hp
	marks.mark(epoch, near, q)
	marks.tick(epoch, 3)
	check(is_equal_approx(late_before - near.hp, frozen), "a post-death projectile uses damage from before the purchase")
	epoch._respawn()
	check(marks.death_damage < 0, "respawning clears the death snapshot")
	marks.mark(epoch, near, q)
	far.position = near.position
	marks.mark(epoch, far, q)
	var remove_next := func(kind, _u, _pos, info):
		if kind == "passive" and info.get("effect") == "strike":
			marks.active.erase(far)
	Game.fx.connect(remove_next)
	var far_before := far.hp
	marks.start_midnight(r)
	marks.tick(epoch, r.delay)
	Game.fx.disconnect(remove_next)
	check(far.hp == far_before and marks.active.is_empty(), "Midnight skips a clock removed by the preceding strike")
	check(is_equal_approx(before - far.hp, frozen), "pending clocks survive caster death using frozen damage")
	var fresh := spawn("res://data/epoch.tres", Game.TEAM_BLUE, Vector3.ZERO)
	var death_damage := p.amount_for(fresh)
	fresh.die(null)
	fresh.ability_power += 500
	AbilityRunner.hit(fresh, near, q.damage, q)
	var after_hit := near.hp
	fresh.clocks.tick(fresh, p.duration)
	check(is_equal_approx(after_hit - near.hp, death_damage), "a first clock applied after death strikes with death-time NRG")
	print("Epoch failures: ", failures)
	get_tree().quit(1 if failures else 0)
