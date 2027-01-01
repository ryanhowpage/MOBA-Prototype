extends KitCase
## Redshift: Blur's speed and the image it sends running, Recall Image to it,
## the talents, what a client works out and where the bot sends it.
##   godot --headless --path . res://tests/redshift_smoke.tscn


func _init() -> void:
	id = "redshift"


func img() -> Afterimage:
	return Afterimage.live_of(c)


func clear() -> void:
	if img() != null:
		img().die(null)
	fresh()


func tests() -> void:
	test_blur()
	test_standing_image()
	test_recall()
	test_stopped()
	test_talents()
	test_online()
	test_bot()


func test_blur() -> void:
	var a: AbilityData = c.abilities.W
	check(c.kit is RedshiftKit and near(a.move_speed_pct, 0.2, 0.001) and near(a.at_rank(4).move_speed_pct, 0.35, 0.001) and near(a.at_rank(4).cooldown, 9.0), "20 to 35% move speed, 9 s at rank 4")
	check(not "{" in AbilityText.effect(a, 1) and "0.4 s" in AbilityText.effect(a, 1), "the tooltip has its numbers")
	clear()
	var slow := c.current_move_speed()
	c.shield = 100.0
	c.cast("W", Vector3(9, 0, 0))
	check(near(c.current_move_speed(), slow * 1.2, 0.05), "she is 20% faster")
	check(img() != null and img().is_twin(), "with no image standing, one steps out of her")
	run(0.1)
	check(near(img().hp, c.hp, 1.0) and near(img().shield, c.shield, 1.0) and img().unit_name == c.unit_name, "with her name, health and shield")
	run(0.4)
	check(not img().is_twin() and img().shield == 0.0, "for the first 0.4 s")
	run(0.5)
	check(near(img().global_position.x, slow * 1.2, 0.2) and near(c.global_position.x, 0.0, 0.1), "it runs to the cursor at her speed (%.1f m in 1 s)" % img().global_position.x)
	run(1.1)
	check(img() == null and c.haste_time <= 0.0, "both end after 2 s")


func test_standing_image() -> void:
	clear()
	c.cast("Q", Vector3(4, 0, 0))
	run(0.4)
	check(img() != null and near(img().global_position.x, 0.0, 0.1), "Slip leaves one where she started")
	c.cast("W", Vector3(0, 0, 9))
	run(1.8)
	check(img() != null and img().global_position.z > 5.0 and near(img().global_position.x, 0.0, 0.2), "Blur sends that one, for its own 2 s")
	foe.global_position = img().global_position + Vector3(1, 0, 0)
	strike(foe, img())
	check(img() == null, "and one hit still breaks it")


func test_recall() -> void:
	clear()
	c.cast("W", Vector3(9, 0, 0))
	run(1.5)
	var there := img().global_position
	check(c.cast("E", Vector3.ZERO) and near(c.global_position.x, there.x, 0.2) and there.x > 5.0, "Recall Image swaps with it out there")
	run(0.5)
	check(img() != null and near(img().global_position.x, 0.0, 0.3), "and then it stands where she was")


func test_stopped() -> void:
	clear()
	c.apply_stun(1.0)
	check(not c.cast("W", Vector3(9, 0, 0)) and img() == null, "a stun stops the cast")
	clear()
	c.cast("W", Vector3(9, 0, 0))
	run(0.5)
	c.apply_stun(0.5)
	run(0.3)
	check(img().global_position.x > 3.0, "stunned after it, the image runs on")
	c.die(foe)
	run(0.05)
	check(img() == null, "her death ends it")


func test_talents() -> void:
	talent(15, 1)
	clear()
	c.cast("W", Vector3(30, 0, 0))
	run(2.8)
	check(img() != null and c.haste_time > 0.0, "Long Blur: both last 3 s")
	run(0.3)
	check(img() == null, "and no longer")
	talent(15, 0)
	clear()
	var rate := c.current_attack_speed()
	c.cast("W", Vector3(9, 0, 0))
	check(near(c.current_attack_speed(), rate * 1.3, 0.05) or c.current_attack_speed() > rate, "Hot Blur attacks faster")
	talent(0, 0)


func test_online() -> void:
	var copy := Afterimage.new()
	copy.setup_puppet(Game.TEAM_RED, c.data, "Redshift", 2.0)
	copy.puppet = true
	add_child(copy)
	copy._measure(0.02)
	check(not copy.is_twin(), "a client's image that stands is no twin")
	for i in 3:
		copy.global_position.x += 0.1
		copy._measure(0.02)
	check(copy.is_twin() and near(copy._pace, 5.0, 0.1), "one that starts to run is, and it runs its legs")
	Game.match_time += 0.5
	copy.global_position.x += 0.1
	copy._measure(0.02)
	check(not copy.is_twin(), "until 0.4 s have passed")
	copy.free()


func test_bot() -> void:
	var ai := bot()
	clear()
	foe.global_position = Vector3(7, 0, 0)
	ai.enemy = foe
	check(c.kit.bot(ai, 1.0) and img()._run_dir.x < -0.9, "going in, the bot sends it the other way")
	clear()
	foe.global_position = Vector3(5, 0, 0)
	ai.enemy = foe
	c.hp = 0.1 * c.max_hp
	check(c.kit.bot_urgent(ai) and img()._run_dir.x > 0.9, "getting out, it runs at the enemy")
	check(c.kit.bot_keeps(ai, "W"), "and only the kit decides about Blur")
