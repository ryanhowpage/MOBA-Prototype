extends Node
## Headless test for the systems Sable, Ferrite and Redshift brought to the
## BETA, each reusable by later Voyagers. Run from the project folder:
##   godot --headless --path . res://tests/roadmap_mechanics_smoke.tscn
## 1. StackMarks (Sable's Mark): marks stack to a cap per source, two
##    sources keep their own counts, marks run out, an attack on a full set
##    detonates it, attacks alone never mark, Dead of Night pays per mark.
## 2. Magnetize (Ferrite): the charge has an owner and runs out; Slam only
##    hits magnetized enemies; Polarity Shield slows magnetized attackers
##    only; Ferrous Skin adds resists for each enemy Voyager close by.
## 3. Afterimage (Redshift's Lag): a dash leaves one, it can be targeted
##    but wastes the hit (no damage to her, no gold), Recall Image swaps
##    places, and Slip hits make Light Delay land harder.
## 4. Online path: marks and magnetize ride on StatusFx.FLAGS2 bits 4 and 5
##    (a puppet shows them from the bits), the mark count rides on the
##    "marks" effect event through encode/decode, and the server describes
##    an afterimage as kind "afterimage" with its owner's data.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _sable()
	await _ferrite()
	await _redshift()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Starts a 2v2 match as `id` with the bots frozen; returns [me, ally, e1, e2].
func _match(id: String) -> Array:
	Game.picked_champion = load("res://data/%s.tres" % id)
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var main := get_tree().current_scene
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var me = Game.player
	var ally = null
	var foes := []
	for u in Game.units:
		if not u.is_champion:
			continue
		# Keep exact ability values independent of Recommended pages.
		u.reactor_page = {}
		u.recalculate_stats()
		if u == me:
			continue
		if u.team == me.team:
			ally = u
		else:
			foes.append(u)
	print("\n== %s" % me.data.display_name)
	for k in me.ability_order:
		me.ranks[k] = me.max_rank(k)
		me._refresh_ability(k)
	_place(me, Vector3(-6, 0, 0))
	_place(ally, Vector3(-6, 0, 3))
	_place(foes[0], Vector3(-4, 0, 0))
	_place(foes[1], Vector3(-4, 0, 1.5))
	for u in [me, ally, foes[0], foes[1]]:
		u.hp = u.max_hp
		u.shield = 0.0
	return [me, ally, foes[0], foes[1]]


func _place(u, at: Vector3) -> void:
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	u._last_pos = u.global_position
	u.move_target = null
	u.attack_target = null


# ------------------------------------------------------------------ Sable

func _sable() -> void:
	var m := await _match("sable")
	var p = m[0]
	var ally = m[1]
	var e1 = m[2]
	var e2 = m[3]
	var pd: PassiveData = p.data.passive
	for i in pd.count + 2:
		StackMarks.add(p, e1, 1, pd.count, pd.duration)
	_check(StackMarks.count(p, e1) == pd.count and e1.marks_time > 0.0, "marks stack to the cap (%d) and show (%.1f s)" % [StackMarks.count(p, e1), e1.marks_time])
	StackMarks.add(ally, e1, 1, 3, 6.0)
	_check(StackMarks.count(ally, e1) == 1 and StackMarks.count(p, e1) == pd.count, "another source keeps its own count")
	_check(StackMarks.consume(p, e1) == pd.count and StackMarks.count(p, e1) == 0 and StackMarks.count(ally, e1) == 1 and e1.marks_time > 0.0,
		"consuming one source's marks leaves the other's")
	StackMarks.clear(e1)
	StackMarks.add(p, e2, 1, 3, 0.2)
	await _wait(0.4)
	_check(StackMarks.count(p, e2) == 0 and e2.marks_time <= 0.0, "marks run out")

	p._roadmap_hit(e1, false)
	_check(StackMarks.count(p, e1) == 0, "an auto-attack alone never marks")
	p._roadmap_hit(e1, true)
	_check(StackMarks.count(p, e1) == 1, "an ability hit marks")
	StackMarks.add(p, e1, 2, pd.count, pd.duration)
	var hp0: float = e1.hp
	p._on_attack_landed(e1, 0.0)
	_check(e1.hp < hp0 - 1.0 and StackMarks.count(p, e1) == 0, "an attack on a full set detonates it (%d -> %d)" % [int(hp0), int(e1.hp)])

	# Dead of Night pays per mark: one mark against three.
	e1.hp = e1.max_hp
	e2.hp = e2.max_hp
	e1.armor = e2.armor
	e1.energy_resist = e2.energy_resist
	StackMarks.add(p, e1, 1, 3, 6.0)
	StackMarks.add(p, e2, 3, 3, 6.0)
	var h1: float = e1.hp
	var h2: float = e2.hp
	Unit.pending_crit = Crits.NONE
	AbilityRunner.nightfall(p, p.abilities["R"])
	var d1: float = h1 - e1.hp
	var d2: float = h2 - e2.hp
	_check(d1 > 0.0 and d2 > d1 * 2.0, "Dead of Night pays per mark (1 mark: %d, 3 marks: %d)" % [int(d1), int(d2)])
	_check(StackMarks.count(p, e1) == 0 and StackMarks.count(p, e2) == 0, "Dead of Night spends the marks without leaving new ones")

	# Online: bit 4 of the second status word, the count on the event.
	StackMarks.add(p, e1, 2, 3, 6.0)
	var bits := StatusFx.extra_flags2(e1)
	_check(bits & (1 << 4) != 0, "marks set FLAGS2 bit 4 (%d)" % bits)
	var pup := _puppet_of(e1)
	StatusFx.apply_extra_flags2(pup, bits)
	_check(StatusFx.active(pup).has("nightmarked") and StackMarks.shown_count(pup) == 1, "a puppet shows marks from the bit")
	var ev := FxDirector.describe("passive", p, p.global_position, {"target": e1, "effect": "marks", "n": 2, "dur": 6.0})
	var ids := {p: 1, e1: 2}
	var back := FxDirector.decode(FxDirector.encode(ev, func(u): return ids.get(u, 0)),
		func(id: int): return {1: p, 2: pup}.get(id))
	_check(int(back.get("n", 0)) == 2 and back.get("pe", "") == "marks", "the mark count survives encode and decode")
	FxDirector.play(back)
	_check(StackMarks.shown_count(pup) == 2, "a puppet shows the count from the event (%d)" % StackMarks.shown_count(pup))
	pup.free()


## A stand-in puppet for `u`, outside the tree.
func _puppet_of(u) -> Unit:
	var pup := Unit.new()
	pup.puppet = true
	pup.team = u.team
	return pup


# ---------------------------------------------------------------- Ferrite

func _ferrite() -> void:
	var m := await _match("ferrite")
	var p = m[0]
	var ally = m[1]
	var e1 = m[2]
	var e2 = m[3]
	Magnetize.apply(p, e1, 0.3)
	_check(Magnetize.is_on(e1, p) and not Magnetize.is_on(e1, ally) and e1.magnet_time > 0.0, "magnetize belongs to its source")
	_check(StatusFx.extra_flags2(e1) & (1 << 5) != 0, "magnetize sets FLAGS2 bit 5")
	await _wait(0.5)
	_check(not Magnetize.is_on(e1), "magnetize runs out")

	# Slam: only the magnetized enemy is hit.
	Magnetize.apply(p, e1, 4.0)
	Magnetize.clear(e2)
	var h1: float = e1.hp
	var h2: float = e2.hp
	var slam: AbilityData = p.abilities["R"]
	AbilityRunner.execute(p, slam, p.global_position)
	var stunned := false
	var until := Time.get_ticks_msec() + int((slam.delay + 0.5) * 1000.0)
	while Time.get_ticks_msec() < until:
		stunned = stunned or e1.stun_time > 0.0
		await get_tree().process_frame
	_check(e1.hp < h1 and stunned, "Slam hits and stuns the magnetized enemy (%d -> %d)" % [int(h1), int(e1.hp)])
	_check(absf(e2.hp - h2) < 0.01, "Slam leaves an enemy who isn't magnetized alone")

	# Rail Slide: hits the enemy it reaches once, through resists, and
	# magnetizes it again.
	var slide: AbilityData = p.abilities["E"]
	_place(e1, p.global_position + Vector3(5, 0, 0))
	Magnetize.apply(p, e1, 1.0)
	var resist: float = e1.energy_resist
	e1.energy_resist = 0.0
	# The enemy is a random Voyager; its regen would blur the exact number.
	var regen: float = e1.hp_regen
	e1.hp_regen = 0.0
	var h3: float = e1.hp
	AbilityRunner.execute(p, slide, e1.global_position)
	await _wait(0.6)
	_check(slide.damage == 30.0 and absf(h3 - e1.hp - slide.damage) < 1.0, "Rail Slide deals its 30 damage once on arrival (%.1f)" % (h3 - e1.hp))
	_check(Magnetize.is_on(e1, p) and float(e1.get_meta(Magnetize.META).until) - Game.match_time > 4.0, "and refreshes the magnetize window")
	_check(AbilityText.effect(slide).contains("Deals 30 energy damage"), "Rail Slide's tooltip gives its damage")
	e1.energy_resist = resist
	e1.hp_regen = regen

	# Polarity Shield: magnetized attackers are slowed, others aren't.
	e1.stun_time = 0.0
	e1.slow_time = 0.0
	e2.slow_time = 0.0
	Magnetize.apply(p, e1, 4.0)
	AbilityRunner.execute(p, p.abilities["W"], p.global_position)
	p.take_damage(5.0, e1)
	p.take_damage(5.0, e2)
	_check(e1.slow_time > 0.0 and e2.slow_time <= 0.0, "Polarity Shield slows only magnetized attackers")

	# Ferrous Skin: two enemy Voyagers close by.
	await _wait(0.4)
	var pd: PassiveData = p.data.passive
	_check(absf(p.ferrous_resist - minf(pd.resist_cap, pd.resist_per_enemy * 2.0)) < 0.01, "Ferrous Skin gives resists for each enemy Voyager nearby (%.0f)" % p.ferrous_resist)
	_place(e1, Vector3(20, 0, 0))
	_place(e2, Vector3(20, 0, 2))
	await _wait(0.4)
	_check(p.ferrous_resist == 0.0, "and none with nobody close")


# --------------------------------------------------------------- Redshift

func _redshift() -> void:
	var m := await _match("redshift")
	var p = m[0]
	var e1 = m[2]
	var start: Vector3 = p.global_position
	p.start_dash(start + Vector3(0, 0, -3), 20.0)
	await _frames(2)
	var img = Afterimage.live_of(p)
	_check(img != null and Game.flat_dist(img.global_position, start) < 0.3, "a dash leaves an afterimage where it started")
	if img == null:
		return
	_check(img.targetable and not img.is_champion and img.unit_name == p.unit_name, "it can be targeted, isn't a Voyager and carries her name")
	await _wait(0.3)
	var hp0: float = p.hp
	var gold0: int = e1.gold
	_check(img.take_damage(80.0, e1) == 0.0, "a hit on it deals nothing")
	await _frames(2)
	_check(not is_instance_valid(img) or not img.alive, "and breaks it")
	_check(absf(p.hp - hp0) < 0.01 and e1.gold == gold0, "Redshift takes nothing and the attacker gets no gold")

	# Recall Image: swap places.
	_place(p, Vector3(-6, 0, 0))
	p.start_dash(Vector3(-6, 0, -4), 30.0)
	await _wait(0.4)
	var here: Vector3 = p.global_position
	var there: Vector3 = Afterimage.live_of(p).global_position
	var parity_before: bool = p.teleport_parity
	_check(Afterimage.swap(p), "Recall Image swaps with the afterimage")
	_check(p.teleport_parity != parity_before and p._model_last_pos.is_equal_approx(p.global_position), "Recall Image marks the swap as a teleport and resets the walk origin")
	_check(Game.flat_dist(p.global_position, there) < 0.3 and Game.flat_dist(Afterimage.live_of(p).global_position, here) < 0.3, "the two trade places")

	# Light Delay: two Slip hits meanwhile make it land harder.
	var r: AbilityData = p.abilities["R"]
	var plain := await _light_delay(p, e1, r, 0)
	var slipped := await _light_delay(p, e1, r, 2)
	_check(plain > 0.0 and slipped > plain * (1.0 + r.slip_bonus * 2.0) * 0.9, "two Slip hits make Light Delay land harder (%d vs %d)" % [int(slipped), int(plain)])
	_check(Game.flat_dist(p.global_position, e1.global_position) < 2.5, "Redshift reappears beside her target")

	# Online: the server describes the afterimage with its owner's look.
	p.start_dash(p.global_position + Vector3(0, 0, 2), 30.0)
	await _frames(2)
	img = Afterimage.live_of(p)
	img.set_meta("net_id", 4242)
	var server := DedicatedServer.new()
	var d: Dictionary = server._describe(img)
	server.free()
	_check(d.get("kind") == "afterimage" and str(d.get("data", "")).ends_with("redshift.tres"), "the server describes it as an afterimage of Redshift")
	var pup := Afterimage.new()
	pup.setup_puppet(p.team, load(str(d.data)), str(d.name), float(d.get("life", 1.5)))
	_check(pup.unit_name == p.unit_name and pup.targetable and pup.radius == p.radius, "a client builds the same afterimage from it")
	pup.free()


## Light Delay on `t` with `slips` Slip hits during the delay; the damage it dealt.
func _light_delay(p, t, r: AbilityData, slips: int) -> float:
	t.hp = t.max_hp
	t.shield = 0.0
	_place(p, Vector3(-6, 0, 0))
	_place(t, Vector3(-3, 0, 0))
	await _wait(0.3)
	AbilityRunner.execute(p, r, t.global_position)
	var marks := Construct.of_kind("delay", p)
	_check(marks.size() == 1, "Light Delay marks the target")
	for i in slips:
		marks[0].note_slip()
	var hp0: float = t.hp
	Unit.pending_crit = Crits.NONE
	await _wait(r.delay + 0.3)
	return hp0 - t.hp
