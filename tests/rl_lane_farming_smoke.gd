extends Node

const Agent := preload("res://core/rl_lane_controller.gd")
const Scene := preload("res://tests/rl_lane.gd")
var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.presentation = false
	var world := Scene.LaneWorld.new()
	add_child(world)
	world.start([Agent.roster.flashpoint, Agent.roster.rivet], 17)
	var c: Champion = world.champions[0]
	var bot: BotAI = world.bots[0]
	var agent := Agent.new()
	agent.weights = JSON.parse_string(FileAccess.get_file_as_string(Agent.WEIGHTS))
	agent.bind_episode(bot, world.champions[1], false)
	c.global_position = Game.lanes[0].team_point(c.team, Game.lanes[0].length() * 0.5)
	c.order_level_ability("Q")
	c.skill_points = 0
	var m := Minion.new()
	m.configure("caster", 1)
	m.set_lane(Game.lanes[0])
	world.add_child(m)
	m.global_position = c.global_position + Vector3.RIGHT
	var ally := Minion.new()
	ally.configure("melee", 0)
	ally.set_lane(Game.lanes[0])
	world.add_child(ally)
	ally.global_position = m.global_position + Vector3.RIGHT * 0.5
	Game.vision.rebuild()
	check(not Game.can_see(c.team, agent.rival), "The rival is outside vision")
	bot.miss_last_hit_chance = 0.0
	ally.attack_target = m
	ally._windup_left = 0.5
	c._attack_cooldown = 1.0
	m.hp = bot._own_hit_damage(m) + 5.0
	agent.set_action({"order": 3})
	check(c.attack_target == null and bot.note == "last_hit_wait" and agent.no_effect.last_hit == 0, "Pending last hit waits and counts as a decision")
	c._attack_cooldown = 0.2
	ally.attack_target = null
	m.hp = 30.0
	agent.set_action({"order": 3})
	check(c.attack_target == m, "Commit to the pending target when ready")
	c.stop()
	bot.miss_last_hit_chance = 1.0
	agent.set_action({"order": 3})
	check(c.attack_target == null and agent.no_effect.last_hit == 1, "Fallback respects a rolled miss")
	Game.match_time += 3.0
	c._attack_cooldown = 1.0
	c.ranks.R = 1
	c.mana = c.max_mana
	check(c.can_cast("R") and c.can_cast("Q"), "Spells ready")
	agent.set_action({"order": 8})
	check(c.cooldowns.R == 0.0 and c.cooldowns.Q == 0.0 and agent.no_effect.R == 1, "R never farms or substitutes Q")
	agent.set_action({"order": 5})
	check(c.cooldowns.Q > 0.0 and agent.no_effect.Q == 0, "Q secures a minion without a visible rival")
	agent.set_action({"order": 5})
	check(agent.no_effect.Q == 1, "Q on cooldown counts as ineffective")
	var before := agent._score()
	c.cs += 1
	check(is_equal_approx(agent._score() - before, 0.2), "One own CS earns the configured bonus")
	c._attack_cooldown = 0.7
	Game.vision.rebuild()
	var seen: Array = agent.get_obs().obs
	check(is_equal_approx(seen[Agent.obs_names.find("attack_cd")], 0.7) and is_equal_approx(seen[Agent.obs_names.find("own_tower_hp")], 1.0), "Sees its attack cooldown and its own tower's health")
	var strong := Minion.new()
	strong.configure("caster", 1)
	strong.set_lane(Game.lanes[0])
	world.add_child(strong)
	strong.global_position = c.global_position + Vector3.LEFT
	m.hp = 20.0
	m.alive = true
	Game.vision.rebuild()
	agent.set_action({"order": 10})
	var low = c.attack_target
	agent.set_action({"order": 11})
	check(low == m and c.attack_target == strong, "Hits the weakest or the strongest minion in reach")
	c.stop()
	agent.set_action({"order": 1})
	var advancing = c.attack_move_dest
	agent.set_action({"order": 12})
	check(advancing != null and c.attack_move_dest == null and c.move_target != null and c.attack_target == null, "Steps up without attacking")
	c.stop()
	c.cooldowns.Q = 0.0
	c.mana = c.max_mana
	Game.match_time += 10.0
	bot._ability_delay = 0.0
	c._attack_cooldown = 1.0
	strong.global_position = c.global_position + Vector3.BACK * 30.0
	agent.rival.global_position = c.global_position + Vector3.LEFT * 4.0
	Game.vision.rebuild()
	check(agent._visible_rival(), "The rival is close")
	agent.set_action({"order": 13})
	check(c.cooldowns.Q > 0.0 and agent.no_effect.spell_hit == 0, "Takes a minion with a spell while the rival is close")
	agent.set_action({"order": 13})
	check(agent.no_effect.spell_hit == 0 and (c.attack_target == m or bot.note == "last_hit_wait"), "Last-hits as usual while no spell is ready")
	var r: Champion = agent.rival
	var second := Agent.new()
	second.weights = agent.weights
	second.bind_episode(world.bots[1], c, false)
	r.ranks.Q = 1
	r.mana = r.max_mana
	r.skill_points = 0
	r._attack_cooldown = 1.0
	ally.global_position = r.global_position + Vector3.RIGHT
	ally.hp = world.bots[1]._own_hit_damage(ally) + 5.0
	Game.vision.rebuild()
	second.set_action({"order": 13})
	check(r.cooldowns.Q > 0.0 and r._attack_cooldown == 0.0 and r.attack_target == ally, "An empowered attack is ready at once and takes the minion")
	second.free()
	c.stop()
	bot.note = ""
	agent.set_action({"order": 14})
	check(bot.note != "", "Leaves a moment to the normal bot: " + bot.note)
	c.stop()
	agent.weights.own_tower = -0.002
	before = agent._score()
	var tower: Tower = Game.lanes[0].structures[c.team][0]
	tower.hp -= 500.0
	check(is_equal_approx(agent._score() - before, -1.0), "Damage to the actor's own tower costs the configured amount")
	Game.lanes[0].structures[1 - c.team][0].hp -= 500.0
	check(is_equal_approx(agent._score() - before, -1.0), "Damage to the rival's tower doesn't")
	check(Agent.obs_names.size() == 87 + 2 * Agent.roster.size() and Agent.ACTIONS == ["hold", "advance", "retreat", "last_hit", "attack", "Q", "W", "E", "R", "recall", "hit_low", "hit_high", "step_up", "spell_hit", "normal"], "Lane schema")
	agent.free()
	get_tree().quit(1 if failures else 0)
