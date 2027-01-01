extends Node3D
## Wiretap (abilities/kits/wiretap_kit.gd): what it records and what it can't,
## every ultimate Playback can copy cast by Wiretap itself, its other abilities
## and talents, death and stuns in the middle of each, and what clients are sent.
## `-- audit` also casts each ultimate with its owner and prints both, side by side.

const STEP := 1.0 / 60.0
## Seconds each copied ultimate gets to do its work.
## Ultimates that show in the attacks that follow.
const BY_ATTACK := ["stoker", "torque", "strafe", "vela"]
const LONGEST := 5.0
const SPEEDUP := 15.0

var failures := 0
var c: Champion
var kit: WiretapKit
var ally: Champion
var foe: Champion
var foe2: Champion
var seen := []


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50)
	u.global_position = at
	u.max_hp = 4000.0
	u.hp = u.max_hp
	u.mana = u.max_mana
	return u


func learn(u: Champion, rank: int) -> void:
	for k in u.ability_order:
		u.ranks[k] = mini(rank, 3) if k == "R" else rank
		u._refresh_ability(k)


## One simulated stretch without frames: units and everything in the world.
func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		Game.match_time += STEP
		for u in get_children():
			if u is Champion:
				u._simulate(STEP)
				if u.clocks != null:
					u.clocks.tick(u, STEP)
			elif u.has_method("_process") and not u.is_queued_for_deletion():
				u._process(STEP)
		t += STEP


func clear(u: Champion, at: Vector3) -> void:
	u.global_position = at
	u.cleanse(0.0)
	u.hp = u.max_hp
	u.mana = u.max_mana
	u.shield = 0.0
	u.alive = true
	u.stun_time = 0.0
	u.silence_time = 0.0
	u.sight_cap_time = 0.0
	u._hastes.clear()
	u.haste_time = 0.0
	u.dashing = false
	u.knocked = false
	u.taunt_time = 0.0
	u.fright_time = 0.0
	u.root_until = 0.0
	u.hp_regen = 0.0
	u.move_target = null
	u.attack_target = null
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0


func reset() -> void:
	kit.died(null)
	kit._end_live()
	for n in get_children():
		if not n is Champion:
			n.free()
	clear(c, Vector3.ZERO)
	clear(ally, Vector3(-3, 0, 3))
	clear(foe, Vector3(5, 0, 0))
	clear(foe2, Vector3(20, 0, 20))
	kit.recordings.clear()
	kit.active = 0
	kit.fast_until = 0.0
	kit.bite = false
	kit.bite_ready_at = 0.0
	kit._pressed_at = -1.0
	kit._is_bot = false
	kit.tick(STEP)
	seen.clear()


func talents(names: Array) -> void:
	c.level = 25
	c.talent_picks.clear()
	for t in c.data.talents.size():
		for i in c.data.talents[t].options.size():
			if c.data.talents[t].options[i].display_name in names:
				c.talent_picks[c.data.talents[t].level] = i
	c.recalculate_stats()
	learn(c, 4)
	kit.tick(STEP)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	set_process(false)
	Game.fx.connect(func(kind: String, unit, at: Vector3, info: Dictionary) -> void:
		seen.append({"kind": kind, "unit": unit, "at": at, "info": info}))
	c = voyager("wiretap", Game.TEAM_BLUE, Vector3.ZERO)
	kit = c.kit
	ally = voyager("glass", Game.TEAM_BLUE, Vector3(-3, 0, 3))
	foe = voyager("corona", Game.TEAM_RED, Vector3(5, 0, 0))
	foe2 = voyager("rime", Game.TEAM_RED, Vector3(20, 0, 20))
	for u in [c, ally, foe, foe2]:
		learn(u, 4)
		u.set_process(false)
	test_list()
	test_recording()
	test_sound_bite()
	test_copies()
	test_playback()
	test_two_tracks()
	test_say_again()
	test_busy_signal()
	test_noise()
	test_fast_forward()
	test_cut_short()
	test_online()
	test_interrupted()
	test_borrowing_online()
	test_breakout()
	test_second_gemini()
	test_bots()
	await test_every_ultimate()
	print("Wiretap smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func tape(k: WiretapKit) -> String:
	return ",".join(k.recordings)


func moments(what: String) -> Array:
	return seen.filter(func(e): return e.kind == "kit" and e.info.name == what)


# --------------------------------------------------------------- recording

func test_list() -> void:
	var missing := []
	for path in DirAccess.get_files_at("res://data"):
		if not path.ends_with(".tres"):
			continue
		var d = load("res://data/" + path)
		if d is ChampionData and WiretapKit.can_record(d.id()) == (d.id() == "wiretap"):
			missing.append(d.id())
	check(missing.is_empty(), "every Voyager's ultimate but Wiretap's own can be recorded: %s" % [missing])
	var wrong := []
	for id in WiretapKit.CAN_RECORD:
		var a := WiretapKit.ultimate_of(id)
		if a == null or a.key != "R" or AbilityIcons.by_id(WiretapKit.icon_of(id)) == null or not FxCatalog.RECIPES.has(WiretapKit.owner_of(id) + ":" + WiretapKit.key_of(id)):
			wrong.append(id)
	check(wrong.is_empty(), "each of the %d recordings has its ultimate, icon and effects: %s" % [WiretapKit.CAN_RECORD.size(), wrong])


func test_recording() -> void:
	reset()
	check(c.abilities.R.is_kit() and c.abilities.R.display_name == "Playback", "nothing on tape: R is its own")
	foe.cast("Q", Vector3(8, 0, 0))
	check(kit.recordings.is_empty(), "a basic ability isn't recorded")
	foe.global_position = Vector3(14.5, 0, 0)
	foe.cast("R", foe.global_position)
	check(kit.recordings.is_empty(), "an ultimate 14.5 m away isn't recorded")
	reset()
	foe.global_position = Vector3(13.5, 0, 0)
	foe.cast("R", foe.global_position)
	check(tape(kit) == "corona", "an ultimate 13.5 m away is recorded")
	var told := moments("passive")
	check(told.size() == 1 and told[0].unit == foe and told[0].info.n == WiretapKit.CAN_RECORD.find("corona") and told[0].info.dur == 3.0, "the recorded enemy gets a reel for 3 s")
	check(c.abilities.R.kind == "area" and FxCatalog.key_for(c, c.abilities.R) == "corona:R" and c.abilities.R.get_meta(&"icon_id") == "corona_r", "R becomes the recording, with its owner's look")
	check(kit.plate_text() == "Supernova", "both teams can read what is on tape")
	foe2.global_position = Vector3(5, 0, 5)
	foe2.cast("R", Vector3.ZERO)
	check(tape(kit) == "rime" and c.abilities.R.kind == "area" and c.abilities.R.radius == 3.0, "the newest ultimate replaces the old one")
	reset()
	ally.cast("R", Vector3(6, 0, 0))
	check(kit.recordings.is_empty(), "an ally's ultimate isn't recorded")
	var real = Game.vision
	Game.vision = Blind.new()
	foe.cast("R", foe.global_position)
	check(kit.recordings.is_empty(), "an ultimate out of sight isn't recorded")
	Game.vision = real
	reset()
	# Thrum has an ultimate for each brood and Sharkbite one for each form.
	for i in 3:
		var thrum := voyager("drone_druid", Game.TEAM_RED, Vector3(4, 0, 0))
		learn(thrum, 3)
		thrum.set_process(false)
		DroneDruidKit.shift(thrum, i)
		kit.recordings.clear()
		thrum.cast("R", Vector3.ZERO)
		check(tape(kit) == "drone_druid:R%d" % (i + 1), "Thrum's brood %d is recorded as itself: %s" % [i + 1, tape(kit)])
		kit.tick(STEP)
		check(c.abilities.R.kind == DroneDruidKit.SPAWN_KINDS[i], "and plays as itself")
		thrum.free()
	reset()
	var shark := voyager("sharkbite", Game.TEAM_RED, Vector3(2, 0, 0))
	learn(shark, 3)
	shark.set_process(false)
	shark.cast("R", Vector3.ZERO)
	check(tape(kit) == "sharkbite", "Blood Trail is recorded: %s" % tape(kit))
	shark.shark.form(shark, "jarvis")
	for k in shark.cooldowns:
		shark.cooldowns[k] = 0.0
	shark.cast("R", Vector3.ZERO)
	check(tape(kit) == "sharkbite:CR", "and Last Bite, from Jarvis: %s" % tape(kit))
	shark.free()
	# Zerus and Thrum cast theirs too often to push anything out.
	reset()
	var zerus := voyager("zerus", Game.TEAM_RED, Vector3(4, 0, 0))
	learn(zerus, 3)
	zerus.set_process(false)
	kit.record("corona")
	zerus.cast("R", Vector3.ZERO)
	check(tape(kit) == "corona", "Phase Change leaves a held recording alone")
	kit.recordings.clear()
	zerus.cooldowns.R = 0.0
	zerus.zerus.pending.clear()
	zerus.cast("R", Vector3.ZERO)
	check(tape(kit) == "zerus", "but fills an empty tape: %s" % tape(kit))
	zerus.free()
	# A Wiretap records the ultimate another Wiretap plays.
	reset()
	var other := voyager("wiretap", Game.TEAM_RED, Vector3(4, 0, 0))
	learn(other, 3)
	other.set_process(false)
	for id in ["corona", "epoch", "sharkbite:CR", "drone_druid:R3", "stoker"]:
		kit.recordings.clear()
		other.kit.died(null)
		other.kit._end_live()
		clear(other, Vector3(2, 0, 0))
		other.kit.recordings.assign([id])
		other.kit._sync_slot()
		other.cast("R", Vector3.ZERO)
		check(tape(kit) == id, "an enemy Wiretap's %s is recorded as the original: %s" % [id, tape(kit)])
	other.free()


class Blind extends RefCounted:
	func is_visible_to(_team, _u) -> bool:
		return false


## What `foe` loses to one Say Again and its repeat, with or without a bite.
func say_again_deals(with_bite: bool) -> float:
	reset()
	foe.armor = 0.0
	foe.energy_resist = 0.0
	c.ability_power = 100.0
	kit.bite = with_bite
	c.cast("Q", foe.global_position)
	run(2.2)
	var lost := foe.max_hp - foe.hp
	c.recalculate_stats()
	foe.recalculate_stats()
	foe.max_hp = 4000.0
	return lost


func test_sound_bite() -> void:
	reset()
	foe.global_position = Vector3(14.5, 0, 0)
	foe.cast("Q", Vector3(20, 0, 0))
	check(not kit.bite, "a basic ability 14.5 m away leaves no Sound Bite")
	reset()
	ally.cast("Q", Vector3(6, 0, 0))
	check(not kit.bite, "an ally's leaves none")
	var real = Game.vision
	Game.vision = Blind.new()
	foe.cast("Q", foe.global_position)
	check(not kit.bite, "one out of sight leaves none")
	Game.vision = real
	for key in ["Q", "W", "E"]:
		reset()
		foe.cast(key, foe.global_position)
		check(kit.bite and moments("bite").size() == 1 and moments("bite")[0].unit == foe and kit.counter_text() == "1", "an enemy's %s leaves a Sound Bite" % key)
	foe2.global_position = Vector3(6, 0, 3)
	foe2.cast("Q", Vector3(9, 0, 0))
	check(moments("bite").size() == 1, "Wiretap holds one")
	kit.bite = false
	clear(foe2, Vector3(6, 0, 3))
	Game.match_time += 5.8
	foe2.cast("Q", Vector3(9, 0, 0))
	check(not kit.bite, "a new one waits until 6 s after the last")
	clear(foe2, Vector3(6, 0, 3))
	Game.match_time += 0.3
	foe2.cast("Q", Vector3(9, 0, 0))
	check(kit.bite, "then it can be taken")
	# Level 1, 6 and 18, at 100 NRG.
	var was := c.level
	for at in [[1, 25.0], [6, 40.0], [18, 76.0]]:
		c.level = at[0]
		c.recalculate_stats()
		learn(c, 4)
		var plain := say_again_deals(false)
		var more := say_again_deals(true) - plain
		check(plain > 0.0 and is_equal_approx(more, at[1]) and not kit.bite and moments("bite_hit").size() == 1, "at level %d it adds %d once over both pulses: %s" % [at[0], at[1], more])
	c.level = was
	c.recalculate_stats()
	learn(c, 4)
	# The first pulse misses, the repeat hits.
	reset()
	kit.bite = true
	foe.global_position = Vector3(5, 0, 5)
	c.cast("Q", Vector3(5, 0, 0))
	run(0.8)
	check(kit.bite, "a miss keeps it")
	foe.global_position = Vector3(5, 0, 0)
	run(1.0)
	check(not kit.bite and foe.hp < foe.max_hp, "the repeat uses it")
	reset()
	kit.bite = true
	foe.global_position = Vector3(3, 0, 0)
	c.cast("W", foe.global_position)
	run(0.8)
	check(foe.hp < foe.max_hp and kit.bite, "Busy Signal doesn't use it")
	kit.record("corona")
	kit.tick(STEP)
	c.cast("R", foe.global_position)
	run(1.6)
	check(kit.bite, "nor does a played ultimate")


# ---------------------------------------------------------------- playback

func test_copies() -> void:
	reset()
	c.attack_damage = 500.0
	c.ability_power = 100.0
	var wrong := []
	for id in WiretapKit.CAN_RECORD:
		var from := WiretapKit.ultimate_of(id)
		for r in [1, 2, 3]:
			c.ranks.R = r
			c._refresh_ability("R")
			kit._own = c.abilities.R
			var a := kit.copy_of(id)
			var plain := from.at_rank(r)
			var share: float = [0.8, 0.9, 1.0][r - 1]
			var ratio := plain.ap_ratio + plain.ad_ratio + plain.bonus_ad_ratio
			if not is_equal_approx(a.damage, plain.damage * share) or not is_equal_approx(a.ap_ratio, ratio * share) or a.ad_ratio + a.bonus_ad_ratio > 0.0:
				wrong.append("%s %d numbers" % [id, r])
			if a.cooldown != [110.0, 95.0, 80.0][r - 1] or a.mana_cost != 100.0 or a.charges != 1 or a.is_burst():
				wrong.append("%s %d cost" % [id, r])
			if a.radius != plain.radius or a.stun_duration != plain.stun_duration or a.delay != plain.delay or a.cast_range != plain.cast_range or a.kind != plain.kind:
				wrong.append("%s %d shape" % [id, r])
	check(wrong.is_empty(), "every copy has Playback's share, cost and NRG scaling and the original's shape: %s" % [wrong])
	c.recalculate_stats()
	learn(c, 4)


func test_playback() -> void:
	reset()
	kit.record("corona")
	foe.global_position = Vector3(2, 0, 0)
	var mana := c.mana
	check(c.cast("R", c.global_position), "Playback casts the recording")
	check(is_equal_approx(c.mana, mana - 100.0) and c.cooldowns.R > 60.0, "it costs 100 mana and Playback's cooldown")
	check(kit.recordings.is_empty() and moments("played").size() == 1, "the recording is used up")
	var warned := get_children().filter(func(n): return n is AreaEffect)
	check(warned.size() == 1 and warned[0].fx_style == "corona:R" and is_equal_approx(warned[0].delay, 1.2), "its original warning shows")
	run(1.0)
	check(foe.hp == foe.max_hp and not foe.is_stunned(), "it lands no sooner than the original")
	run(0.4)
	check(foe.hp < foe.max_hp and foe.is_stunned(), "Supernova hits and stuns")
	check(c.abilities.R.is_kit(), "R is its own again")
	# A charged one, let go early.
	reset()
	kit.record("salvor")
	check(c.abilities.R.is_charged() and c.cast("R", foe.global_position) and c.is_charging(), "a held ultimate charges")
	run(0.5)
	check(c.is_charging() and kit.recordings.size() == 1, "nothing is spent while it charges")
	c.release_charge(foe.global_position)
	run(0.1)
	check(not c.is_charging() and kit.recordings.is_empty() and foe.hp < foe.max_hp, "letting go fires it")
	# Static.
	reset()
	foe.global_position = Vector3(8, 0, 1.2)
	foe2.global_position = Vector3(5, 0, -1.2)
	c.ability_power = 100.0
	foe.armor = 0.0
	foe.energy_resist = 0.0
	var before := foe.hp
	check(c.cast("R", Vector3(10, 0, 0)), "with nothing recorded R plays static")
	run(0.9)
	check(seen.any(func(e): return e.kind == "kit" and e.info.name == "r_static" and e.unit == c), "its noise comes from Wiretap")
	check(foe2.hp < foe2.max_hp and is_equal_approx(before - foe.hp, 380.0 + 70.0), "static hits everyone on its line for 380 (+70%% NRG): %s" % (before - foe.hp))
	reset()
	foe.global_position = Vector3(12, 0, 0)
	c.cast("R", Vector3(10, 0, 0))
	run(1.0)
	check(foe.hp == foe.max_hp, "static ends after 10 m")
	c.recalculate_stats()
	foe.recalculate_stats()
	foe.max_hp = 4000.0
	# Studio Quality.
	talents(["Studio Quality"])
	reset()
	kit.record("corona")
	check(is_equal_approx(c.abilities.R.damage, 440.0 * 1.15), "Studio Quality plays recordings 15% louder")
	reset()
	c.ability_power = 0.0
	foe.energy_resist = 0.0
	c.cast("R", foe.global_position)
	run(0.8)
	check(is_equal_approx(foe.max_hp - foe.hp, 380.0 * 1.15), "and static too: %s" % (foe.max_hp - foe.hp))
	foe.recalculate_stats()
	foe.max_hp = 4000.0
	talents([])


func test_two_tracks() -> void:
	talents(["Two Tracks"])
	reset()
	kit.record("corona")
	check(c.abilities.R.kind == "area", "one recording plays with one press")
	kit.record("chorus")
	kit.tick(STEP)
	check(tape(kit) == "corona,chorus" and c.abilities.R.is_kit() and kit.plate_text() == "Broadcast", "Two Tracks holds both, newest first")
	c.cast("R", Vector3(1, 0, 0))
	run(0.1)
	c.cast("R", Vector3(1, 0, 0))
	run(0.6)
	check(kit.recordings.size() == 2 and kit.plate_text() == "Supernova" and c.cooldowns.R <= 0.0 and c.mana == c.max_mana, "a quick second press switches, for free")
	c.cast("R", Vector3(1, 0, 0))
	run(0.2)
	check(kit.recordings.size() == 2, "one press waits a moment")
	run(0.2)
	check(tape(kit) == "chorus" and c.cooldowns.R > 0.0 and get_children().any(func(n): return n is AreaEffect and n.fx_style == "corona:R"), "then plays the chosen one: %s" % [kit.recordings])
	check(c.abilities.R.display_name == "Playback: Broadcast", "the other one is next")
	kit.record("rime")
	kit.record("wane")
	check(tape(kit) == "rime,wane", "a third pushes out the oldest")
	reset()
	kit.record("corona")
	kit.record("rime")
	kit.bot_urgent(FakeAI.new())
	kit.tick(STEP)
	check(c.abilities.R.kind == "area" and c.abilities.R.display_name == "Playback: Deep Freeze", "a bot plays without waiting")
	# A stun while it waits for the second press.
	reset()
	kit.record("corona")
	kit.record("rime")
	kit.tick(STEP)
	c.cast("R", Vector3(1, 0, 0))
	c.apply_stun(0.5)
	run(1.0)
	check(kit.recordings.size() == 2 and c.cooldowns.R <= 0.0, "a stun during the wait drops the press")
	talents([])


class FakeAI extends RefCounted:
	var enemy = null
	func _enemy_valid() -> bool:
		return enemy != null and enemy.alive
	func _predict(_s: float) -> Vector3:
		return enemy.global_position
	func _in_enemy_tower_range(_p, _r) -> bool:
		return false


# --------------------------------------------------------- the other three

## What `foe` lost to a Q cast at it over `seconds`.
func pulses(seconds: float) -> float:
	foe.energy_resist = 0.0
	foe.hp = foe.max_hp
	c.ability_power = 0.0
	c.cooldowns.Q = 0.0
	c.cast("Q", foe.global_position)
	run(seconds)
	return foe.max_hp - foe.hp


func test_say_again() -> void:
	reset()
	var once := pulses(0.8)
	check(is_equal_approx(once, 145.0), "Say Again hits for 145: %s" % once)
	run(0.6)
	check(is_equal_approx(foe.max_hp - foe.hp, 290.0) and moments("q_repeat").size() == 1, "and again a second later")
	run(2.0)
	check(is_equal_approx(foe.max_hp - foe.hp, 290.0) and not get_children().any(func(n): return n is KitZone and not n.is_queued_for_deletion()), "only twice")
	reset()
	foe.global_position = Vector3(5, 0, 0)
	foe2.global_position = Vector3(3, 0, 0)
	pulses(0.5)
	check(foe2.hp < foe2.max_hp and foe.hp == foe.max_hp, "the first enemy stops the pulse")
	c.global_position = Vector3(0, 0, 6)
	var hurt := foe2.hp
	run(1.0)
	check(foe2.hp < hurt, "the repeat leaves from where it was cast, not from Wiretap")
	reset()
	foe.global_position = Vector3(9.8, 0, 0)
	check(pulses(2.0) == 0.0, "8.5 m is its reach")
	talents(["Long Wire"])
	reset()
	foe.global_position = Vector3(9.8, 0, 0)
	check(pulses(2.0) > 0.0, "Long Wire reaches 10 m")
	talents(["Loud Repeat", "Third Take"])
	reset()
	check(is_equal_approx(pulses(0.8), 145.0), "Loud Repeat leaves the first pulse alone")
	run(1.0)
	check(is_equal_approx(foe.max_hp - foe.hp, 145.0 * 2.3), "the repeat deals 30% more")
	run(1.0)
	check(is_equal_approx(foe.max_hp - foe.hp, 145.0 * (2.3 + 0.65)), "Third Take repeats once more for half")
	talents([])


func test_busy_signal() -> void:
	reset()
	foe.energy_resist = 0.0
	c.ability_power = 100.0
	c.cast("W", foe.global_position + Vector3(2, 0, 0))
	run(0.45)
	check(foe.hp == foe.max_hp, "Busy Signal takes 0.5 s to land")
	run(0.1)
	check(is_equal_approx(foe.max_hp - foe.hp, 150.0 + 40.0) and not foe.is_silenced(), "it deals 150 (+40%% NRG) and silences nobody: %s" % (foe.max_hp - foe.hp))
	run(1.0)
	check(is_equal_approx(foe.max_hp - foe.hp, 190.0), "the noise that stays doesn't hurt by itself")
	var tolls := []
	for r in [1, 2, 3, 4]:
		c.ranks.W = r
		c._refresh_ability("W")
		tolls.append(c.abilities.W.num("toll"))
	check(tolls == [30.0, 45.0, 60.0, 75.0], "damage for each cast by rank: %s" % [tolls])
	learn(c, 4)
	var away: float = 2.2 + foe.radius + 0.3
	reset()
	c.cast("W", foe.global_position + Vector3(0, 0, away))
	run(0.7)
	check(foe.hp == foe.max_hp, "its circle is 2.2 m")
	talents(["Crossed Lines"])
	reset()
	c.cast("W", foe.global_position + Vector3(0, 0, away))
	run(0.7)
	check(foe.hp < foe.max_hp, "Crossed Lines makes it 0.5 m wider")
	talents(["Quick Dial"])
	reset()
	c.cast("W", foe.global_position)
	run(0.35)
	check(foe.hp < foe.max_hp, "Quick Dial lands 0.2 s sooner")
	talents([])


## Busy Signal standing under `foe`, just landed.
func noise_under_foe() -> void:
	reset()
	foe.energy_resist = 0.0
	c.ability_power = 100.0
	c.cast("W", foe.global_position)
	run(0.55)
	foe.hp = foe.max_hp
	seen.clear()


func test_noise() -> void:
	for key in ["Q", "W", "E"]:
		noise_under_foe()
		kit.bite_ready_at = Game.match_time + 6.0
		foe.cast(key, foe.global_position)
		foe.shield = 0.0
		run(0.1)
		check(is_equal_approx(foe.max_hp - foe.hp, 75.0 + 20.0) and kit.bite, "an enemy's %s in the noise costs 75 (+20%% NRG) and leaves a bite before the 6 s are over: %s" % [key, foe.max_hp - foe.hp])
		check(moments("caught").size() == 1 and moments("caught")[0].unit == foe and moments("bite").size() == 1, "everyone sees it being caught")
		check(kit.bite_ready_at > Game.match_time + 5.0, "it doesn't start or reset the 6 s wait")
	# Each cast pays, one bite is held.
	noise_under_foe()
	foe.cast("Q", foe.global_position)
	run(0.1)
	foe.cooldowns["Q"] = 0.0
	foe.cast("Q", foe.global_position)
	run(0.1)
	check(is_equal_approx(foe.max_hp - foe.hp, 190.0) and moments("caught").size() == 2 and moments("bite").size() == 1, "a second cast pays again: %s" % (foe.max_hp - foe.hp))
	# Out of its circle, out of time, before it lands, and friends.
	noise_under_foe()
	foe.global_position += Vector3(0, 0, 2.2 + foe.radius + 0.2)
	foe.cast("Q", foe.global_position)
	run(0.1)
	check(foe.hp == foe.max_hp and moments("caught").is_empty() and kit.bite, "a cast beside it is only heard the usual way")
	noise_under_foe()
	run(2.8)
	foe.cast("Q", foe.global_position)
	run(0.1)
	check(foe.hp < foe.max_hp, "it still stands after 2.8 s")
	noise_under_foe()
	run(3.0)
	foe.cast("Q", foe.global_position)
	run(0.1)
	check(foe.hp == foe.max_hp and moments("caught").is_empty(), "it is over after 3 s")
	reset()
	c.cast("W", foe.global_position)
	run(0.3)
	foe.cast("Q", foe.global_position)
	run(0.05)
	check(moments("caught").is_empty() and foe.hp == foe.max_hp, "nothing is caught before it lands")
	noise_under_foe()
	ally.global_position = foe.global_position
	ally.cast("E", ally.global_position)
	run(0.1)
	check(ally.hp == ally.max_hp and moments("caught").is_empty(), "allies may cast in it")
	# Ultimates, near and seen, or far away and unseen.
	noise_under_foe()
	foe.cast("R", foe.global_position)
	run(0.1)
	check(kit.recordings == ["corona"] and moments("passive").size() == 1 and not kit.bite and foe.max_hp - foe.hp >= 95.0, "an ultimate in the noise goes on tape once and pays: %s" % [kit.recordings])
	noise_under_foe()
	c.global_position = foe.global_position + Vector3(-30, 0, 0)
	foe.cast("R", foe.global_position)
	run(0.1)
	check(kit.recordings == ["corona"], "an ultimate in the noise is recorded from any distance")
	noise_under_foe()
	Game.vision = Blind.new()
	foe.cast("R", foe.global_position)
	check(kit.recordings == ["corona"], "and out of sight")
	reset()
	foe.cast("R", foe.global_position)
	check(kit.recordings.is_empty(), "one outside the noise needs sight")
	Game.vision = null
	# Death and a stun.
	noise_under_foe()
	c.die(null)
	foe.cast("Q", foe.global_position)
	run(0.1)
	check(is_equal_approx(foe.max_hp - foe.hp, 95.0) and kit.bite, "the noise still listens after Wiretap dies: %s" % (foe.max_hp - foe.hp))
	noise_under_foe()
	c.apply_stun(1.0)
	foe.cast("Q", foe.global_position)
	run(0.1)
	check(is_equal_approx(foe.max_hp - foe.hp, 95.0), "and while Wiretap is stunned")
	noise_under_foe()
	foe.hp = 40.0
	foe.cast("Q", foe.global_position)
	run(0.1)
	check(not foe.alive, "it can kill whoever casts in it")
	reset()
	c.cast("W", foe.global_position)
	c.apply_stun(1.0)
	run(0.8)
	check(foe.hp < foe.max_hp, "a stun doesn't stop Busy Signal on its way")
	# What a client is sent.
	noise_under_foe()
	var rows := KitZone.rows(-1, func(u): return u.get_instance_id() if u != null else 0)
	check(rows.size() == 1, "the noise is sent to clients")
	for id in rows:
		var row: Array = rows[id]
		var z := WiretapKit.make_zone(row[1])
		z.visual_only = true
		add_child(z)
		z.sync(row, func(n): return instance_from_id(n) if n > 0 else null)
		check(z is WiretapKit.BusyLine and z.loud() and is_equal_approx(z.radius, 2.2) and z.team == c.team, "and stands there with its true size")
		z.free()
	# A bot puts it on the enemy with an ultimate ready, else on one just hit.
	for case in [["R", foe2], ["", foe], ["hit", foe2]]:
		reset()
		clear(foe2, Vector3(0, 0, 6))
		for u in [foe, foe2]:
			u._last_damaged_at = -100.0
			u.cooldowns["R"] = 50.0
		if case[0] == "R":
			foe2.cooldowns["R"] = 0.0
		elif case[0] == "hit":
			foe2._last_damaged_at = Game.match_time
		for key in ["Q", "E", "R"]:
			c.cooldowns[key] = 20.0
		var ai := FakeAI.new()
		ai.enemy = foe
		kit.bot(ai, 1.0)
		var there := KitZone.active.filter(func(z): return z is WiretapKit.BusyLine and not z.is_queued_for_deletion())
		check(there.size() == 1 and Game.flat_dist(there[0].global_position, case[1].global_position) < 0.5, "a bot aims the noise well (%s)" % case[0])
	# The next pulse uses the bite the noise took.
	noise_under_foe()
	foe.cast("Q", foe.global_position)
	run(0.1)
	c.cast("Q", foe.global_position)
	run(0.5)
	check(not kit.bite and moments("bite_hit").size() == 1, "Say Again uses that bite")


func test_fast_forward() -> void:
	reset()
	c.cast("E", Vector3.ZERO)
	check(is_equal_approx(c.haste_move_pct, 0.45) and c.haste_time > 1.9 and c.haste_fade_total > 0.0, "Fast Forward: 45% speed that fades over 2 s")
	var fast := pulses(0.5)
	check(is_equal_approx(fast, 290.0), "Say Again repeats at once: %s" % fast)
	reset()
	c.cast("E", Vector3.ZERO)
	run(2.1)
	check(c.haste_time <= 0.0, "it runs out after 2 s")
	check(is_equal_approx(pulses(0.7), 145.0), "and so does the quick repeat")
	talents(["Double Speed"])
	reset()
	c.cast("E", Vector3.ZERO)
	run(2.5)
	check(c.haste_time > 0.0 and kit.fast_until > Game.match_time, "Double Speed lasts 3 s")
	talents([])


func test_cut_short() -> void:
	reset()
	c.cast("Q", foe.global_position)
	run(0.4)
	c.die(null)
	run(1.2)
	check(is_equal_approx(foe.max_hp - foe.hp, 290.0) or foe.max_hp - foe.hp > 200.0, "Say Again repeats after Wiretap dies: %s" % (foe.max_hp - foe.hp))
	reset()
	c.cast("W", foe.global_position)
	c.die(null)
	run(0.8)
	check(foe.hp < foe.max_hp, "Busy Signal lands after Wiretap dies")
	reset()
	c.cast("E", Vector3.ZERO)
	kit.record("corona")
	c.die(null)
	check(kit.fast_until == 0.0 and kit.recordings.size() == 1, "death ends Fast Forward and keeps the recording")
	reset()
	c.cast("Q", foe.global_position)
	c.apply_stun(1.0)
	run(1.5)
	check(is_equal_approx(foe.max_hp - foe.hp, 290.0) or foe.max_hp - foe.hp > 200.0, "a stun doesn't stop the repeat")
	reset()
	kit.record("salvor")
	c.cast("R", foe.global_position)
	run(0.2)
	c.apply_stun(1.0)
	run(1.2)
	check(not c.is_charging() and kit.recordings.size() == 1 and c.cooldowns.R <= 0.0, "a stun that breaks a charge keeps the recording")
	foe.recalculate_stats()
	foe.max_hp = 4000.0
	c.recalculate_stats()


# ----------------------------------------------------------------- clients

func test_online() -> void:
	talents(["Two Tracks"])
	reset()
	kit.record("corona")
	kit.record("shear")
	kit.bite = true
	c.cast("E", Vector3.ZERO)
	c.cast("Q", foe.global_position)
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, ally, foe]:
		u.set_meta("net_id", id)
		var copy := voyager("wiretap" if u == c else "glass", u.team, u.global_position)
		copy.puppet = true
		copy.set_process(false)
		learn(copy, 3)
		units[id] = copy
		id += 1
	# A client world starts from an empty match, so take the server's words first.
	var sent := [Game.TEAM_BLUE, Game.TEAM_RED].map(func(team): return bytes_to_var(var_to_bytes(server._kits_state(team))))
	kit.recordings.remove_at(0)
	kit.active = 0
	var fewer: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(Game.TEAM_BLUE)))
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		client._apply_kits(sent[team])
		var k: WiretapKit = units[1].kit
		check(k.bite, "team %d sees the Sound Bite's light" % team)
		check(tape(k) == "corona,shear" and k.active == 1 and k.plate_text() == "Molten Rush" and k.fast_until > Game.match_time, "team %d sees both recordings: %s %s %s" % [team, tape(k), k.active, k.fast_until - Game.match_time])
	check(KitZone.active.any(func(z): return z.visual_only and z is WiretapKit.Echo and z.dir.x > 0.9 and z.caster == units[1]), "the repeat's mark arrives")
	client._apply_kits(fewer)
	var r: AbilityData = units[1].abilities.R
	check(r.kind == "ram" and r.is_charged() and is_equal_approx(r.ap_ratio, 0.9) and r.cooldown == 80.0, "one recording takes the slot on the client, so it aims and charges like the original")
	units[1]._refresh_ability("R")
	units[1].kit._sync_slot()
	check(units[1].abilities.R.kind == "ram", "a new rank keeps it there")
	client._apply_kits({})
	check(units[1].abilities.R.is_kit() and units[1].kit.plate_text() == "" and not units[1].kit.bite, "it clears when it is used")
	client.free()
	Game.world = self
	Game.vision = null
	for u in [c, ally, foe, foe2]:
		Game.register(u)
	server.free()
	for i in units:
		units[i].free()
	talents([])


# ------------------------------------------ cut short in the middle, and after

## What is left on Wiretap that an ultimate should have taken with it.
func left_over() -> Array:
	var out := []
	for field in ["sapper", "flyby", "coupler", "geyser", "hawser", "launchpad", "gemini", "clocks", "belt", "pet", "borrowed_shark", "borrowed_passive"]:
		if c.get(field) != null:
			out.append(field)
	for field in ["redline_time", "alert_time", "eclipse_dome_until", "stow_bursts_left", "stow_until"]:
		if c.get(field) > (Game.match_time if field.ends_with("until") else 0.0):
			out.append(field)
	if c.is_borrower() or kit.live != "":
		out.append("live " + kit.live)
	if c.timed_stats.has("twin_overclock") or c.timed_stats.has("solar_sail"):
		out.append("timed stats")
	if not c.pad_flight.is_empty() or c.carry != null or c.dashing or kit.move_locked():
		out.append("held")
	if c.alive and (not c.targetable or c.in_stasis()):
		out.append("untargetable")
	if c.alive and kit.recordings.is_empty() and c.abilities.R.has_meta(&"fx_key"):
		out.append("slot")
	return out


## Every ultimate, with Wiretap killed, stunned or knocked up while it runs, or
## left to finish, and the slot, the abilities and the borrowed parts after it.
func test_interrupted() -> void:
	for how in ["ends", "death", "stun", "knock-up", "taunt"]:
		var wrong := []
		for id in WiretapKit.CAN_RECORD:
			for wait in ([0.0] if how == "ends" else [0.1, 0.6]):
				reset()
				foe.global_position = Vector3(2, 0, 0)
				foe.max_hp = 40000.0
				foe.hp = foe.max_hp
				kit.record(id)
				kit.tick(STEP)
				if not c.cast("R", ally.global_position if id == "quasar" else foe.global_position):
					if id != "ansible":
						wrong.append(id + " not cast")
					continue
				run(wait)
				match how:
					"death":
						c.die(foe)
						c.respawn_left = 60.0
					"stun":
						c.apply_stun(0.5)
					"knock-up":
						c.apply_knockup(0.5)
					"taunt":
						c.apply_taunt(foe, 0.5)
				var left := 24.0
				while left > 0.0 and (left > 21.0 or not left_over().is_empty()):
					run(0.5)
					left -= 0.5
				if not left_over().is_empty():
					wrong.append("%s keeps %s" % [id, left_over()])
				if how == "ends":
					clear(c, Vector3.ZERO)
					for key in ["Q", "W", "E"]:
						if not c.cast(key, foe.global_position):
							wrong.append("%s blocks %s" % [id, key])
				foe.max_hp = 4000.0
		check(wrong.is_empty(), "nothing is left of any ultimate after: %s: %s" % [how, wrong])
	c.respawn_left = 0.0
	clear(c, Vector3.ZERO)
	c.visible = true


## A client puts the same parts on its copy of Wiretap, and takes them off.
func test_borrowing_online() -> void:
	var server := DedicatedServer.new()
	var wrong := []
	var copy := voyager("wiretap", c.team, Vector3.ZERO)
	copy.puppet = true
	copy.set_process(false)
	learn(copy, 3)
	for id in WiretapKit.CAN_RECORD:
		if not WiretapKit.owner_of(id) in WiretapLoan.IDS:
			continue
		reset()
		foe.global_position = Vector3(2, 0, 0)
		c.set_meta("net_id", 1)
		foe.set_meta("net_id", 2)
		kit.record(id)
		kit.tick(STEP)
		copy.kit.apply_public(bytes_to_var(var_to_bytes(kit.public_state(c.team, server._id_of))), func(_i): return foe)
		if copy.abilities.R.kind != c.abilities.R.kind:
			wrong.append(id + " slot")
		c.cast("R", foe.global_position)
		copy.kit.apply_public(bytes_to_var(var_to_bytes(kit.public_state(c.team, server._id_of))), func(_i): return foe)
		if id == "coupler" and not is_equal_approx(CouplerKit.share_of(c), 0.3):
			wrong.append("a taped Runaway Train links at Hitch Chain's rank 1")
		for field in ["borrowing", "sapper", "flyby", "coupler", "geyser", "hawser", "launchpad", "gemini", "clocks", "belt", "borrowed_shark"]:
			var here = c.get(field)
			var there = copy.get(field)
			if (here == there) if here is String else ((here == null) == (there == null)):
				continue
			wrong.append("%s %s" % [id, field])
		copy.kit.apply_public({}, func(_i): return foe)
		if copy.is_borrower() or copy.belt != null or copy.abilities.R.has_meta(&"fx_key"):
			wrong.append(id + " stays")
	check(wrong.is_empty(), "a client borrows and returns what the server does: %s" % [wrong])
	copy.free()
	server.free()


## Stowaway's Breakout: a mark, then a burst out of a minion near it.
func test_breakout() -> void:
	reset()
	foe.global_position = Vector3(0, 0, 10)
	kit.record("stowaway")
	kit.tick(STEP)
	check(c.cast("R", foe.global_position) and StowawayKit.mark_target(c) == foe, "a copied Breakout marks its target")
	run(0.3)
	check(not c.cast("R", foe.global_position), "Breakout needs a minion near the target")
	var m := Minion.new()
	m.configure("caster", Game.TEAM_RED)
	m.acquire_range = 0.0
	add_child(m)
	m.global_position = Vector3(0, 0, 6)
	m.set_process(false)
	var before := foe.hp
	check(c.cast("R", foe.global_position), "the recast bursts out of a minion near the target")
	run(1.0)
	check(before - foe.hp > 50.0 and Game.flat_dist(c.global_position, foe.global_position) < 2.5, "Breakout lands on the target (%.0f)" % (before - foe.hp))
	run(1.5)
	check(left_over().is_empty(), "Breakout is spent after its burst: %s" % [left_over()])


## Gemini's twin: Wiretap can fold back into it while it stands.
func test_second_gemini() -> void:
	reset()
	kit.record("gemini")
	kit.tick(STEP)
	check(c.cast("R", foe.global_position), "Wiretap splits like Gemini")
	run(1.0)
	var half = c.gemini.half
	check(is_instance_valid(half), "a twin fights beside Wiretap")
	run(20.0)
	check(left_over().is_empty() and (not is_instance_valid(half) or half.is_queued_for_deletion()), "the twin leaves when the ultimate ends: %s" % [left_over()])


## Recordings the shared bot saves for a moment this test doesn't set up: an
## ally in trouble, a far enemy, a crowd, a minion beside the target.
const BOT_WAITS := ["accretor", "albedo", "ansible", "astronaut", "bivouac", "bloom", "cadence", "chorus", "cordon", "equinox",
	"keel", "lagrange", "lodestar", "lumen", "orrery", "parsec", "stowaway", "summit"]


## Bots play every other recording in a plain fight at close or middle range.
func test_bots() -> void:
	var never := []
	for id in WiretapKit.CAN_RECORD:
		if id in BOT_WAITS:
			continue
		var played := false
		for at in [Vector3(2, 0, 0), Vector3(6, 0, 0)]:
			for health in [0.9, 0.5, 0.2]:
				if played:
					break
				reset()
				foe.global_position = at
				foe2.global_position = at + Vector3(0.5, 0, 1.6)
				c.hp = c.max_hp * health
				foe.hp = foe.max_hp * 0.3
				ally.hp = ally.max_hp * 0.3
				ally.global_position = Vector3(-1, 0, 1)
				kit.record(id)
				kit.tick(STEP)
				var ai := BotAI.new()
				ai.champ = c
				ai.enemy = foe
				for i in 12:
					if not kit.bot(ai, health):
						ai._try_abilities(health)
					run(0.25)
					if not id in kit.recordings:
						played = true
						break
				ai.free()
		if not played:
			never.append(id)
	check(never.is_empty(), "bots play what they record: %s" % [never])
	reset()


# ----------------------------------------------------- every copied ultimate

func _process(delta: float) -> void:
	Game.match_time += delta


## What casting `id`'s ultimate changed over a few seconds.
func try_out(who: Champion, id: String) -> Dictionary:
	reset()
	if who != c:
		c.global_position = Vector3(0, 0, -45)
		clear(who, Vector3.ZERO)
	else:
		kit.record(id)
		kit.tick(STEP)
	var a: AbilityData = who.abilities.R
	who.attack_damage = 100.0
	who.ability_power = 100.0
	who.hp = who.max_hp * 0.6
	ally.hp = ally.max_hp * 0.5
	var reach := a.cast_range if a.cast_range > 0.0 else maxf(a.radius * 0.7, 2.0)
	foe.global_position = Vector3(clampf(reach * 0.6, 1.6, 7.0), 0, 0)
	foe2.global_position = foe.global_position + Vector3(0.5, 0, 1.6)
	for f in [foe, foe2]:
		f.armor = 0.0
		f.energy_resist = 0.0
	var out := {"cast": false, "damage": 0.0, "held": 0.0, "healed": 0.0, "shield": 0.0, "speed": 0.0, "moved": 0.0, "things": 0, "gave": false}
	var start := foe.hp
	var ally_from := ally.hp
	var own_from := who.hp
	seen.clear()
	for u in [who, ally, foe, foe2]:
		u.set_process(true)
	out.cast = who.cast("R", ally.global_position if a.kind == "quantum_pair" else foe.global_position)
	if id in BY_ATTACK:
		who.attack_target = foe
	var left := LONGEST
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
		out.damage = maxf(out.damage, start - foe.hp + foe2.max_hp - foe2.hp)
		out.held = maxf(out.held, maxf(maxf(foe.stun_time, foe.slow_time), maxf(foe.silence_time, foe.sight_cap_time)))
		out.healed = maxf(out.healed, maxf(ally.hp - ally_from, who.hp - own_from))
		out.shield = maxf(out.shield, maxf(ally.shield, who.shield))
		out.speed = maxf(out.speed, maxf(who.haste_time, ally.haste_time))
		out.moved = maxf(out.moved, who.global_position.length())
		out.gave = seen.any(func(e): return e.kind in ["buffed", "guarded"] or e.info.get("effect") == "mark")
		out.things = maxi(out.things, get_children().filter(func(n): return not n is Champion).size())
	for u in [who, ally, foe, foe2]:
		u.set_process(false)
	return out


func test_every_ultimate() -> void:
	var audit := "audit" in OS.get_cmdline_user_args()
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=")
	c.set_process(false)
	Engine.time_scale = SPEEDUP
	Engine.max_fps = 0
	set_process(true)
	for id in WiretapKit.CAN_RECORD:
		if only != "" and not id in only.split(","):
			continue
		var got := await try_out(c, id)
		var shows: bool = got.damage > 0.0 or got.held > 0.0 or got.healed > 0.0 or got.shield > 0.0 or got.speed > 0.0 or got.moved > 1.0 or got.things > 0 or got.gave
		check(got.cast and shows and kit.recordings.is_empty() and (kit.live == id or not c.abilities.R.has_meta(&"fx_key")), "%s's ultimate runs with Wiretap as the caster" % id)
		if audit:
			print("  copy  %s" % [got])
			var owner_of := voyager(WiretapKit.owner_of(id), Game.TEAM_BLUE, Vector3.ZERO)
			owner_of.set_process(false)
			learn(owner_of, 4)
			if WiretapKit.key_of(id) in ["R2", "R3"]:
				DroneDruidKit.shift(owner_of, int(WiretapKit.key_of(id)[1]) - 1)
			if id == "sharkbite:CR":
				owner_of.shark.form(owner_of, "jarvis")
				owner_of.shark.ride_left = 30.0
			print("  owner %s" % [await try_out(owner_of, id)])
			owner_of.free()
			await get_tree().process_frame
	Engine.time_scale = 1.0
	set_process(false)
