extends Node3D

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	return c


func shoot(c: Champion, target: Champion) -> Projectile:
	c._release_attack(target)
	var shots := get_children().filter(func(n): return n is Projectile and not n.is_queued_for_deletion())
	return shots.back()


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("strafe", Game.TEAM_BLUE)
	var t := voyager("glass", Game.TEAM_RED)
	t.position = Vector3.RIGHT * 2.0
	t.hp = 100000.0
	t.armor = 0.0
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	var ward := Ward.new()
	ward.configure(t.team, t, load("res://data/items/scout_ward.tres"))
	var ward_hp := ward.hp
	ward.take_damage(c.attack_damage, c)
	StrafeKit.landed(c, ward, "R", true)
	check(ward.hp == ward_hp - 1, "a true shot removes one ward hit point")
	ward.free()
	var first := shoot(c, t)
	var second := shoot(c, t)
	var third := shoot(c, t)
	check([first.strafe_gun, second.strafe_gun, third.strafe_gun] == ["R","L","R"], "attacks alternate from Right")
	check(is_equal_approx(first.damage, c.attack_damage * 1.15) and is_equal_approx(second.damage, c.attack_damage), "Right supplies 15% KIN, Left does base damage")
	second._process(1.0)
	first._process(1.0)
	third._process(1.0)
	check(t.shred_stacks == 1, "only Left shreds across out-of-order impacts")
	for i in 12:
		shoot(c,t)._process(1.0)
	check(t.shred_stacks == 5, "base shred cap is five")
	c.talent_picks[15] = 1
	for i in 6:
		shoot(c,t)._process(1.0)
	check(t.shred_stacks == 7, "Wide Shred raises the cap to seven")
	c._attack_cooldown = 1.0
	var next := c.strafe_next_gun
	check(c.cast("Q", c.position + Vector3.RIGHT * 2.8), "Slide Step casts")
	c._tick_dash(1.0)
	var both := shoot(c,t)
	check(c._attack_cooldown == 0 and both.strafe_gun == "both" and c.strafe_next_gun == next and is_equal_approx(both.damage, c.attack_damage * 1.45), "Slide Step resets attack and reloads both without advancing")
	both._process(1.0)
	shoot(c,t)._process(1.0)
	check(c.strafe_tally == 1 and is_equal_approx(c.strafe_slide_ready - Game.match_time, 4.0), "post-slide hit grants one Tally with a four-second lockout")
	Game.match_time += 5.0
	shoot(c,t)._process(1.0)
	check(c.strafe_tally == 1, "a late attack misses the slide window")
	c.on_takedown(t)
	c.on_assist(t)
	check(c.strafe_tally == 7, "kill and assist each grant three")
	StrafeKit.grant_tally(c, 1000)
	check(c.strafe_tally == 120 and is_equal_approx(c.attack_damage, 53.0 + 72.0) and is_equal_approx(c.attack_speed, 0.70 * 1.48), "Tally caps and grants permanent attack stats")
	c.strafe_next_gun = "R"
	t.armor = 100.0
	t.shred_stacks = 0
	var before := t.hp
	var true_round := shoot(c,t)
	true_round._process(1.0)
	check(is_equal_approx(before - t.hp, true_round.damage * 0.5 + t.max_hp * 0.04), "unlocked Right adds four percent max health as true damage")
	c.cast("W",c.position)
	c.cooldowns.Q = 2.0
	c.order_move(c.position + Vector3.FORWARD * 3.0)
	c._attack_cooldown = 0.0
	var origin := c.position
	c._tick_combat(0.1)
	var moving_shots := get_children().filter(func(n): return n is Projectile and not n.is_queued_for_deletion())
	check(moving_shots.size() == 1 and c.position.distance_to(origin) > 0.1 and c.move_target != null, "Hot Mags fires without interrupting movement")
	if not moving_shots.is_empty():
		moving_shots[0]._process(1.0)
	check(is_equal_approx(c.cooldowns.Q,1.5), "Hot Mags hit refunds half a second")
	c.position = Vector3.ZERO
	t.position = Vector3.RIGHT * 2.0
	StrafeKit.pin(c,t,c.abilities.E,Vector3.RIGHT)
	t._tick_knock(1.0)
	check(is_equal_approx(t.position.x,4.5) and t.stun_time == 0.0, "Pin Down knocks 2.5 m without stunning in open space")
	c.position.x = Game.map_half.x - 4.0
	t.position.x = Game.map_half.x - 1.5
	c.strafe_tally = 30
	StrafeKit.pin(c,t,c.abilities.E,Vector3.RIGHT)
	StrafeKit.pin(c,t,c.abilities.E,Vector3.RIGHT)
	check(t.stun_time > 1.2 and c.strafe_tally == 31, "wall pins stun and only grant Tally once per window")
	c.recalculate_stats()
	var kin := c.attack_damage
	var move := c.current_move_speed()
	c.cast("R",c.position)
	check(is_equal_approx(c.attack_damage,kin + 35.0) and is_equal_approx(c.current_move_speed(),move * 1.2), "Overclock grants KIN and move speed")
	c.cooldowns.Q = 0
	c.mana = c.max_mana
	c.cast("Q",c.position + Vector3.LEFT)
	check(is_equal_approx(c.cooldowns.Q,2.5) and c.stealthed and is_equal_approx(c.phase_until-Game.match_time,1.0), "Overclock halves Slide Step cooldown and grants one second of camouflage")
	c._tick_dash(1.0)
	t.position = c.position + Vector3.LEFT
	c.order_move(c.position + Vector3.LEFT * 3.0)
	c._attack_cooldown = 0.0
	c._tick_combat(0.1)
	check(c.strafe_camouflaged and c._attack_cooldown <= 0.0, "Hot Mags preserves Slide Step camouflage while moving")
	check(shoot(c,t).strafe_gun == "both" and shoot(c,t).strafe_gun == "both" and not c.stealthed,"Overclock fires both guns repeatedly and shooting breaks camouflage")
	c.talent_picks[25] = 1
	c._refresh_ability("R")
	var end: float = c.timed_stats.twin_overclock.until
	c.on_assist(t)
	check(is_equal_approx(c.timed_stats.twin_overclock.until,end + 4.0),"Endless Mag extends Overclock once per assist")
	# Register the distant target first to check geometric order.
	c.position = Vector3.ZERO
	t.position = Vector3.RIGHT * 4.0
	var front := voyager("beepis", Game.TEAM_RED)
	front.position = Vector3.RIGHT * 2.0
	t.hp = 1000
	front.hp = 1000
	var shot := Skillshot.new()
	shot.setup(c, Vector3.RIGHT, 50.0, 26.0, 5.5, 0.6, c.abilities.E)
	add_child(shot)
	shot._process(1.0)
	check(front.hp < 1000 and t.hp == 1000, "Pin Down hits the nearest enemy across a full-frame sweep")
	var pierce: AbilityData = c.abilities.E.duplicate()
	pierce.pierce = true
	var bolt := Skillshot.new()
	bolt.setup(c, Vector3.RIGHT, 50.0, 26.0, 5.5, 0.6, pierce)
	add_child(bolt)
	var front_before := front.hp
	bolt._process(1.0)
	check(front.hp < front_before and t.hp < 1000, "Bolt Cutter pierces both enemies")
	var tally := c.strafe_tally
	next = c.strafe_next_gun
	c.die(t)
	check(c.strafe_tally == tally and c.strafe_next_gun == next and not c.timed_stats.has("twin_overclock"),"death keeps permanent Tally and next gun but ends combat buffs")
	_attack_move_checks()
	print("Strafe kit failures: ", failures)
	get_tree().quit(1 if failures else 0)


## Attack-move during Hot Mags: she walks on and shoots, then stands at the end.
func _attack_move_checks() -> void:
	for n in get_children():
		n.free()
	Game.reset()
	Game.world = self
	var c := voyager("strafe", Game.TEAM_BLUE)
	var foe := voyager("keel", Game.TEAM_RED)
	c.global_position = Vector3.ZERO
	foe.global_position = Vector3(1.5, 0.0, 2.0)
	foe.max_hp = 100000.0
	foe.hp = foe.max_hp
	c.ranks["W"] = 1
	c._refresh_ability("W")
	c.order_attack_move(Vector3(2.5, 0.0, 0.0))
	_walk(c, 0.4)
	check(c.attack_target == foe and c.position.x < 0.1, "without Hot Mags an attack-move stops to shoot")
	c.cast("W", c.position)
	c._attack_cooldown = 0.0
	var shots := _walk(c, 0.5)
	check(c.position.x > 1.0 and shots == 1 and c.attack_target == null, "Hot Mags attack-move walks on and shoots")
	_walk(c, 1.0)
	check(absf(c.position.x - 2.5) < 0.1 and c.attack_target == foe, "at the end of the walk she stands and keeps attacking")
	c.order_attack_move(Vector3(-2.5, 0.0, 0.0))
	c.start_phase(1.0)
	c.strafe_camouflaged = true
	c._attack_cooldown = 0.0
	shots = _walk(c, 0.1)
	check(shots == 1 and not c.strafe_camouflaged and c.position.x < 2.4, "an attack-move shoots out of camouflage without stopping")
	Game.match_time += 10.0
	_walk(c, 0.3)
	check(c.attack_target == foe, "attack-move stops to shoot again once Hot Mags ends")


## Runs `c` for `seconds` and returns how many shots she fired.
func _walk(c: Champion, seconds: float) -> int:
	var shots := 0
	for i in roundi(seconds * 60.0):
		Game.match_time += 1.0 / 60.0
		c._simulate(1.0 / 60.0)
		for n in get_children():
			if n is Projectile:
				shots += 1
				n.free()
	return shots
