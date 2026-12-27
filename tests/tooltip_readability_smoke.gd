extends Node
## Readable tooltips and the draft turn banner (content plan week 1, item 4).
## Ability and item tooltips render through TooltipFormat: bold title, the
## current rank in gold, KIN/NRG colored, no BBCode leaking into the text for
## any ability or item. Scoreboard item tooltips say whose item it is and
## what it does. The Voyager select turn banner names the team banning or
## picking, in its color.

const Held := preload("res://tests/held.gd")

var failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_formatting()
	if not ["stowaway", "torque", "klaxon"].any(Held.out):
		_wave_one_cc()
		_passive_amounts()
		_wave_one_talents()
	_sharkbite_card()
	_every_ability_and_item()
	_item_text()
	_turn_banner()
	print("ALL PASSED: 0 failure(s)" if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _parsed(text: String) -> String:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.text = TooltipFormat.bbcode(text)
	var out := l.get_parsed_text()
	l.free()
	return out


func _formatting() -> void:
	var text := "[Q] Sail Shot  (ultimate)\nDeals 80 / [110] / 140 (+60% NRG) energy damage and stuns for 1 s.\nMana 50    Cooldown 8 s\nRight now: 120 energy damage"
	var bb := TooltipFormat.bbcode(text)
	_check(bb.contains("[font_size=%d]" % TooltipFormat.TITLE_SIZE), "the title is drawn bigger")
	_check(bb.contains("[bgcolor="), "the key is a badge")
	_check(bb.contains("[color=#%s]110[/color]" % TooltipFormat.COL_RANK.to_html(false)), "the current rank is gold")
	_check(bb.contains(DarkRelay.ENERGY_TEXT.to_html(false)), "NRG is colored")
	_check(bb.contains(TooltipFormat.COL_CC.to_html(false)), "crowd control is colored")
	_check(bb.contains(TooltipFormat.COL_NOW.to_html(false)), "Right now stands out")
	var parsed := _parsed(text)
	_check(parsed.contains("80 / 110 / 140") and not parsed.contains("[110]"), "the rank list reads cleanly (%s)" % parsed.get_slice("\n", 1))
	_check(parsed.contains("Sail Shot") and parsed.contains("Cooldown 8 s"), "the text survives formatting")
	var odd := "[lb] stays [b]literal[/b]"
	_check(_parsed("Title\n" + odd).contains(odd), "brackets in text are escaped, not read as BBCode")
	var tip := DarkRelay.tooltip(text)
	_check(tip is RichTextLabel and tip.get_meta("plain_text", "") == text, "DarkRelay.tooltip is rich text and keeps the plain text")
	tip.free()


func _clean(parsed: String) -> bool:
	return not (parsed.contains("[color") or parsed.contains("[/") or parsed.contains("[b]") or parsed.contains("[font") or parsed.contains("\u0001"))


func _every_ability_and_item() -> void:
	var bad := PackedStringArray()
	var n := 0
	for d: ChampionData in ChampionSelect.find_champions():
		for a in d.abilities:
			if a == null:
				continue
			for rank in [0, 2]:
				var text := AbilityText.describe(a, null, rank)
				n += 1
				if not _clean(_parsed(text)):
					bad.append("%s %s" % [d.display_name, a.key])
	_check(n > 50 and bad.is_empty(), "%d ability tooltips format without leaking tags %s" % [n, bad])
	bad.clear()
	n = 0
	for it: ItemData in Shop.all_items():
		n += 1
		var text := TooltipFormat.item_text(it, "Kite, enemy")
		var parsed := _parsed(text)
		if not _clean(parsed) or not parsed.begins_with(it.display_name):
			bad.append(it.id)
	_check(n > 50 and bad.is_empty(), "%d item tooltips format cleanly %s" % [n, bad])


func _wave_one() -> Array:
	return ["stowaway", "torque", "klaxon"].map(func(id: String) -> ChampionData: return load("res://data/%s.tres" % id))


func _wave_one_cc() -> void:
	var expected := {
		"stow": "are stunned for 0.5 s",
		"jump_ship": "silencing it for 0.75 s",
		"lug_wrench": "stun it for 0.5 s on arrival",
		"all_hands": "taunting it for 1 / 1.1 / 1.2 / 1.3 s",
		"red_alert": "taunt enemy Voyagers within",
	}
	var seen := {}
	for kit: ChampionData in _wave_one():
		for a in kit.abilities:
			if not expected.has(a.kind):
				continue
			var effect := AbilityText.effect(a, 0, false)
			var has_generic := effect.contains("Stuns for ") or effect.contains("Silences for ") or effect.contains("Taunts enemies hit for ")
			_check(effect.contains(expected[a.kind]) and not has_generic, "%s explains its crowd control once" % a.display_name)
			if a.kind == "red_alert":
				_check(effect.contains("1.5 / 1.75 / 2 s"), "Red Alert shows its taunt duration at every rank")
			seen[a.kind] = true
	_check(seen.size() == expected.size(), "checked all five Wave 1 tooltips")


func _wave_one_talents() -> void:
	for kit in _wave_one():
		var c := Champion.new()
		c.apply_data(kit, 0)
		for tier in kit.talents:
			for index in tier.options.size():
				var option: TalentOption = tier.options[index]
				for key in option.ability_mods:
					var a: AbilityData = c.base_abilities[key]
					var before := AbilityText.describe(a, c, 1)
					c.talent_picks[tier.level] = index
					c._refresh_ability(key)
					var after := AbilityText.describe(a, c, 1)
					_check(before != after, option.display_name + " updates ability text or cooldown")
					if option.display_name == "Barbed Hook":
						_check(after.count("25%") == 1, "Barbed Hook explains the slow once")
					c.talent_picks.clear()
					c._refresh_ability(key)
		c.free()
	var breakout := AbilityText.effect(load("res://data/stowaway.tres").abilities[3])
	_check("12 m of you and 8 m of the target" in breakout, "Breakout explains both minion distance checks")


func _sharkbite_card() -> void:
	var card := ChampionHoverCard.new()
	card._data = preload("res://data/sharkbite.tres")
	for base in card._data.abilities:
		var jarvis: AbilityData = base.form_variant
		_check(card._key_of(base) == base.key and card._key_of(jarvis) == "Jarvis " + base.key, "Hover card distinguishes " + base.key + " in both forms")
		_check("Mana" not in AbilityText.cost_text(base) and "Mana" not in AbilityText.cost_text(jarvis), "Both Sharkbite forms omit mana")
	card.free()


func _passive_amounts() -> void:
	var panel := ChampionPanel.new()
	var torque := Champion.new()
	torque.apply_data(load("res://data/torque.tres"), 0)
	panel.champ = torque
	torque.talent_picks[10] = 1
	torque.spin = 20.0
	var text := panel._passive_tooltip()
	_check("10% of max health" in text and "Stored spin: 20 / 66" in text, "Flywheel shows Overspin capacity and current spin")
	var klaxon := Champion.new()
	klaxon.apply_data(load("res://data/klaxon.tres"), 0)
	panel.champ = klaxon
	_check("Now: 12%" in panel._passive_tooltip(), "Drawn Fire displays a percentage")
	panel.free()
	torque.free()
	klaxon.free()


func _item_text() -> void:
	var found: ItemData = null
	for it: ItemData in Shop.all_items():
		if it.stat_text().contains(", ") and it.description.contains("\n\n") and it.cost > 0:
			found = it
			break
	_check(found != null, "an item with stats and an effect to test")
	if found == null:
		return
	var text := TooltipFormat.item_text(found, "Kite, enemy")
	var lines := text.split("\n")
	_check(lines[0] == "%s  (Kite, enemy)" % found.display_name, "the title names the owner (%s)" % lines[0])
	_check(text.count("\n• ") == found.stat_text().split(", ").size(), "each stat gets its own line")
	_check(text.contains(found.description.split("\n\n")[1].substr(0, 20)) or found.description.split("\n\n")[1].begins_with("Starter") or found.description.split("\n\n")[1].begins_with("Advanced"), "it says what the item does")
	_check(text.contains("Cost %d gold" % found.cost), "it shows the price")
	var flavor := found.description.split("\n\n")[0]
	_check(not text.contains(flavor.substr(0, 25)), "the flavor line is left out")


func _seat(n: String, peer: int) -> Dictionary:
	return {"name": n, "peer": peer, "ready": true}


func _dseat() -> Dictionary:
	return {"pick": "", "hover": "", "spells": [], "human": true, "name": "x"}


func _turn_banner() -> void:
	var lobby: LobbyScreen = load("res://ui/lobby_screen.gd").new()
	lobby._champions = ChampionSelect.find_champions()
	for c in lobby._champions:
		lobby._by_path[c.resource_path] = c
	lobby._build()
	var net := DedicatedServer.new()
	net.lobby = {"phase": DedicatedServer.PHASE_DRAFT, "map": MatchSetup.MAP_PRIME, "team_size": 2,
		"team_count": 2, "seats": [[_seat("Me", 1), _seat("Mate", 3)], [_seat("Them", 2), _seat("Bot", 0)]], "you": 1, "leader": 1, "team": 0, "seat": 0}
	var st := {"phase": Draft.PHASE_BAN, "tournament": true, "banning_team": Game.TEAM_RED, "turn": 0, "turns": 4,
		"teams": [[_dseat(), _dseat()], [_dseat(), _dseat()]], "bans": [["", ""], ["", ""]], "active": [[1, 0, 0]],
		"picking_team": -1, "time_left": 20.0, "reserve": [], "team_locks": [[], []]}
	net.draft_state = st
	lobby.net = net
	lobby._time_left = 20.0
	lobby._refresh()
	var label: Label = lobby._turn_label
	_check(lobby._turn_banner.visible and label.text.begins_with("RED TEAM IS BANNING"), "tournament ban: the banner names the banning team (%s)" % label.text)
	_check(label.text.contains("20 s"), "the banner shows the timer")
	_check(lobby._bans.text.contains("banning now"), "the bans line marks the banning team")
	var red_box: Dictionary = lobby._team_boxes[1]
	_check((red_box.panel.get_theme_stylebox("panel") as StyleBoxFlat).border_width_top >= 2, "the banning team's column is lit")
	st.banning_team = Game.TEAM_BLUE
	st.active = [[0, 0, 0]]
	lobby._refresh()
	_check(label.text.begins_with("YOUR TURN TO BAN") and lobby._turn_mine, "our ban turn says so and pulses (%s)" % label.text)
	# Standard draft: teams ban at once, other teams' bans are hidden.
	st.tournament = false
	st.banning_team = -1
	st.active = [[0, 0, 0]]
	net.lobby.seat = 1
	lobby._refresh()
	_check(label.text.begins_with("YOUR TEAM IS BANNING"), "standard ban, a teammate banning: your team is banning (%s)" % label.text)
	st.active = []
	lobby._refresh()
	_check(label.text.begins_with("BAN PHASE"), "standard ban, our bans done: all teams ban at once (%s)" % label.text)
	net.lobby.seat = 0
	st.phase = Draft.PHASE_PICK
	st.picking_team = Game.TEAM_BLUE
	st.active = [[0, 0, -1]]
	lobby._refresh()
	_check(label.text.begins_with("YOUR TURN TO PICK"), "our pick turn (%s)" % label.text)
	st.picking_team = Game.TEAM_RED
	st.active = [[1, 0, -1]]
	lobby._refresh()
	_check(label.text.begins_with("RED TEAM IS PICKING"), "the other team picking (%s)" % label.text)
	net.lobby.phase = DedicatedServer.PHASE_LOBBY
	lobby._refresh()
	_check(not lobby._turn_banner.visible, "no banner in the lobby")
	lobby.free()
	net.free()
