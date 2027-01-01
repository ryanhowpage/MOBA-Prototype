extends Node
## Headless test for the livelier HUD: the banner for multikills and team wipes
## (KillBanner: what opens it, where it sits, when it gives way to the feed),
## abilities that light up when they come off cooldown, the glow of a ready
## ultimate, and the chunk of lost health that drains off the bars. Run from
## the project folder:
##   godot --headless --path . res://tests/livelier_hud_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const SIZES := [Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1024, 600), Vector2i(800, 600), Vector2i(2560, 1080), Vector2i(720, 1280)]

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _start() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	_drain()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_mode := setup.mode
	var was := Display.kill_banners
	Display.kill_banners = true
	for m in [[MatchSetup.Mode.CLASSIC, 5], [MatchSetup.Mode.THREE_TEAMS, 3], [MatchSetup.Mode.CLASSIC, 1]]:
		setup.mode = m[0]
		Game.picked_champion = setup.blue_team[0]
		Game.picked_team_size = m[1]
		Game.picked_bot_champions = [[], [], []]
		Game.picked_bot_lanes = [[], [], []]
		get_tree().change_scene_to_file("res://main.tscn")
		await _frames(5)
		for n in get_tree().root.find_children("*", "", true, false):
			if n is BotAI or n is JungleAI:
				n.queue_free()
		await _frames()
		var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
		await _banner(hud, m[1])
		if m[1] == 5:
			await _panel(hud._panel)
			await _overhead()
	setup.mode = old_mode
	Display.kill_banners = was
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _drain() -> void:
	print("\n== Lost health")
	var d := HealthDrain.new()
	_check(d.step(1000.0, 1000.0, 0.02) == 1000.0, "a full bar has no chunk")
	d.step(700.0, 1000.0, 0.02)
	_check(d.shown == 1000.0 and d.color().is_equal_approx(HealthDrain.FRESH.lerp(HealthDrain.OLD, 0.02 / HealthDrain.HOLD)), "a hit leaves a fresh chunk")
	for i in 30:
		d.step(700.0, 1000.0, 0.02)
	_check(d.shown < 1000.0 and d.shown > 700.0, "after a moment it drains (%.0f)" % d.shown)
	for i in 60:
		d.step(700.0, 1000.0, 0.02)
	_check(d.shown == 700.0, "and is gone within 2 seconds")
	d.step(600.0, 1000.0, 0.02)
	_check(d.step(900.0, 1000.0, 0.02) == 900.0, "healing past the chunk removes it")
	d.reset()
	d.step(1000.0, 1000.0, 0.02)
	var hp := 1000.0
	for i in 150:
		hp -= 5.0
		d.step(hp, 1000.0, 0.02)
	_check(d.shown - hp < 120.0, "a long burn doesn't pile up one huge chunk (%.0f)" % (d.shown - hp))


func _team(t: int) -> Array:
	return Game.voyagers.filter(func(u) -> bool: return u.team == t)


func _fall(victim, killer) -> void:
	victim.alive = false
	Game.unit_died.emit(victim, killer)


func _rise() -> void:
	for u in Game.voyagers:
		u.alive = true
		u.hp = u.max_hp


func _banner(hud: Hud, size: int) -> void:
	print("\n== Banner, teams of %d" % size)
	var b := hud._kill_banner
	# Only the HUD's part: nobody is paid, respawns or moves.
	for u in Game.voyagers:
		u.set_process(false)
	Game.unit_died.disconnect(Game._on_unit_died)
	b._age = 10.0
	get_tree().root.size = Vector2i(1920, 1080)
	hud._set_help_expanded(false)
	await _frames()
	print("help %s room %s screen %s" % [hud._help_scroll.get_rect(), hud._feed.get_rect(), hud.get_viewport().get_visible_rect()])
	var me = Game.player
	var foes := _team(Game.TEAM_RED)
	Game.match_time = 100.0
	_fall(foes[0], me)
	_check(not b.showing(), "one kill opens no banner")
	if size == 1:
		_check(not KillBanner.wiped(Game.TEAM_RED), "a team of one is never wiped")
		_rise()
		return
	Game.match_time += 5.0
	_fall(foes[1], me)
	_check(b.showing() and b._shown.title == "Double Kill" and b._shown.faces.size() == 2, "two kills in a row are a Double Kill")
	_check(b._shown.art != null and b._shown.team == me.team, "with the killer's art and team")
	Game.match_time += 5.0
	_fall(foes[2], me)
	_check(b._shown.title == "Triple Kill" and b._shown.sub == ("Team Wipe" if size == 3 else ""), "a third one changes it in place (%s, %s)" % [b._shown.title, b._shown.sub])
	# Someone else's kills wait for their turn.
	var mate = _team(me.team)[1]
	if size == 5:
		_rise()
		_fall(foes[3], mate)
		_fall(foes[4], mate)
		_check(b._shown.title == "Triple Kill" and b._next.get("title", "") == "Double Kill", "another Voyager's banner waits")
		b._time = KillBanner.MIN_SHOW
		await _frames()
		_check(b._shown.name == KillFeed.short_name(mate.unit_name) and b._next.is_empty(), "and then shows")
	b.clear()
	b._chains.clear()
	_rise()
	Game.match_time += 20.0
	for i in foes.size():
		Game.match_time += 11.0
		_fall(foes[i], me if i % 2 == 0 else mate)
	_check(b.showing() and b._shown.title == "Team Wipe" and b._shown.faces.size() == size, "the last of a team to fall is a Team Wipe")
	# A wider gap than the scoreboard's rule ends the chain.
	b.clear()
	_rise()
	Game.match_time += 11.0
	_fall(foes[0], me)
	_check(not b.showing(), "kills too far apart are no multikill")
	_fall(foes[1], foes[2])
	_check(not b.showing(), "a death to a teammate's own hand counts for nobody")
	Display.kill_banners = false
	_fall(foes[3 % size], me)
	_check(not b.showing(), "Settings can turn it off")
	Display.kill_banners = true
	_rise()
	await _places(hud, me, foes)
	b.clear()
	Game.unit_died.connect(Game._on_unit_died)


## Where the banner goes in every window: clear of the rest, and never below
## the announcements' own room. Without room the words go in the feed.
func _places(hud: Hud, me, foes: Array) -> void:
	var b := hud._kill_banner
	var feed := hud._feed
	var root := get_tree().root
	for sz in SIZES:
		root.size = sz
		for expanded in [true, false]:
			hud._set_help_expanded(expanded)
			b.clear()
			feed.clear_lines()
			b._chains.clear()
			await _frames()
			var low := feed.get_global_rect().end.y
			Game.match_time += 30.0
			_fall(foes[0], me)
			_fall(foes[1], me)
			for i in 4:
				feed.add_line("Somebody with a long name killed someone else", Color.WHITE)
			await _frames(3)
			var tag := "%dx%d help=%s" % [sz.x, sz.y, expanded]
			var r := b.get_global_rect()
			if b.showing():
				_check(Rect2(Vector2.ZERO, sz).encloses(r) and r.position.y >= TopBar.bar_size().y and r.end.y <= sz.y * 0.25, "%s: the banner sits under the score bar, high up (%s)" % [tag, r])
				_check(feed.get_global_rect().end.y <= low + 0.5, "%s: announcements reach no lower than without it" % tag)
				for c: Control in [feed, hud._minimap, hud._objectives, hud._corner, hud._help_scroll, hud._buffs]:
					if c != null and c.is_visible_in_tree():
						_check(not r.intersects(Rect2(c.get_global_rect().position, c.get_combined_minimum_size()) if c == hud._corner else c.get_global_rect()), "%s: clear of %s" % [tag, c.name])
			else:
				_check(feed._lines.any(func(e) -> bool: return e.label.text.ends_with(": Double Kill")), "%s: no room, so the feed says it" % tag)
			_check(b.showing() or sz.x < 1280, "%s: shows in a normal window" % tag)
			_rise()
	# The respawn countdown has its own spot.
	root.size = Vector2i(1280, 720)
	hud.set_process(false)
	hud._respawn.show()
	Game.match_time += 30.0
	_fall(foes[0], me)
	_fall(foes[1], me)
	await _frames(3)
	_check(not b.get_global_rect().intersects(hud._respawn.get_global_rect()) and not feed.get_global_rect().intersects(hud._respawn.get_global_rect()), "banner and feed clear the respawn countdown")
	hud._respawn.hide()
	hud.set_process(true)
	_rise()


func _panel(p: ChampionPanel) -> void:
	print("\n== Ability bar")
	var c = Game.player
	p.set_process(false)
	c.mana = c.max_mana
	for key in c.ability_order:
		c.ranks[key] = 1
		c.cooldowns[key] = 0.0
	p._watch(0.1)
	_check(p._flashes.is_empty(), "nothing lights up at the start")
	_check(p.ultimate_ready("R") and not p.ultimate_ready("Q"), "only a ready ultimate glows")
	c.cooldowns["Q"] = 3.0
	c.cooldowns["R"] = 60.0
	p._watch(1.0)
	_check(not p.ultimate_ready("R"), "no glow while it is on cooldown")
	c.cooldowns["Q"] = 0.0
	p._watch(0.1)
	_check(p._flashes.has("Q") and not p._flashes.has("R"), "Q lights up when its cooldown ends")
	p._watch(1.0)
	_check(p._flashes.is_empty(), "for a moment only")
	c.cooldowns["Q"] = 0.1
	p._watch(0.1)
	c.cooldowns["Q"] = 0.0
	p._watch(0.1)
	_check(p._flashes.is_empty(), "a blip never flashes")
	c.cooldowns["R"] = 0.0
	c.mana = 0.0
	_check(not p.ultimate_ready("R") or c.burst_mana_cost("R", c.abilities["R"]) <= 0.0, "no glow without the mana")
	c.mana = c.max_mana
	c.hp = c.max_hp
	p._watch(0.1)
	c.hp = c.max_hp * 0.5
	p._watch(0.1)
	_check(p._drain.shown == c.max_hp, "lost health stays on the bar as a chunk")
	c.hp = c.max_hp
	p.set_process(true)


func _overhead() -> void:
	print("\n== Bars over Voyagers")
	var u = _team(Game.player.team)[1]
	u.alive = true
	u.hp = u.max_hp
	u._update_bar()
	await _frames(1)
	u._update_bar()
	_check(not u._drain_fill.visible, "no chunk at full health")
	u.hp = u.max_hp * 0.6
	u._update_bar()
	_check(u._drain_fill.visible and is_equal_approx(u._drain_fill.scale.x, 0.4), "a hit leaves its chunk")
	for made in [Decoy.spawn(u, u.team, 2.0), Afterimage.spawn(u, 2.0)]:
		made._update_bar()
		_check(made._drain_fill.visible and absf(made._drain_fill.scale.x - u._drain_fill.scale.x) < 0.02, "%s has the same chunk" % made.get_script().get_global_name())
		made.free()
	var left: float = u._drain_fill.position.x - u.bar_width * 0.2
	_check(is_equal_approx(left, u.bar_width * 0.1), "right next to what is left")
	await _frames(5)
	u.hp = u.max_hp * 0.3
	u._update_bar()
	_check(not u._drain_fill.visible, "what was lost out of sight isn't shown")
