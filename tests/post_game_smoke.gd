extends Node
## Headless test for post-game stats and the MVP pick, on The Spire (1v1,
## single lane) and Relay Prime (5v5). Run from the project folder:
##   godot --headless --path . res://tests/post_game_smoke.tscn
## 1. Damage to champions is credited by type (kinetic, energy, true), with
##    overkill left out; the victim's damage taken and mitigated match.
## 2. Healing and shielding are credited to the champion who gave them (on
##    allies separately); regeneration earns nothing; a smaller shield over a
##    bigger one adds nothing.
## 3. Crowd control, gold earned, first blood, sprees, multi-kills, deaths and
##    tower takedowns (a minion's last hit still credits recent damage) and
##    objective takedowns (5v5 Relay creature) count.
## 4. The MVP formula: a player who leads every metric on the winning team
##    scores 100 x (1 + win_bonus); KDA and the other metrics both matter.
## 5. When the match ends the post-game screen shows every champion, fits
##    1280 x 720, has a hover breakdown, and Tab swaps to the scoreboard.
## 6. It opens on the Summary (ui/results_summary.gd): who stands in front,
##    what the account earned, the new skins, and the way to the other tabs.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_formula()
	_summary_rules()
	for size in [1, 5]:
		await _run(size)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _champs(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			out.append(u)
	return out


func _near(a: float, b: float, tol := 0.6) -> bool:
	return absf(a - b) <= tol


## A synthetic stats row with every key, all zero.
func _row(id: int, team: int) -> Dictionary:
	return {
		"id": id, "team": team, "name": "P%d" % id, "champion": "", "class": "", "level": 1,
		"kills": 0, "deaths": 0, "assists": 0, "cs": 0, "monsters": 0, "gold": 0, "gold_earned": 0,
		"items": [], "damage_to_champions": [0.0, 0.0, 0.0], "damage_total": 0.0,
		"damage_to_structures": 0.0, "damage_taken": [0.0, 0.0, 0.0], "damage_mitigated": 0.0,
		"healing": 0.0, "healing_allies": 0.0, "shielding": 0.0, "shielding_allies": 0.0,
		"cc_seconds": 0.0, "towers": 0, "objectives": 0, "wards_placed": 0, "wards_destroyed": 0,
		"first_blood": false, "largest_spree": 0, "largest_multi_kill": 0, "time_dead": 0.0,
	}


func _formula() -> void:
	print("\n==== MVP formula")
	var rules := MvpRules.get_rules()
	var total := 0.0
	for m in rules.weights():
		total += rules.weights()[m]
	_check(_near(total, 100.0, 0.01), "the default weights add up to 100 (%.1f)" % total)

	# A player who leads every metric, on the winning team.
	var star := _row(1, 0)
	star.merge({"kills": 5, "assists": 3, "deaths": 1, "cs": 100, "gold_earned": 9000,
		"damage_to_champions": [5000.0, 3000.0, 0.0], "damage_taken": [4000.0, 0.0, 0.0],
		"damage_mitigated": 2000.0, "healing_allies": 500.0, "shielding_allies": 500.0,
		"cc_seconds": 10.0, "towers": 2, "objectives": 1, "wards_placed": 5}, true)
	var other := _row(2, 1)
	other.merge({"kills": 1, "deaths": 5, "cs": 50, "gold_earned": 4500,
		"damage_to_champions": [2000.0, 0.0, 0.0]}, true)
	var rows := [star, other]
	MatchStats.score_rows(rows, 0, rules)
	_check(_near(star.score, 100.0 * (1.0 + rules.win_bonus), 0.2), "leading every metric on the winning team scores %.1f (%.1f)" % [100.0 * (1.0 + rules.win_bonus), star.score])
	_check(star.mvp and not other.mvp, "they are MVP")
	_check(_near(other.parts.damage, rules.damage * 2000.0 / 8000.0, 0.1), "a share of the best damage earns that share of its weight (%.1f)" % other.parts.damage)
	_check(_near(other.parts.kill_participation, rules.kill_participation, 0.1), "kill participation is a share of the team's kills, not normalized (%.1f)" % other.parts.kill_participation)

	# KDA alone doesn't decide it: a 0-kill enchanter who kept the team alive
	# and did the objectives beats a 3/0/0 who did nothing else.
	var kda_only := _row(3, 0)
	kda_only.merge({"kills": 3, "deaths": 0}, true)
	var enchanter := _row(4, 0)
	enchanter.merge({"assists": 2, "deaths": 1, "healing_allies": 4000.0, "shielding_allies": 3000.0,
		"damage_taken": [3000.0, 1000.0, 0.0], "damage_mitigated": 1500.0, "cc_seconds": 12.0,
		"towers": 3, "objectives": 2, "gold_earned": 6000, "wards_placed": 8,
		"damage_to_champions": [800.0, 1200.0, 0.0], "cs": 40}, true)
	var feeder := _row(5, 1)
	feeder.merge({"deaths": 5}, true)
	rows = [kda_only, enchanter, feeder]
	MatchStats.score_rows(rows, 0, rules)
	_check(enchanter.mvp, "a support who led the other metrics beats a pure-KDA player (%.1f vs %.1f)" % [enchanter.score, kda_only.score])
	_check(kda_only.parts.kda > enchanter.parts.kda, "the better KDA still earns more KDA points")
	_check(MatchStats.top_reasons(enchanter, 3).size() == 3, "the MVP card has three reasons: " + ", ".join(MatchStats.top_reasons(enchanter, 3)))

	# A losing player who outscored everyone is ACE, not MVP: the MVP is the
	# winning team's best.
	var loser_star := _row(8, 1)
	loser_star.merge({"kills": 6, "assists": 2, "deaths": 1, "cs": 120, "gold_earned": 9000,
		"damage_to_champions": [6000.0, 2000.0, 0.0]}, true)
	var winner_meh := _row(9, 0)
	winner_meh.merge({"kills": 1, "deaths": 2, "cs": 30, "gold_earned": 3000,
		"damage_to_champions": [900.0, 0.0, 0.0]}, true)
	var winner_less := _row(10, 0)
	winner_less.merge({"deaths": 4}, true)
	rows = [loser_star, winner_meh, winner_less]
	MatchStats.score_rows(rows, 0, rules)
	_check(winner_meh.mvp and not loser_star.mvp, "the MVP comes from the winning team (%.1f vs the loser's %.1f)" % [winner_meh.score, loser_star.score])
	_check(loser_star.ace and not winner_meh.ace and not winner_less.ace, "the losing side's best player is ACE")

	# Ties go to the better KDA.
	var a := _row(6, 0)
	var b := _row(7, 1)
	b.merge({"deaths": 0}, true)
	rows = [a, b]
	MatchStats.score_rows(rows, -1, rules)
	_check(rows.filter(func(r) -> bool: return r.mvp).size() == 1, "exactly one MVP even when nobody scored")


func _summary_rules() -> void:
	print("\n==== Summary")
	var mvp := _row(1, 0)
	mvp.mvp = true
	var me := _row(2, 1)
	_check(ResultsSummary.lead_of([mvp, me], 0, 0, 3) == mvp, "the MVP stands in front after a win")
	_check(ResultsSummary.lead_of([mvp, me], 0, 1, 2) == me, "your own Voyager stands in front after a loss")
	_check(ResultsSummary.lead_of([mvp, me], 0, -1, -1) == mvp, "a spectator sees the MVP")
	_check(ResultsSummary.lead_of([], 0, 1, 2).is_empty(), "no players, nobody in front")

	var summary := ResultsSummary.new()
	_check(summary.count_up("12 / 3 / 1,840", 0.5) == "6 / 1 / 920" and summary.count_up("61.5%", 1.0) == "61.5%", "every number in a line counts up")
	summary.free()

	var skin := ""
	var voyager := ""
	for s: String in VoyagerSkins.catalog():
		if int(VoyagerSkins.catalog()[s].get("tier", 0)) == 0:
			skin = s
			voyager = VoyagerSkins.catalog()[s].voyager
			break
	var state := {"level": 13, "into": 100, "need": 400, "mastery": {"ranks": [200, 800, 1800], "skin_rank": 3, "xp": {}, "rewards": []},
		"skins": {"all": VoyagerSkins.of(voyager), "owned": [skin], "worn": {}, "season_only": []}, "season": {"tier_xp": 300, "tiers": 50, "xp": 4230}}
	var last := {"voyager": voyager, "xp": 305, "level": 13, "level_before": 12, "parts": [{"what": "time", "xp": 205}, {"what": "missions", "xp": 100}],
		"mastery": {"xp": 900, "rank": 2, "rank_before": 2}, "season": {"tier": 14, "tier_before": 14, "rewards": []}}
	var bars := ResultsSummary.bars_of(last, state)
	_check(bars.size() == 3, "level, mastery and season fill")
	_check(bars[0].was == "Level 12" and bars[0].name == "Level 13" and bars[0].up and _near(bars[0].to, 0.25, 0.001), "the level bar goes over the top into the new level")
	_check(bars[1].gain == 205 and not bars[1].up and _near(bars[1].to, 0.1, 0.001), "missions don't count for the Voyager's mastery")
	_check(_near(bars[2].to, 0.1, 0.001) and bars[2].name == "Season Tier 14", "the season bar shows the tier")
	_check(ResultsSummary.bars_of({}, {"no_level": true}).is_empty(), "nothing earned, no bars")
	_check(ResultsSummary.new_skins(last, state).is_empty(), "no new skin in an ordinary match")
	last.season.rewards = [{"kind": "skin", "id": skin}, {"kind": "credits", "credits": 100}, {"kind": "skin", "id": "from_the_future"}]
	_check(ResultsSummary.new_skins(last, state) == [skin], "a season skin gets its reveal, one this build doesn't know doesn't")
	last.season.rewards = []
	last.mastery = {"xp": 1805, "rank": 3, "rank_before": 2}
	var opened := ResultsSummary.new_skins(last, state)
	_check(skin in opened and opened.all(func(s: String) -> bool: return VoyagerSkins.catalog()[s].voyager == voyager), "reaching the mastery for a Voyager's basic skins shows them")


func _run(size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	print("\n==== %s, %dv%d" % [MatchSetup.map_name(size), size, size])
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)
	var blue := _champs(Game.TEAM_BLUE)
	var red := _champs(Game.TEAM_RED)
	_check(blue.size() == size and red.size() == size, "%d Voyagers per team" % size)
	# Measure base mitigation, healing and shielding without Reactor modifiers.
	for c in blue + red:
		c.reactor_page = {}
		c.recalculate_stats()
		c.stats = MatchStats.new()
		c.global_position = Vector3(0, 0, 0)
	var me: Champion = Game.player
	var foe: Champion = red[0]

	print("\n== Damage by type")
	foe.shield = 0.0
	foe.hp = foe.max_hp
	var k := foe.take_damage(100.0, me, Unit.DMG_KINETIC)
	var e := foe.take_damage(100.0, me, Unit.DMG_ENERGY)
	var t := foe.take_damage(50.0, me, Unit.DMG_TRUE)
	var s := me.stats
	_check(_near(s.damage_to_champions[0], k) and _near(s.damage_to_champions[1], e) and _near(s.damage_to_champions[2], t),
		"damage to Voyagers by type: %.0f kinetic, %.0f energy, %.0f true" % s.damage_to_champions)
	_check(_near(MatchStats._sum(foe.stats.damage_taken), k + e + t), "the victim took the same (%.0f)" % MatchStats._sum(foe.stats.damage_taken))
	_check(_near(foe.stats.damage_mitigated, 200.0 - k - e), "what armor and energy resist stopped counts as mitigated (%.0f)" % foe.stats.damage_mitigated)
	var before := s.damage_to_champions_total()
	foe.grant_shield(40.0, 3.0)
	foe.hp = 30.0
	foe.respawn_left = 999.0
	foe.take_damage(10000.0, me, Unit.DMG_TRUE)
	_check(not foe.alive, "a big hit kills")
	_check(_near(s.damage_to_champions_total() - before, 70.0), "overkill doesn't count: only health and shield left (%.0f)" % (s.damage_to_champions_total() - before))
	_check(me.kills == 1 and s.first_blood and s.largest_spree == 1, "the kill, first blood and a spree of 1 count")
	_check(foe.deaths == 1, "the victim's death counts")
	if size > 1:
		var foe2: Champion = red[1]
		foe2.respawn_left = 999.0
		foe2.hp = 1.0
		foe2.shield = 0.0
		foe2.take_damage(100.0, me, Unit.DMG_KINETIC)
		_check(s.largest_multi_kill == 2 and s.largest_spree == 2, "a second kill within 10 s is a double kill (multi %d, spree %d)" % [s.largest_multi_kill, s.largest_spree])
		_check(not red[0].stats.first_blood, "only the first kill is first blood")
		me.hp = 1.0
		me.shield = 0.0
		me.respawn_left = 999.0
		me.take_damage(100.0, red[2], Unit.DMG_TRUE)
		_check(not me.alive and red[2].kills == 1 and not red[2].stats.first_blood, "a later kill isn't first blood")
		me.respawn_left = 0.0
		await _frames(3)
		_check(me.alive, "respawned")
		_check(me.stats.time_dead > 0.0, "time dead counts (%.2f s)" % me.stats.time_dead)
		_check(me.stats.largest_spree == 2, "dying ends the spree, the record stays")

	print("\n== Healing, shielding, crowd control, gold")
	var ally = blue[1] if size > 1 else me
	ally.hp = ally.max_hp - 500.0
	ally.heal(100.0, me)
	_check(_near(s.healing, 100.0, 1.0), "a heal credits the healer (%.0f)" % s.healing)
	_check(_near(s.healing_allies, 100.0 if ally != me else 0.0, 1.0), "healing on allies counts separately (%.0f)" % s.healing_allies)
	var healed := s.healing
	ally.heal(50.0)
	_check(_near(s.healing, healed), "regeneration (no source) credits nobody")
	ally.hp = ally.max_hp - 10.0
	ally.heal(500.0, me)
	_check(_near(s.healing - healed, 10.0, 0.5), "only health actually restored counts (%.1f)" % (s.healing - healed))
	ally.shield = 0.0
	ally.grant_shield(80.0, 3.0, me)
	_check(_near(s.shielding, 80.0), "a shield credits the giver (%.0f)" % s.shielding)
	ally.grant_shield(50.0, 3.0, me)
	_check(_near(s.shielding, 80.0), "a smaller shield over a bigger one adds nothing")
	var target = red[size - 1]
	if not target.alive:
		target.revive_now() if target.has_method("revive_now") else null
	target.mark_cc(me, 1.5, true)
	_check(_near(s.cc_seconds, 1.5, 0.01), "a stun on an enemy Voyager counts (%.1f s)" % s.cc_seconds)
	var earned := s.gold_earned
	Game.award_gold(me, 100.0, false)
	_check(_near(s.gold_earned - earned, 100.0, 0.01), "gold earned counts what was paid")

	print("\n== Tower takedown")
	var tower = null
	for u in Game.units:
		if is_instance_valid(u) and u is Tower and u.alive and u.team == Game.TEAM_RED:
			var dealt: float = u.take_damage(50.0, me, Unit.DMG_KINETIC)
			if dealt > 0.0:
				tower = u
				break
	_check(tower != null, "a red tower takes damage from us")
	if tower != null:
		_check(s.damage_to_structures > 0.0, "damage to structures counts (%.0f)" % s.damage_to_structures)
		tower.die(null)
		_check(s.towers == 1, "a minion's last hit still credits our recent damage with the tower")

	if size == 5:
		print("\n== Objective takedown")
		var beast := RelayBeast.new()
		beast.configure_beast(Game.rules)
		Game.world.add_child(beast)
		beast.global_position = Vector3(5, 0, 5)
		await _frames(1)
		beast.take_damage(50.0, ally, Unit.DMG_KINETIC)
		beast.take_damage(50.0, red[3], Unit.DMG_KINETIC)
		beast.die(me)
		_check(s.objectives == 1 and ally.stats.objectives == 1, "the Relay creature credits the killer and a teammate who hit it")
		_check(red[3].stats.objectives == 0, "the other team's damage on it earns nothing")
		_check(s.monsters == 1, "it counts as a monster kill for the killer")

	print("\n== Post-game screen")
	Game.match_time = 754.0
	Game.end_match(Game.TEAM_BLUE)
	await _frames(3)
	var hud: Hud = null
	for n in get_tree().root.find_children("*", "Hud", true, false):
		hud = n
	var pg: PostGameScreen = hud._post_game if hud != null else null
	_check(pg != null and pg.visible, "the post-game screen shows when the match ends")
	if pg == null:
		return
	var old_binds := Keybinds.bindings("scoreboard").duplicate()
	var custom_key := InputEventKey.new()
	custom_key.physical_keycode = KEY_F8
	Keybinds._apply("scoreboard", [custom_key])
	_check(pg._scoreboard_hint().contains("F8"), "footer follows a rebound scoreboard key")
	var old_team := pg.my_team
	pg.my_team = -1
	_check(pg._scoreboard_hint().contains(Keybinds.label("spectate_scoreboard")), "spectator footer uses spectator controls")
	pg.my_team = old_team
	Keybinds._apply("scoreboard", old_binds)
	_check(pg.rows.size() == 2 * size, "it lists every Voyager (%d)" % pg.rows.size())
	var mvp := MatchStats.mvp_of(pg.rows)
	_check(not mvp.is_empty(), "it names an MVP: %s (%.1f)" % [mvp.get("name", ""), mvp.get("score", 0.0)])
	var mine := pg.rows.filter(func(r) -> bool: return int(r.id) == pg.me_id)
	_check(mine.size() == 1 and mine[0].kills == me.kills, "our row is marked and matches our kills")
	_check(pg.map_name == MatchSetup.map_name(size, Game.map_id), "the header names the map (%s)" % pg.map_name)
	_check(PostGameScreen.WIDTH <= 1240.0 and pg.height() <= 700.0, "it fits 1280 x 720 (%d x %d)" % [int(PostGameScreen.WIDTH), int(pg.height())])
	_check(pg.in_summary() and pg.summary.visible and pg.summary._cells.size() <= 2 * size, "the results open on the Summary")
	_check(pg.summary.lead == mvp, "after a win the MVP stands in front")
	_check(pg.summary.stage == null, "no scene to draw without a picture")
	_check(pg.summary._tabs.get_children().map(func(b: Button) -> String: return b.text) == ["Summary", "Scoreboard", "Gold"], "the other tabs are on top")
	(pg.summary._tabs.get_node("Scoreboard") as Button).pressed.emit()
	_check(not pg.in_summary() and not pg.summary.visible, "a click opens the scoreboard")
	pg.open_tab("Summary")
	_check(pg.in_summary() and pg.summary.visible, "and the Summary comes back")
	pg.open_tab("Scoreboard")
	await _frames(1)
	var tip := ""
	if not pg._row_rects.is_empty():
		tip = pg.get_tooltip((pg._row_rects[0][0] as Rect2).get_center())
	_check("Damage To Voyagers" in tip and "Kinetic" in tip and "MVP Score" in tip, "hovering a row shows its breakdown")
	await _check_gold(pg)
	Input.action_press("scoreboard")
	await _frames(2)
	_check(not pg.visible and hud._scores.visible, "holding Tab swaps to the scoreboard")
	Input.action_release("scoreboard")
	await _frames(2)
	_check(pg.visible and not hud._scores.visible, "letting go brings the post-game screen back")


## The Gold tab, and the card on a player's gold (ui/gold_sources.gd).
func _check_gold(pg: PostGameScreen) -> void:
	print("\n== Where gold came from")
	var grouped := []
	for keys in MatchStats.GOLD_GROUPS.values():
		grouped.append_array(keys)
	grouped.sort()
	var every := MatchStats.GOLD_SOURCES.keys()
	every.sort()
	_check(grouped == every and every.all(func(key: String) -> bool: return GoldSources.NAMES.has(key)), "every gold source has a name and one group")
	_check(GoldSources.lines({"from_the_future": 50, "other": 7}) == [["Other", 57.0, GoldSources.COLORS[5]]] and MatchStats.gold_groups({"from_the_future": 50})[5] == 50.0,
		"a source from a newer server counts as Other")
	_check(pg.tab_names() == ["Scoreboard", "Gold"], "the screen has a Gold tab")
	var cell: Rect2 = pg._gold_rects[0][0]
	var over := InputEventMouseMotion.new()
	over.position = cell.get_center() * pg._s
	pg._gui_input(over)
	_check(pg._gold_at(pg._mouse) == pg._gold_rects[0] and pg.get_tooltip(over.position) == "", "pointing at a player's gold opens the card, not the row's tooltip")
	for g in pg._gold_rects:
		var card := GoldSources.card_rect(pg, g[0], g[1])
		if not Rect2(0, 0, pg._w, pg.height() - PostGameScreen.FOOT_H).encloses(card):
			_check(false, "%s's card stays on the screen, above the buttons" % g[1].name)
	await _frames(2)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = (TopPlaysView.tab_rect(1).get_center() + Vector2(0, PostGameScreen.HERO_H)) * pg._s
	pg._gui_input(click)
	await _frames(2)
	var paid := pg.rows.filter(func(r: Dictionary) -> bool: return not r.gold_by_source.is_empty())
	_check(pg.showing_gold() and pg._gold_rects.size() == paid.size(), "a click opens the Gold tab, with a card for everyone who earned gold")
	for r in pg.rows:
		var groups := MatchStats.gold_groups(r.gold_by_source)
		_check(absf(MatchStats._sum(groups) - r.gold_earned) <= r.gold_by_source.size(), "%s's groups add up to %d gold" % [r.name, r.gold_earned])
	click.position = (TopPlaysView.tab_rect(0).get_center() + Vector2(0, PostGameScreen.HERO_H)) * pg._s
	pg._gui_input(click)
	_check(not pg.showing_gold(), "a click on Scoreboard goes back")
	var rows := pg.rows
	pg.set_rows(rows.map(func(r: Dictionary) -> Dictionary:
		var old := r.duplicate()
		old.erase("gold_by_source")
		return old))
	await _frames(2)
	_check(not "Gold" in pg.tab_names() and pg._gold_rects.is_empty(), "a result from an older server has no Gold tab")
	pg.set_rows(rows)
	pg._mouse = Vector2(-1, -1)
	await _frames(1)
