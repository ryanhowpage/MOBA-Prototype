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
	u.hp_regen = 0.0
	u.move_target = null
	u.attack_target = null
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0


func reset() -> void:
	for n in get_children():
		if not n is Champion:
			n.free()
	clear(c, Vector3.ZERO)
	clear(ally, Vector3(-3, 0, 3))
	clear(foe, Vector3(5, 0, 0))
	clear(foe2, Vector3(20, 0, 20))
	kit.died(null)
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
	test_fast_forward()
	test_cut_short()
	test_online()
	await test_every_ultimate()
	print("Wiretap smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func tape(k: WiretapKit) -> String:
	return ",".join(k.recordings)


func moments(what: String) -> Array:
	return seen.filter(func(e): return e.kind == "kit" and e.info.name == what)


# --------------------------------------------------------------- recording

func test_list() -> void:
	var text := VoyagerKit.text_of(c.data.abilities[3])
	var wrong := []
	for path in DirAccess.get_files_at("res://data"):
		if not path.ends_with(".tres"):
			continue
		var d = load("res://data/" + path)
		if not d is ChampionData:
			continue
		var id: String = d.id()
		var listed := (text.get_slice("Can record: ", 1).trim_suffix(".") + ",").contains(d.display_name + ",")
		if listed != WiretapKit.can_record(id):
			wrong.append(id)
		if WiretapKit.can_record(id):
			var a := WiretapKit.ultimate_of(id)
			if a == null or a.is_kit() or a.recast_window > 0.0:
				wrong.append(id + " can't be copied")
	check(wrong.is_empty(), "Playback's tooltip lists the %d ultimates it can record: %s" % [WiretapKit.CAN_RECORD.size(), wrong])
	for id in ["goobler", "drone_druid", "sharkbite", "zerus", "solstice", "gemini", "wiretap", "strafe"]:
		check(not WiretapKit.can_record(id), "%s can't be recorded" % id)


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
	var strafe := voyager("strafe", Game.TEAM_RED, Vector3(4, 0, 0))
	learn(strafe, 3)
	strafe.set_process(false)
	kit.record("corona")
	strafe.cast("R", Vector3.ZERO)
	check(tape(kit) == "corona" and moments("blocked").size() == 1, "one that can't be recorded shows it, and leaves the tape alone")
	strafe.free()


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
	check(is_equal_approx(foe.max_hp - foe.hp, 150.0 + 40.0) and foe.is_silenced() and foe.silence_time <= 1.05, "it deals 150 (+40%% NRG) and silences for 1.05 s: %s %s" % [foe.max_hp - foe.hp, foe.silence_time])
	run(1.1)
	check(not foe.is_silenced(), "the silence ends")
	var times := []
	for r in [1, 2, 3, 4]:
		c.ranks.W = r
		c._refresh_ability("W")
		times.append(c.abilities.W.num("silence"))
	check(times == [0.75, 0.85, 0.95, 1.05], "silence by rank: %s" % [times])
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
		out.gave = seen.any(func(e): return e.kind in ["buffed", "guarded"])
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
			var owner_of := voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
			owner_of.set_process(false)
			learn(owner_of, 4)
			print("  owner %s" % [await try_out(owner_of, id)])
			owner_of.free()
	Engine.time_scale = 1.0
	set_process(false)
