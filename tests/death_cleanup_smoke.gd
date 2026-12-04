extends Node3D
## Death clears pending casts, empowered attacks and timed debuffs, so a
## Voyager never respawns still burning, shredded or holding a free empower,
## and Midnight never fires from a corpse (Neon sweep N15, N23, N24).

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
	_midnight()
	_empower()
	_debuffs()
	print("Death cleanup failures: ", failures)
	get_tree().quit(1 if failures else 0)


func _midnight() -> void:
	var epoch := spawn("res://data/epoch.tres", Game.TEAM_BLUE, Vector3.ZERO)
	var foe := spawn("res://data/glass.tres", Game.TEAM_RED, Vector3.RIGHT * 4)
	var q := epoch.data.abilities[0] as AbilityData
	var r := epoch.data.abilities[3] as AbilityData
	# Dies during the wind-up.
	AbilityRunner.hit(epoch, foe, q.damage, q)
	AbilityRunner.execute(epoch, r, epoch.position)
	epoch.clocks.tick(epoch, r.delay * 0.5)
	epoch.die(null)
	var before := foe.hp
	epoch.clocks.tick(epoch, r.delay)
	check(foe.hp == before, "Midnight does not detonate after Epoch dies in its wind-up")
	check(epoch.clocks.midnights.is_empty(), "death clears pending Midnights")
	epoch._respawn()
	# Enters stasis during the wind-up.
	foe.hp = 2000
	epoch.clocks.active.clear()
	AbilityRunner.hit(epoch, foe, q.damage, q)
	AbilityRunner.execute(epoch, r, epoch.position)
	epoch.enter_stasis(2.0)
	before = foe.hp
	epoch.clocks.tick(epoch, r.delay)
	check(foe.hp == before, "Midnight does not detonate after Epoch enters stasis in its wind-up")
	epoch.queue_free()
	foe.queue_free()


func _empower() -> void:
	var beepis := spawn("res://data/beepis.tres", Game.TEAM_BLUE, Vector3(0, 0, 20))
	var foe := spawn("res://data/glass.tres", Game.TEAM_RED, Vector3(3, 0, 20))
	var e := beepis.data.abilities[2] as AbilityData
	check(e.kind == "empower", "Beepis E is the empower")
	AbilityRunner.execute(beepis, e, beepis.position)
	check(beepis.empower_ability == e and beepis.empower_time > 0.0, "empower is armed")
	beepis.start_dash(beepis.global_position + Vector3.RIGHT * 3.0, 10.0)
	beepis.order_attack_move(foe.global_position)
	check(beepis._order_after_dash != null, "attack-move buffered during dash")
	beepis.die(null)
	beepis._respawn()
	check(beepis._order_after_dash == null and beepis.attack_move_dest == null and beepis._attack_move_pick == null,
			"respawn discards the old dash order")
	check(beepis.empower_ability == null and beepis.empower_time <= 0.0 and beepis.bonus_next_attack == 0.0,
			"death clears an unused empower")
	check(beepis._empower_landing.is_empty(), "death clears queued empower landings")
	# A ranged empowered shot that never lands must not hand its on-hit to a later attack.
	AbilityRunner.execute(beepis, e, beepis.position)
	beepis._release_attack(foe)
	check(beepis._empower_landing.is_empty(), "a ranged empowered shot carries its own on-hit instead of queueing it")
	var shot: Projectile = null
	for n in get_children():
		if n is Projectile:
			shot = n
	check(shot != null and shot.empower_ability == e, "the shot holds the empower ability")
	if shot != null:
		shot.queue_free()
	check(beepis._empower_landing.is_empty(), "a fizzled shot leaves nothing for the next attack")
	beepis.queue_free()
	foe.queue_free()


func _debuffs() -> void:
	var victim := spawn("res://data/glass.tres", Game.TEAM_RED, Vector3(0, 0, -20))
	var foe := spawn("res://data/epoch.tres", Game.TEAM_BLUE, Vector3(3, 0, -20))
	victim.apply_sight_cap(2.0, 10.0)
	victim.apply_shred(0.1, 3, 5, 10.0)
	victim.apply_item_burn(30.0, 10.0, foe)
	victim.apply_lifesteal_buff(0.2, 10.0, 0.1)
	victim.apply_grounded(10.0)
	victim.start_scatter(10.0)
	victim.queue_phase(1.0, 3.0)
	victim.apply_mark(foe, 10.0)
	victim.apply_brand(10.0)
	victim.hunted_by = foe
	victim.hunted_time = 10.0
	victim.flock_by = foe
	victim.flock_stacks = 2
	victim.flock_time = 10.0
	victim.blind_time = 10.0
	victim.apply_damage_cut(0.3, 10.0)
	victim.die(foe)
	check(victim.sight_cap_time == 0.0, "death clears sight cap")
	check(victim.shred_time == 0.0 and victim.shred_stacks == 0, "death clears armor shred")
	check(victim.item_burn_time == 0.0, "death clears item burns")
	check(victim.surge_time == 0.0 and victim.surge_hp_cost == 0.0 and victim.surge_lifesteal == 0.0, "death clears a lifesteal surge without its health cost")
	check(victim.grounded_time == 0.0, "death clears Grounded")
	check(victim.scatter_time == 0.0, "death clears Scatter")
	check(victim._phase_at < 0.0 and victim._phase_secs == 0.0, "death clears a queued Shadow Flock phase")
	check(victim.mark_time == 0.0 and victim.marked_by == null, "death clears marks")
	check(victim.brand_time == 0.0, "death clears brands")
	check(victim.hunted_time == 0.0 and victim.hunted_by == null, "death clears Hunted")
	check(victim.flock_time == 0.0 and victim.flock_stacks == 0 and victim.flock_by == null, "death clears Flock Mark drones")
	check(victim.blind_time == 0.0, "death clears blind")
	check(victim.damage_cut_time == 0.0 and victim.damage_cut == 0.0, "death clears timed damage cuts")
	victim._respawn()
	check(victim.targetable, "a Voyager that died scattered respawns targetable")
	var hp_before := victim.hp
	for i in 10:
		victim._simulate(0.5)
	check(victim.hp >= hp_before, "no burn or surge cost resumes after respawn")
	victim.queue_free()
	foe.queue_free()
