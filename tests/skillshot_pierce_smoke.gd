extends Node3D
## Fires every missile skillshot in the game down a line of enemies (two
## minions, then two Voyagers) and checks who it hits: all of them, the first
## one only, or the first Voyager only, without talents and with the talent
## that lets it pierce. Then checks what players see: a talent that pierces
## changes the shot's look, and online the drawn shot stops where the real one
## did. A new skillshot must be added to SHOTS (the test says so).

enum {EVERY, FIRST, VOYAGER}

## "<Voyager>:<key>" -> who it hits without talents.
const SHOTS := {
	"bivouac:Q": EVERY, "cadence:E": EVERY, "capcom:W": EVERY, "glass:R": EVERY,
	"ion:R": EVERY, "spall:Q": EVERY, "vela:Q": EVERY, "vesper:R": EVERY,
	"beepis:Q": FIRST, "chorus:E": FIRST, "comet:Q": FIRST, "crucible:E": FIRST,
	"flashpoint:W": FIRST, "ion:Q": FIRST, "kite:Q": FIRST, "lodestar:Q": FIRST,
	"lumen:Q": FIRST, "rime:Q": FIRST, "strafe:E": FIRST, "vesper:Q": FIRST,
	"vigil:E": FIRST, "wane:Q": FIRST,
	"ansible:Q": FIRST, "astronaut:Q": FIRST, "astronaut:E": FIRST, "cordon:Q": FIRST,
	"corvid:Q": FIRST, "drydock:Q": FIRST, "epoch:Q": FIRST, "ferrite:Q": FIRST,
	"glass:Q": FIRST, "hawser:W": FIRST, "hush:Q": FIRST, "magnetar:Q": FIRST,
	"oort:Q": FIRST, "rover:E": FIRST, "roche:Q": FIRST, "sable:W": FIRST,
	"salvor:Q": FIRST, "sharkbite:Q": FIRST, "solstice:Q": FIRST,
	"coupler:Q": VOYAGER, "monolith:E": VOYAGER, "sharkbite:R": VOYAGER,
	"item:ion_lance": FIRST, "item:grapnel_launcher": VOYAGER,
}
## The ones a talent lets pierce -> how many of the four they then hit.
const TALENTS := {
	"beepis:Q": 3, "chorus:E": 4, "comet:Q": 2, "crucible:E": 4, "flashpoint:W": 4,
	"ion:Q": 4, "kite:Q": 4, "lodestar:Q": 2, "lumen:Q": 4, "rime:Q": 4,
	"strafe:E": 4, "vesper:Q": 4, "vigil:E": 4, "wane:Q": 4,
}
const KINDS := ["skillshot", "wave", "hook", "grapple", "pin_shot", "pin_down", "snag",
	"hitch_chain", "javelin_of_jarvis", "blood_trail"]

var failures := 0
var shots: Array = []


class LiveWorld extends ClientWorld:
	func _ready() -> void:
		pass


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	child_entered_tree.connect(func(n: Node) -> void:
		if n is Skillshot:
			n.set_process(false)
			shots.append(n))
	_check_list()
	for style: String in SHOTS:
		await _fire_line(style, false)
		if TALENTS.has(style):
			await _fire_line(style, true)
	await _check_pin()
	_check_online()
	_check_looks()
	print("skillshot_pierce_smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


## Every ability in the data that fires a missile is in SHOTS.
func _check_list() -> void:
	var missing := []
	for file in DirAccess.get_files_at("res://data"):
		file = file.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var d = load("res://data/" + file)
		if not d is ChampionData:
			continue
		var c := Champion.new()
		c.apply_data(d, Game.TEAM_BLUE)
		for key in c.base_abilities:
			if c.base_abilities[key].kind in KINDS and not SHOTS.has("%s:%s" % [file.get_basename(), key]):
				missing.append("%s:%s" % [file.get_basename(), key])
		c.free()
	for it: ItemData in Shop.all_items():
		if it.active != null and it.active.kind in KINDS and not SHOTS.has("item:" + it.id):
			missing.append("item:" + it.id)
	check(missing.is_empty(), "every missile skillshot is on this test's list %s" % [missing])


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.set_process(false)
	u.global_position = at
	for i in 20:
		u.gain_xp(u.xp_to_next())
	for key in u.ability_order:
		u.ranks[key] = 1
		u._refresh_ability(key)
	u.mana = u.max_mana
	return u


func _minion(at: Vector3) -> Minion:
	var m := Minion.new()
	m.configure("melee", Game.TEAM_RED)
	add_child(m)
	m.set_process(false)
	m.global_position = at
	m.max_hp = 90000.0
	m.hp = m.max_hp
	return m


## Takes the talent that makes ability `key` pierce, and any before it.
func _take_piercing(c: Champion, key: String) -> bool:
	for t: TalentTier in c.talent_tiers():
		for i in t.options.size():
			var mods: Dictionary = t.options[i].ability_mods.get(key, {})
			if mods.has("pierce") or mods.has("max_hits"):
				c.talent_picks[t.level] = i
				c._refresh_ability(key)
				return true
	return false


func _clear() -> void:
	shots.clear()
	for n in get_children():
		n.free()
	Game.units.clear()


## Fires `style` at the line for real, and compares who its missiles hit.
func _fire_line(style: String, talented: bool) -> void:
	_clear()
	var id := style.get_slice(":", 0)
	var key := style.get_slice(":", 1)
	var item := id == "item"
	var c := _voyager("glass" if item else id, Game.TEAM_BLUE, Vector3.ZERO)
	var a: AbilityData
	if item:
		a = load("res://data/items/%s.tres" % key).active
	else:
		if talented and not _take_piercing(c, key):
			check(false, style + " has a talent that pierces")
			return
		if c.shark != null and c.abilities[key].kind != c.base_abilities[key].kind:
			c.shark.surface(c)
		a = c.abilities[key]
		if not a.kind in KINDS and c.inactive_abilities.has(key):
			c.shark.surface(c)
			a = c.abilities[key]
	var gap := minf(a.cast_range * 0.92 / 4.0, 2.0)
	var line := [_minion(Vector3(gap, 0, 0)), _minion(Vector3(gap * 2.0, 0, 0)),
		_voyager("glass", Game.TEAM_RED, Vector3(gap * 3.0, 0, 0)), _voyager("glass", Game.TEAM_RED, Vector3(gap * 4.0, 0, 0))]
	for u in line:
		u.max_hp = 90000.0
		u.hp = u.max_hp
	var before := line.map(func(u): return u.hp)
	c.face_point(Vector3(5, 0, 0))
	var fired := true
	if item:
		AbilityRunner.execute(c, a, Vector3(gap * 4.0, 0, 0))
	else:
		fired = c.cast(key, Vector3(gap * 4.0, 0, 0))
		if c.is_charging():
			c.release_charge(Vector3(gap * 4.0, 0, 0))
	for i in 120:
		if not shots.is_empty() or not fired:
			break
		await get_tree().process_frame
	var name := "%s (%s)%s" % [style, a.display_name, " with its piercing talent" if talented else ""]
	check(fired and not shots.is_empty(), name + " fires")
	var got := {}
	for s in shots:
		for step in 600:
			if not is_instance_valid(s) or s.is_queued_for_deletion():
				break
			s._process(1.0 / 60.0)
		check(s.is_queued_for_deletion(), name + " ends")
		for u in s._hit:
			got[u] = true
		if s._pinned != null:
			got[s._pinned] = true
	var want: Array
	match SHOTS[style]:
		EVERY: want = [0, 1, 2, 3]
		FIRST: want = [0]
		VOYAGER: want = [2]
	if talented:
		want = range(TALENTS[style])
	var hit := range(4).filter(func(i): return got.has(line[i]))
	check(hit == want, "%s hits %s of minion 0, minion 1, Voyager 2, Voyager 3 (wanted %s)" % [name, hit, want])
	var hurt := range(4).filter(func(i): return line[i].hp < before[i])
	check(want.all(func(i): return hurt.has(i)) or (a.damage <= 0.0 and a.kind != "snag"), "%s damages them %s" % [name, hurt])
	if not shots.is_empty():
		var s: Skillshot = shots[0]
		check((s.hits > 1) == (SHOTS[style] == EVERY or talented), name + " is drawn as what it is")
		check(s.talent_pierce == talented, name + (" has" if talented else " doesn't have") + " the piercing look")


## Momentum Shot goes on after its first hit and pins a second enemy.
func _check_pin() -> void:
	_clear()
	var c := _voyager("astronaut", Game.TEAM_BLUE, Vector3.ZERO)
	var a: AbilityData = c.abilities.E
	var one := _voyager("glass", Game.TEAM_RED, Vector3(3, 0, 0))
	var two := _voyager("glass", Game.TEAM_RED, Vector3(3.0 + a.pin_distance * 0.8, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	for i in 120:
		if not shots.is_empty():
			break
		await get_tree().process_frame
	while not shots[0].is_queued_for_deletion():
		shots[0]._process(1.0 / 60.0)
	check(one.is_stunned() and two.is_stunned(), "Momentum Shot stuns the first enemy and pins the second")


## Online, the drawn shot stops where the server's did, or flies its range.
func _check_online() -> void:
	for piercing in [false, true]:
		for foe_at in [4.0, 30.0]:
			_clear()
			var server := DedicatedServer.new()
			var world := LiveWorld.new()
			add_child(world)
			var c := _voyager("rime", Game.TEAM_BLUE, Vector3.ZERO)
			if piercing:
				_take_piercing(c, "Q")
			var foe := _voyager("glass", Game.TEAM_RED, Vector3(foe_at, 0, 0))
			foe.max_hp = 90000.0
			foe.hp = foe.max_hp
			AbilityRunner._fire_projectiles(c, c.abilities.Q, Vector3.ZERO, Vector3.RIGHT)
			var shot: Skillshot = shots[-1]
			server._on_world_child(shot)
			var start := server._effects_for(2, Game.TEAM_RED, server._collect_effects())
			world._on_effects(start)
			var copy: Skillshot = world._standing_fx[start[0].eid]
			copy.set_process(false)
			var reach := 0.0
			var ended := []
			for i in 600:
				if is_instance_valid(shot):
					shot._process(1.0 / 30.0)
					if shot.is_queued_for_deletion():
						shot.free()
				if not copy.is_queued_for_deletion():
					copy._process(1.0 / 30.0)
					reach = copy.global_position.x
				var batch := server._collect_effects()
				var sent := server._effects_for(2, Game.TEAM_RED, batch)
				ended.append_array(sent)
				if not sent.is_empty():
					check(server._effects_for(9, Game.TEAM_RED, batch).is_empty(), "someone who never saw the shot isn't told it ended")
				world._on_effects(sent)
				if copy.is_queued_for_deletion() and not is_instance_valid(shot):
					break
			var stops: bool = foe_at < 10.0 and not piercing
			var wanted: float = 4.0 if stops else c.abilities.Q.cast_range
			var label := "Glacial Lance" if piercing else "the plain lance"
			check(copy.is_queued_for_deletion() and absf(reach - wanted) < 1.6, "online, %s ends at %.1f m with an enemy at %.0f m (wanted about %.1f)" % [label, reach, foe_at, wanted])
			check(ended.size() == (1 if stops else 0), "online, %s: %d early stops told" % [label, ended.size()])
			check(copy.talent_pierce == piercing and (copy.hits > 1) == piercing, "online, %s keeps its look" % label)
			server.free()


## The talent changes the look of all 14, in every skin they have, and only
## then; a piercing shot bursts out of the enemies it passes through.
func _check_looks() -> void:
	AbilityFx.force = true
	var skins := VoyagerSkins.catalog()
	for style: String in TALENTS:
		check(PierceFx.FORMS.has(style), style + " has its own piercing form")
		var id := style.get_slice(":", 0)
		var worn := [""]
		for skin in skins:
			if skins[skin].get("voyager", "") == id:
				worn.append(skin)
		var bad := []
		for skin: String in worn:
			for talented in [false, true]:
				_clear()
				var c := Champion.new()
				if skin != "":
					c.set_meta("skin", skin)
				c.apply_data(load("res://data/%s.tres" % id), Game.TEAM_BLUE)
				add_child(c)
				c.set_process(false)
				var shot := Skillshot.new()
				shot.caster = c
				shot.dir = Vector3.RIGHT
				shot.fx_style = style
				shot.visual_only = true
				shot.talent_pierce = talented
				shot.hits = TALENTS[style] if talented else 1
				add_child(shot)
				AbilityFx.dress_shot(shot)
				if (shot.find_child("Pierce", true, false) != null) != talented:
					bad.append([skin, talented])
		check(bad.is_empty(), "%s: only the talent changes the shot, in %d looks %s" % [style, worn.size(), bad])
	for hits in [1, 2, Skillshot.EVERY]:
		_clear()
		for x in [2.0, 4.0]:
			_voyager("glass", Game.TEAM_RED, Vector3(x, 0, 0))
		var shot := Skillshot.new()
		shot.dir = Vector3.RIGHT
		shot.fx_style = "rime:Q"
		shot.visual_only = true
		shot.hits = hits
		add_child(shot)
		AbilityFx.dress_shot(shot)
		var punch: Node = null
		for n in shot.get_children():
			if n is PierceFx.Punch:
				punch = n
		var through := 0
		for i in 60:
			shot._process(1.0 / 60.0)
			var had := get_child_count()
			if punch != null:
				punch._process(1.0 / 60.0)
			through += get_child_count() - had
		check(through == {1: 0, 2: 1, Skillshot.EVERY: 2}[hits], "a shot that hits up to %d enemies bursts out of %d of 2" % [hits, through])
	AbilityFx.force = false
	_clear()
