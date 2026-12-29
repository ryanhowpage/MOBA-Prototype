extends Node3D

var c: Champion
var foes: Array[Champion] = []
var ally: Champion
var failures := 0

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func voyager(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.max_hp = 10000
	u.hp = u.max_hp
	u.armor = 0
	return u

func reset() -> void:
	c.cancel_dash()
	while not c.coupler.links.is_empty():
		c.coupler.remove(c, c.coupler.links.front())
	c.position = Vector3.ZERO
	c.talent_picks.clear()
	c.shield = 0.0
	c.max_hp = c.data.max_hp + 100
	ally.shield = 0.0
	ally.position = Vector3.BACK * 3
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	for i in foes.size():
		var u := foes[i]
		u.position = Vector3(i + 1, 0, 0)
		u.hp = u.max_hp
		u.tenacity = 0
		u.stun_time = 0
		u.root_until = 0
		u.airborne_until = 0
		u.slow_time = 0
		u._slow_durations.clear()
		u.belay_time = 0
		u.cc_immune_time = 0
		u.targetable = true
		u.knocked = false
	Game.match_time += 10

func pick(level: int, option: int) -> void:
	c.talent_picks[level] = option
	for k in c.ability_order:
		c._refresh_ability(k)

func link(a: int, b: int) -> void:
	CouplerKit.add_link(c, foes[a], foes[b])

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("coupler", Game.TEAM_BLUE)
	ally = voyager("glass", c.team)
	for i in 5:
		foes.append(voyager("glass", Game.TEAM_RED))
	test_links()
	test_slack()
	test_right_of_way()
	test_chain()
	test_buffer()
	test_drawbar()
	test_train()
	test_wall()
	test_snapshot()
	test_fog()
	print("Coupler smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))

func test_links() -> void:
	reset()
	link(0, 1)
	c.coupler.tick(c, 3)
	link(1, 0)
	check(c.coupler.links.size() == 1 and c.coupler.links.front().left == 4.0, "unordered pair refreshes to four seconds")
	link(1, 2)
	link(2, 3)
	link(3, 4)
	check(c.coupler.links.size() == 3 and CouplerKit.partners_of(foes[0]).is_empty(), "fourth pair evicts oldest")
	foes[4].position = Vector3.RIGHT * 20
	c.coupler.tick(c, 0)
	check(c.coupler.links.size() == 2, "distance breaks the link")
	foes[1].targetable = false
	c.coupler.tick(c, 0)
	check(c.coupler.links.size() == 1, "untargetable partner breaks the link")
	c.coupler.tick(c, 4)
	check(c.coupler.links.is_empty(), "links expire after four seconds")

func test_slack() -> void:
	reset()
	link(0, 1)
	link(1, 2)
	foes[0].apply_stun(2)
	check(is_equal_approx(foes[1].stun_time, 0.6) and foes[2].stun_time == 0, "external stun copies once to direct partner")
	check(foes[1].cc_by == c and foes[1].assist_marks.has(c), "E43 Slack credits Coupler for shared control")
	foes[0].apply_slow(0.3, 2)
	check(is_equal_approx(foes[1].slow_pct, 0.3) and is_equal_approx(foes[1].slow_time, 0.6), "copied slow keeps strength")
	foes[1].tenacity = 0.25
	foes[0].apply_root(2)
	check(is_equal_approx(foes[1].root_until - Game.match_time, 0.45), "copied root respects recipient tenacity")
	check(foes[1].cc_by == c and not foes[1].cc_was_stun, "E117 Slack root does not trigger stun effects")
	pick(10, 1)
	foes[1].tenacity = 0
	foes[0].apply_knockup(2)
	check(is_equal_approx(foes[1].airborne_until - Game.match_time, 0.9) and foes[2].airborne_until == 0, "Tight Links copies knock-up once at 45%, 15 points more than rank 1")
	c.ranks.Q = 4
	c._refresh_ability("Q")
	check(is_equal_approx(CouplerKit.share_of(c), 0.6), "Tight Links shares 60% at Hitch Chain's last rank")
	c.ranks.Q = 0
	c.talent_picks.clear()
	c._refresh_ability("Q")
	check(is_equal_approx(CouplerKit.share_of(c), 0.3), "Runaway Train's links share 30% before Hitch Chain is learned")
	foes[0].apply_silence(2)
	foes[0].take_damage(100, ally, Unit.DMG_KINETIC)
	check(foes[1].silence_time == 0 and foes[1].hp == foes[1].max_hp, "damage and silence stay on original target")
	foes[1].cc_immune_time = 2
	foes[1].stun_time = 0
	foes[0].apply_stun(1)
	check(foes[1].stun_time == 0 and c.coupler.links.is_empty(), "immunity breaks links before a copy")

## Right Of Way: 3 s of moving readies one attack that rams its target back.
func test_right_of_way() -> void:
	reset()
	var p: PassiveData = c.data.passive
	check(not Minion.collides_with_minions(c) and Minion.collides_with_minions(ally), "Coupler walks through minions and others don't")
	RightOfWay.tick(c, 1.0)
	c.way_time = 0.0
	RightOfWay.tick(c, 5.0)
	check(c.way_time == 0.0, "standing still builds nothing")
	for i in 2:
		c.position.x += 0.1
		RightOfWay.tick(c, 1.4)
	check(not RightOfWay.ready(c), "2.8 s of moving is not enough")
	c.knocked = true
	c.position.x += 0.1
	RightOfWay.tick(c, 1.0)
	c.knocked = false
	check(not RightOfWay.ready(c), "being knocked around doesn't count")
	c.position.x += 0.1
	RightOfWay.tick(c, 1.0)
	check(RightOfWay.ready(c), "3 s of moving readies the ram")
	c.position = Vector3.ZERO
	var tower := Unit.new()
	tower.is_structure = true
	tower.team = Game.TEAM_RED
	RightOfWay.prepare_attack(c, tower)
	check(RightOfWay.ready(c) and c.bonus_next_attack == 0.0, "a structure doesn't use the ram up")
	tower.free()
	c.way_time = 0.0
	c._release_attack(foes[0])
	var plain := foes[0].max_hp - foes[0].hp
	check(not foes[0].knocked, "a plain attack doesn't move its target")
	foes[0].hp = foes[0].max_hp
	c.way_time = p.ram_ready_time
	c.level = 3
	c._release_attack(foes[0])
	check(is_equal_approx(foes[0].max_hp - foes[0].hp, plain + 40.0), "the ram adds 30 (+5 per level) kinetic damage")
	check(foes[0].knocked and is_equal_approx(foes[0]._knock_target.x, 1.0 + p.ram_distance) and not RightOfWay.ready(c), "it knocks its target 1.5 m back, once")
	c.level = 1
	foes[1].belay_time = 2.0
	c.way_time = p.ram_ready_time
	c._release_attack(foes[1])
	check(not foes[1].knocked and not c.way_ramming, "a target that can't be moved stays put")


func test_chain() -> void:
	reset()
	var m := Minion.new()
	m.configure("melee", Game.TEAM_RED)
	add_child(m)
	m.position = Vector3.RIGHT * 1.0
	var hp := m.hp
	for i in foes.size():
		foes[i].position = Vector3.RIGHT * (4 + i)
	AbilityRunner.execute(c, c.abilities.Q, foes[0].position)
	for child in get_children():
		if child is Skillshot and not child.is_queued_for_deletion():
			child._process(0.5)
	check(m.hp == hp and foes[0].max_hp - foes[0].hp == 65, "Hitch Chain passes the minion and hits the first Voyager")
	check(CouplerKit.partners_of(foes[0]) == [foes[1]] and foes[1].slow_time == 0, "link forms with nearest other Voyager after the slow")
	m.queue_free()
	reset()
	for i in range(1, foes.size()):
		foes[i].position += Vector3.RIGHT * 15
	CouplerKit.hitch(c, foes[0])
	check(c.coupler.links.is_empty(), "isolated hit creates no link")
	pick(10, 0)
	check(c.abilities.Q.cast_range == 11, "Long Chain reaches eleven metres")

func test_buffer() -> void:
	reset()
	link(0, 1)
	link(1, 2)
	foes[2].position = Vector3.RIGHT * 8
	AbilityRunner.execute(c, c.abilities.W, c.position)
	check(is_equal_approx(c.shield, 150.0), "Buffer counts each nearby linked Voyager once and scales with bonus health (got %s)" % c.shield)
	c.shield = 0
	pick(15, 0)
	AbilityRunner.execute(c, c.abilities.W, c.position)
	check(is_equal_approx(c.shield, 190.0), "Heavy Buffer grants 60 extra per linked enemy plus health scaling (got %s)" % c.shield)
	c.shield = 0
	pick(15, 1)
	AbilityRunner.execute(c, c.abilities.W, c.position)
	check(ally.shield == 60, "Shared Buffer shields a nearby ally for 40%")
	ally.shield = 0
	c.heal_shield_power = 0.5
	AbilityRunner.execute(c, c.abilities.W, c.position)
	check(is_equal_approx(ally.shield, 90) and ally.assist_marks.has(c), "E46 Shared Buffer uses shield power and grants support credit")
	c.heal_shield_power = 0

func test_drawbar() -> void:
	reset()
	check(AbilityRunner.why_no_target(c, c.abilities.E, foes[0].position) != "", "Drawbar refuses without a link")
	foes[1].position = Vector3.RIGHT * 5
	link(0, 1)
	var rival := voyager("coupler", 2)
	CouplerKit.add_link(rival, foes[0], ally)
	var ally_hp := ally.hp
	AbilityRunner.execute(c, c.abilities.E, foes[0].position)
	c._tick_dash(1)
	check(ally.hp == ally_hp and not ally.knocked, "Drawbar skips allies linked by a third team")
	rival.coupler.remove(rival, rival.coupler.links.front())
	rival.free()
	check(foes[0].max_hp - foes[0].hp == 54 and foes[1].max_hp - foes[1].hp == 54, "Drawbar damages both endpoints")
	check(is_equal_approx(foes[0].stun_time, 0.5) and is_equal_approx(foes[1].stun_time, 0.15), "Drawbar stun spreads down the chain")
	check(foes[1].knocked and is_equal_approx(foes[1]._knock_target.x, 3), "partner pulled two metres")
	pick(20, 0)
	check(c.abilities.E.pull_distance == 3, "Hard Couple pulls three metres")
	pick(20, 1)
	check(c.abilities.E.cooldown == 12, "Quick Couple cuts cooldown by two")
	reset()
	link(0, 1)
	AbilityRunner.execute(c, c.abilities.E, foes[0].position)
	foes[0].targetable = false
	c.coupler.tick(c, 0.1)
	check(not c.dashing and foes[1].hp == foes[1].max_hp, "losing Drawbar target mid-dash cancels its impact")

func test_train() -> void:
	reset()
	foes[1].parry_time = 1
	foes[1].parry_stun = 0.5
	AbilityRunner.execute(c, c.abilities.R, Vector3.RIGHT * 20)
	check(c.is_stunned() and not c.dashing and c.coupler.train == null and c.coupler.grabbed.is_empty(), "E42 Parry stops the train before departure")
	check(foes[0].hp == foes[0].max_hp and not foes[0].is_stunned(), "E42 other passengers are unharmed")
	c.stun_time = 0
	reset()
	foes[0].belay_time = 2
	foes[1].cc_immune_time = 2
	AbilityRunner.execute(c, c.abilities.R, Vector3.RIGHT * 20)
	check(c.coupler.grabbed == [foes[2], foes[3], foes[4]], "train grabs nearest eligible three and skips displacement immunity")
	for i in 10:
		if c.dashing:
			c._tick_dash(0.1)
		for u in foes:
			if u.knocked:
				u._tick_knock(0.1)
	if c.dashing:
		c._tick_dash(0.001)
	check(is_equal_approx(c.position.x, 8) and foes[2].position.x > 5, "train drives eight metres and drags its passengers")
	check(foes[2].max_hp - foes[2].hp == 158 and foes[2].stun_time == 1 and c.coupler.links.size() == 2, "train applies end damage and stun then links in order")
	reset()
	pick(25, 1)
	AbilityRunner.execute(c, c.abilities.R, Vector3.RIGHT * 20)
	check(c.coupler.grabbed.size() == 4, "Full Freight grabs four")
	c.apply_stun(0.5)
	check(not c.dashing and c.coupler.train == null and foes[0].stun_time == 1, "stunning the driver ends the train immediately")
	pick(25, 0)
	check(c.abilities.R.cast_range == 11 and c.abilities.R.duration == 1.25, "Through Train extends distance and time")

func test_wall() -> void:
	reset()
	# The driver can cross his team's barrier. A passenger on the other
	# side hits it and stays there for the end-of-drive stun.
	var wall := Construct.new()
	wall.kind = "fence"
	wall.team = c.team
	wall.a = Vector3(3, 0, -5)
	wall.b = Vector3(3, 0, 5)
	wall._up = true
	Construct.barriers.append(wall)
	AbilityRunner.execute(c, c.abilities.R, Vector3.RIGHT * 20)
	for i in 12:
		if c.dashing:
			c._tick_dash(0.1)
		for u in foes:
			if u.knocked:
				u._tick_knock(0.1)
	check(is_equal_approx(c.position.x, 8.0) and foes[0].position.x < 3 and foes[0].stun_time > 0, "blocked passenger stays at wall and takes end stun")
	Construct.barriers.erase(wall)
	wall.free()

func test_snapshot() -> void:
	reset()
	link(0, 1)
	var net := DedicatedServer.new()
	var client := ClientWorld.new()
	c.set_meta("net_id", 41)
	foes[0].set_meta("net_id", 42)
	foes[1].set_meta("net_id", 43)
	var pairs := net._coupler_state(-1)
	var replica := voyager("coupler", c.team)
	replica.puppet = true
	replica.set_meta("net_id", 41)
	client._units = {41: replica, 42: foes[0], 43: foes[1]}
	client._apply_coupler(pairs)
	check(CouplerKit.links_of(replica).size() == 1 and replica.coupler.links[0].a == foes[0] and replica.coupler.links[0].left == 4, "client restores chain endpoints and remaining lifetime")
	client._apply_coupler([])
	check(CouplerKit.links_of(replica).is_empty(), "client removes absent links")
	net.free()
	client.free()


## Chains between visible enemies show even when Coupler is hidden (fog) or
## unknown to this client; victim-side events route by the victim.
func test_fog() -> void:
	reset()
	c.talent_picks = {10: 0, 25: 1}
	c._refresh_ability("Q")
	c._refresh_ability("R")
	check(AbilityText.describe(c.base_abilities.Q, c, 1).contains("11 m"), "Hitch Chain shows its talented range")
	check(AbilityText.describe(c.base_abilities.R, c, 1).contains("Grab up to 4"), "Runaway Train shows its talented target cap")
	link(0, 1)
	CouplerFx.ensure_drawer()
	var drawer: Node = CouplerFx._drawer
	check(drawer != null and drawer.get_parent() == self, "chain drawer lives in the world, not on Coupler")
	c.visible = false
	check(drawer != null and drawer.is_visible_in_tree(), "hiding Coupler leaves the chains drawable")
	c.visible = true
	var net := DedicatedServer.new()
	var client := ClientWorld.new()
	c.set_meta("net_id", 51)
	foes[0].set_meta("net_id", 52)
	foes[1].set_meta("net_id", 53)
	client._units = {52: foes[0], 53: foes[1]}
	client._apply_coupler(net._coupler_state(-1))
	check(CouplerFx.orphan_links.size() == 1 and CouplerFx.orphan_links[0].a == foes[0], "client keeps a chain whose Coupler it hasn't seen")
	check(CouplerFx.all_links().size() == 2, "drawer draws Coupler's own links and the orphan")
	client._apply_coupler([])
	check(CouplerFx.orphan_links.is_empty(), "orphan chains clear with the next snapshot")
	check(CouplerFx.is_target_passive({"st": "passive:coupler", "pe": "slack"}) and not CouplerFx.is_target_passive({"st": "passive:coupler", "pe": "train_grab"}), "Slack copies route by the victim")
	check(load("res://data/coupler.tres").abilities.all(func(a): return a.deals_damage() == (a.key != "W")), "Hitch Chain, Drawbar and Runaway Train count as damaging")
	net.free()
	client.free()
