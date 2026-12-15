extends Node
## Headless test for pair synergies. Run from the project folder:
##   godot --headless --path . res://tests/synergy_smoke.tscn
## Plays 3v3 (Beepis, Lumen, Cordon vs Flashpoint, Regolith, Lumen) and checks
## the bonds that form, a passive bond's stats, a proximity bond switching on
## and off, and a combo bond firing once per cooldown only on the partner's
## stun. Prints PASS/FAIL lines; exits 1 on any failure.

## Voyagers that ship before their pair bonds are designed (bonds go to Ryan for approval).
const BONDS_PENDING := ["drone_druid", "stowaway", "torque", "klaxon", "hawser", "coupler", "geyser", "launchpad"]
var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


const LIVE := ["astronaut", "ballast", "beepis", "bloom", "breach", "bulkhead", "chorus", "coil",
	"cordon", "corona", "flashpoint", "glass", "ion", "keel", "kite", "lumen", "monolith", "null",
	"regolith", "rime", "rivet", "salvor", "shear", "vesper"]


## The file names (ids) of every Voyager in data/.
func _all_voyagers() -> Array:
	var out := []
	for f in DirAccess.get_files_at("res://data/"):
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres") and load("res://data/" + file) is ChampionData:
			out.append(file.get_basename())
	return out


## Every bond names two different real Voyagers, no pair or name repeats,
## every bonus is a buff, and every live Voyager has at least one bond.
func _check_all_bonds() -> void:
	var all := Synergies.load_all()
	_check(all.size() >= 66, "%d bond files load" % all.size())
	var names := {}
	var pairs := {}
	var count := {}
	var bad := []
	for s in all:
		var a: ChampionData = s.champion_a
		var b: ChampionData = s.champion_b
		if a == null or b == null or SynergyData._same(a, b):
			bad.append("%s: needs two different Voyagers" % s.display_name)
			continue
		var ids := [a.resource_path.get_file().get_basename(), b.resource_path.get_file().get_basename()]
		ids.sort()
		var key := "+".join(ids)
		if pairs.has(key):
			bad.append("%s repeats the pair %s" % [s.display_name, key])
		pairs[key] = true
		if names.has(s.display_name):
			bad.append("two bonds are called %s" % s.display_name)
		names[s.display_name] = true
		if s.description.strip_edges() == "":
			bad.append("%s has no description" % s.display_name)
		# Positionless: bonds name classes, never positions.
		for word in ["support", "jungler", "carry", "carries"]:
			if (" " + s.description.to_lower() + " ").contains(" " + word):
				bad.append("%s says \"%s\"" % [s.display_name, word])
		if s.trigger == "combo" and not s.description.contains(s.combo_damage_type + " damage"):
			bad.append("%s doesn't say its %s damage" % [s.display_name, s.combo_damage_type])
		for id in ids:
			count[id] = count.get(id, 0) + 1
		match s.trigger:
			"proximity", "passive":
				if s.stats.is_empty():
					bad.append("%s gives no stats" % s.display_name)
				for k in s.stats:
					if float(s.stats[k]) <= 0.0:
						bad.append("%s lowers %s" % [s.display_name, k])
				if s.trigger == "proximity" and s.range <= 0.0:
					bad.append("%s has no range" % s.display_name)
			"combo":
				if s.combo_damage <= 0.0 or s.combo_damage_per_level < 0.0 or s.combo_cooldown <= 0.0:
					bad.append("%s combo numbers are off" % s.display_name)
	_check(bad.is_empty(), "bond files are sound %s" % str(bad))
	var lonely := LIVE.filter(func(id): return count.get(id, 0) < 2)
	_check(lonely.is_empty(), "every live Voyager has at least two bonds %s" % str(lonely))
	# Second pass: every Voyager in data/, roadmap ones included, has two.
	var every := _all_voyagers()
	_check(every.size() >= 57, "%d Voyagers in data/" % every.size())
	# New Voyagers whose bonds Ryan hasn't designed yet ship without them for now.
	var alone := every.filter(func(id): return count.get(id, 0) < 2 and not BONDS_PENDING.has(id))
	_check(alone.is_empty(), "every Voyager has at least two bonds %s" % str(alone))
	_check_lore_doc_bonds(all)
	var load_c := func(id): return load("res://data/%s.tres" % id)
	var tow := Synergies.bonds_for([load_c.call("salvor"), load_c.call("ballast"), load_c.call("coil")]).map(func(s): return s.display_name)
	tow.sort()
	_check(tow == ["Junkyard Crew", "Tow and Haul"], "Salvor, Ballast and Coil form Tow and Haul and Junkyard Crew: %s" % str(tow))


## docs/lore/VOYAGERS.md lists every Voyager with a table whose Bonds cell
## names exactly the bonds in data/synergies.
func _check_lore_doc_bonds(all: Array) -> void:
	var doc := FileAccess.get_file_as_string("res://docs/lore/VOYAGERS.md").replace("\r\n", "\n")
	_check(doc != "", "docs/lore/VOYAGERS.md reads")
	if doc == "":
		return
	var want := {}
	for s in all:
		for pair in [[s.champion_a, s.champion_b], [s.champion_b, s.champion_a]]:
			var who: String = pair[0].display_name
			if not want.has(who):
				want[who] = []
			want[who].append("%s (with %s)" % [s.display_name, pair[1].display_name])
	var bad := []
	for sec in doc.split("\n## ").slice(1):
		var name := sec.get_slice("\n", 0).get_slice(",", 0).strip_edges()
		var row := ""
		var lines := sec.split("\n")
		for i in lines.size():
			if lines[i].begins_with("| Class |") and i + 2 < lines.size():
				row = lines[i + 2].strip_edges()
				break
		if row == "":
			bad.append("%s has no Class/Faction/Base/Bonds table" % name)
			continue
		var cells := row.trim_prefix("|").trim_suffix("|").split("|")
		var have := []
		for b in cells[cells.size() - 1].split(";"):
			if b.strip_edges() != "" and b.strip_edges() != "None yet":
				have.append(b.strip_edges())
		have.sort()
		var exp: Array = want.get(name, []).duplicate()
		exp.sort()
		if have != exp:
			bad.append("%s bonds: doc %s, data %s" % [name, have, exp])
	_check(bad.is_empty(), "lore doc bonds match data/synergies %s" % str(bad))


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var beepis: ChampionData = load("res://data/beepis.tres")
	var lumen: ChampionData = load("res://data/lumen.tres")
	var cordon: ChampionData = load("res://data/cordon.tres")
	var flash: ChampionData = load("res://data/flashpoint.tres")
	var rego: ChampionData = load("res://data/regolith.tres")
	print("\n== Pick screen")
	var names := Synergies.bonds_for([beepis, lumen, cordon]).map(func(s): return s.display_name)
	names.sort()
	_check(names == ["Sanctuary", "Tailwind"], "Beepis, Lumen and Cordon are bonded: %s" % str(names))
	_check(Synergies.bonds_for([beepis, flash]).is_empty(), "unbonded Voyagers show no bonds")

	print("\n== Every bond file")
	_check_all_bonds()

	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [beepis, lumen, cordon]
	# Each champion plays once per match, so red gets a third champion that
	# would be bonded with blue's Beepis only through Lumen.
	var third: ChampionData = load("res://data/kite.tres")
	setup.red_team = [flash, rego, third]
	Game.picked_champion = beepis
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	_strip_items()

	print("\n== Bonds in the match")
	var syn = Game.synergies
	_check(syn != null and syn.bonds.size() == 3, "three bonds form (%d)" % (syn.bonds.size() if syn != null else -1))
	var c_beepis = _champ(Game.TEAM_BLUE, "beepis.tres")
	var c_lumen = _champ(Game.TEAM_BLUE, "lumen.tres")
	var c_cordon = _champ(Game.TEAM_BLUE, "cordon.tres")
	var c_flash = _champ(Game.TEAM_RED, "flashpoint.tres")
	var c_rego = _champ(Game.TEAM_RED, "regolith.tres")
	_check(absf(c_beepis.move_speed - (beepis.move_speed + 0.15)) < 0.001 and absf(c_lumen.move_speed - (lumen.move_speed + 0.15)) < 0.001, "Tailwind (passive): Beepis and Lumen move faster all match")
	var red_tailwind := false
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == Game.TEAM_RED and u.synergy_stats.has("Tailwind"):
			red_tailwind = true
	_check(not red_tailwind, "blue's Tailwind doesn't reach red's Voyagers")

	# Sanctuary: proximity.
	c_cordon.global_position = Vector3(0, 0, 8)
	c_lumen.global_position = Vector3(20, 0, 8)
	await _frames(3)
	var armor_far: float = c_cordon.armor
	c_lumen.global_position = Vector3(3, 0, 8)
	await _frames(3)
	_check(absf(c_cordon.armor - armor_far - 10.0) < 0.01 and c_lumen.synergy_stats.has("Sanctuary"), "Sanctuary (proximity): +10 armor while within 6 m")
	c_lumen.global_position = Vector3(20, 0, 8)
	await _frames(3)
	_check(absf(c_cordon.armor - armor_far) < 0.01, "and it switches off when they split up")

	print("\n== Aftershock (combo)")
	var q: AbilityData = c_flash.abilities["Q"]
	c_beepis.global_position = Vector3(10, 0, -5)
	c_beepis.hp = c_beepis.max_hp
	var fired := []
	syn.combo_fired.connect(func(b, w, t, d): fired.append(d))
	# Not set up: plain hit.
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.is_empty(), "no combo without Regolith's stun")
	# Slowed (not stunned) by Regolith: no combo for a stun-only bond.
	c_beepis.mark_cc(c_rego, 2.0, false)
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.is_empty(), "a slow doesn't count for Aftershock")
	c_beepis.mark_cc(c_rego, 1.5, true)
	var hp0: float = c_beepis.hp
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.size() == 1 and hp0 - c_beepis.hp > 40.0, "Flashpoint's hit on a target Regolith stunned erupts again (%.0f extra)" % (fired[0] if fired.size() > 0 else 0.0))
	c_beepis.mark_cc(c_rego, 1.5, true)
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.size() == 1, "then it waits for its cooldown")
	# Stunned by someone else: no combo.
	syn.bonds.filter(func(b): return b.data.trigger == "combo")[0].ready_at = 0.0
	c_beepis.mark_cc(c_flash, 1.5, true)
	AbilityRunner.hit(c_flash, c_beepis, 10.0, q)
	_check(fired.size() == 1, "only the partner's stun sets it up")

	print("\n== Every bond's bonus reaches the stats")
	var prop := {"attack_speed_pct": "attack_speed", "move_speed_pct": "move_speed"}
	var dead := []
	for bond in Synergies.load_all():
		if bond.trigger == "combo":
			continue
		for k in bond.stats:
			var p: String = prop.get(k, k)
			var before: float = float(c_cordon.get(p))
			c_cordon.synergy_stats["_probe"] = {k: bond.stats[k]}
			c_cordon.recalculate_stats()
			if float(c_cordon.get(p)) <= before:
				dead.append("%s %s" % [bond.display_name, k])
			c_cordon.synergy_stats.erase("_probe")
			c_cordon.recalculate_stats()
	_check(dead.is_empty(), "every proximity and passive bonus raises its stat %s" % str(dead))

	print("\n== A new combo bond on a slow (Gravity Drill)")
	# Stand-in: Flashpoint plays Monolith's part, so no second match is needed.
	var drill: SynergyData = load("res://data/synergies/gravity_drill.tres")
	syn.bonds.append({"data": drill, "a": c_flash, "b": c_rego, "on": false, "ready_at": 0.0})
	var rq: AbilityData = c_rego.abilities["Q"]
	c_beepis.hp = c_beepis.max_hp
	fired.clear()
	c_beepis.mark_cc(c_flash, 1.5, false)
	hp0 = c_beepis.hp
	AbilityRunner.hit(c_rego, c_beepis, 10.0, rq)
	_check(fired.size() == 1 and hp0 - c_beepis.hp > 60.0, "a slow sets up a bond that counts slows (%.0f extra)" % (fired[0] if fired.size() > 0 else 0.0))

	print("\n== HUD rows, chips and tooltips")
	var lrows: Array = syn.hud_rows(c_lumen)
	var lnames := lrows.map(func(r): return r[0])
	lnames.sort()
	_check(lnames == ["Sanctuary", "Tailwind"], "Lumen's HUD rows: %s" % str(lnames))
	var tw: Array = lrows.filter(func(r): return r[0] == "Tailwind")[0]
	_check(tw[1] == "passive" and tw[2] == true and tw[5] == "Beepis" and not tw[6].is_empty(), "Tailwind row: passive, on, partner Beepis, stats while on")
	var frows: Array = syn.hud_rows(c_flash).filter(func(r): return r[0] == "Aftershock")
	_check(frows.size() == 1 and int(frows[0][3]) >= 1, "Aftershock row counts its combo hits")
	var bar := BondBar.new()
	add_child(bar)
	bar.show_rows(lrows, {})
	await _frames()
	_check(bar.get_child_count() == 2 and bar.visible, "the bond bar shows one chip per bond")
	var tip := BondBar.tooltip_for(tw)
	_check(tip.contains("Tailwind") and tip.contains("Beepis") and tip.contains("Passive bond") and tip.contains(tw[4]), "a chip's tooltip names the bond, kind, partner and effect")
	var combos := [["Dust Wranglers", "combo", false, 1, "", "Zerus"], ["Home Team", "combo", true, 0, "", "Astronaut"]]
	bar.show_rows(combos, {"Dust Wranglers": 1.2})
	_check(bar.get_child(0).flash > 0 and bar.get_child(1).flash == 0, "only the combo that fired flashes")
	bar.show_rows([], {})
	_check(not bar.visible, "no bonds, no bar")
	bar.queue_free()
	var huds := get_tree().root.find_children("*", "Hud", true, false)
	if not huds.is_empty():
		var hud = huds[0]
		await _frames(3)
		_check(hud._bonds is BondBar and hud._bonds.get_child_count() == syn.hud_rows(hud.champ).size(), "the HUD shows the player's bonds as chips")

	print("\n== Online: the client applies the bonds the server sends")
	var armor0: float = c_cordon.armor
	var saved: Dictionary = c_cordon.synergy_stats.duplicate()
	ClientWorld._set_bonds(c_cordon, [["Probe", "passive", true, 0, "", "Lumen", {"armor": 5.0}], ["Off", "proximity", false, 0, "", "Lumen", {}]])
	_check(absf(c_cordon.armor - (armor0 - _stat_sum(saved, "armor") + 5.0)) < 0.01, "an active bond's stats from the server reach the client's stats")
	c_cordon.synergy_stats = saved
	c_cordon.recalculate_stats()

	print("\n== Bots")
	for b in syn.bonds:
		if b.data.display_name == "Aftershock":
			b.ready_at = 0.0
	c_beepis.mark_cc(c_rego, 1.5, true)
	_check(syn.combo_ready_on(c_flash, c_beepis), "Flashpoint sees Regolith's stunned target as a combo target")
	_check(not syn.combo_ready_on(c_lumen, c_beepis), "an unbonded Voyager doesn't")
	var draft := Draft.new()
	draft.setup(DraftRules.new(), 2, 3, [beepis, lumen, cordon, flash, rego, load("res://data/kite.tres")])
	draft.seats[0][0].pick = lumen
	var partners := draft._bond_partners(0, [beepis, flash, cordon]).map(func(c): return c.display_name)
	partners.sort()
	_check(partners == ["Beepis", "Cordon"], "draft bots know Lumen's bond partners: %s" % str(partners))

	await _check_strafe_bonds(setup)


func _check_strafe_bonds(setup: MatchSetup) -> void:
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [load("res://data/strafe.tres"), load("res://data/keel.tres"), load("res://data/monolith.tres")]
	setup.red_team = [load("res://data/beepis.tres"), load("res://data/lumen.tres"), load("res://data/cordon.tres")]
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	var strafe = _champ(Game.TEAM_BLUE, "strafe.tres")
	var keel = _champ(Game.TEAM_BLUE, "keel.tres")
	var monolith = _champ(Game.TEAM_BLUE, "monolith.tres")
	var target = _champ(Game.TEAM_RED, "beepis.tres")
	var syn = Game.synergies
	var names: Array = syn.bonds_of(strafe).map(func(b): return b.data.display_name)
	_check(names.has("Paid Escort") and names.has("Pinned For The Kill"), "both Strafe bonds form")

	strafe.global_position = Vector3(12, 0, 12)
	keel.global_position = strafe.global_position + Vector3.LEFT * 7.0
	syn._process(0.0)
	for champ in [strafe, keel]:
		_check(champ.synergy_stats.get("Paid Escort") == {"armor": 8.0, "attack_speed_pct": 0.06},
				"Paid Escort grants both stats at 7 m to %s" % champ.data.display_name)
	keel.global_position.x -= 0.01
	syn._process(0.0)
	_check(not strafe.synergy_stats.has("Paid Escort") and not keel.synergy_stats.has("Paid Escort"),
			"Paid Escort drops for both partners beyond 7 m")

	target.global_position = strafe.global_position + Vector3.RIGHT * 2.0
	target.hp = target.max_hp
	var pin: AbilityData = strafe.abilities.E
	var fired := []
	syn.combo_fired.connect(func(b, _who, _target, damage):
		if b.data.display_name == "Pinned For The Kill":
			fired.append(damage))
	var start_time: float = Game.match_time
	var bonus: float = 60.0 + 8.0 * (strafe.level - 1)
	for elapsed in [0.0, 7.99, 8.0]:
		Game.match_time = start_time + elapsed
		target.mark_cc(monolith, 2.0, false)
		var shot := Skillshot.new()
		shot.setup(strafe, Vector3.RIGHT, 1.0, pin.speed, pin.cast_range, pin.width, pin)
		add_child(shot)
		shot.global_position = strafe.global_position
		shot._process(1.0)
		var expected := [bonus, bonus] if elapsed == 8.0 else [bonus]
		_check(fired == expected, "Pin Down combo damage after %.2f s: %s" % [elapsed, fired])
	Game.match_time = start_time


func _stat_sum(stats: Dictionary, key: String) -> float:
	var t := 0.0
	for k in stats:
		t += float(stats[k].get(key, 0.0))
	return t


## Empties every Voyager's item slots: bots buy items with The Spire's
## starting gold in the first frames, before the test frees them.
func _strip_items() -> void:
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			for i in u.inventory.slots.size():
				u.inventory.clear_slot(i)
			u.recalculate_stats()
