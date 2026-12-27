extends Node
## A Manager Night team sheet: what the game accepts, what each setting does to
## a bot, and that bots without a sheet are left alone
## (core/bot_sheet.gd, data/bot_sheet_rules.tres).

var _failed := false


func _ready() -> void:
	_check_parse()
	_check_rules()
	_check_bots()
	BotSheet.clear()
	print("bot_sheet_smoke %s" % ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _ok(condition: bool, what: String) -> void:
	if not condition:
		_failed = true
		push_error("bot_sheet_smoke: " + what)


## JSON numbers arrive as floats, so go through text as the server does.
func _json(sheet: Dictionary) -> Variant:
	return JSON.parse_string(JSON.stringify(sheet))


func _sheet() -> Dictionary:
	var average := BotSheet.average()
	var players := []
	for player in average.players:
		var row: Dictionary = player.duplicate(true)
		row.pool = []
		players.append(row)
	return {"version": 1, "players": players, "plan": average.plan.duplicate(), "bans": []}


func _check_parse() -> void:
	_ok(BotSheet.parse(_json(_sheet())) != null, "the average sheet is refused: " + BotSheet.error)
	var over := _sheet()
	over.players[0].skills.farming = 4
	_ok(BotSheet.parse(_json(over)) == null, "41 points are accepted")
	over.players[1].skills.farming = 1
	_ok(BotSheet.parse(_json(over)) != null, "40 points after a trade are refused")
	for change: Callable in [
		func(s: Dictionary) -> void: s.players.pop_back(),
		func(s: Dictionary) -> void: s.players[2].style = 6,
		func(s: Dictionary) -> void: s.players[2].style = 2.5,
		func(s: Dictionary) -> void: s.players[2].lane = "top",
		func(s: Dictionary) -> void: s.players[2].name = s.players[1].name,
		func(s: Dictionary) -> void: s.players[2].pool = ["../secret"],
		func(s: Dictionary) -> void: s.bans = ["beepis", "beepis"],
		func(s: Dictionary) -> void: s.plan.erase("towers"),
	]:
		var bad := _sheet()
		change.call(bad)
		_ok(BotSheet.parse(_json(bad)) == null, "a broken sheet is accepted: " + JSON.stringify(bad).left(80))
		_ok(BotSheet.error != "", "a broken sheet gives no reason")


## Every table names real BotTuning values, with five steps that move one way.
func _check_rules() -> void:
	var rules := BotSheetRules.get_rules()
	var tuning := BotTuning.get_rules()
	for table: Dictionary in [rules.farming, rules.reactions, rules.fight_sense, rules.map_sense, rules.style, rules.group_up, rules.objectives, rules.towers]:
		for key: String in table:
			_ok(key in tuning, "BotTuning has no value named " + key)
			_ok(typeof(table[key][2]) == typeof(tuning.get(key)), key + " has the wrong type")
			_steps(key, table[key].map(func(v) -> float: return float(v)))
	for key: String in ["miss_last_hit", "camp_rest", "decision_interval", "ability_delay", "odds_error", "awareness_range", "ward_delay"]:
		_steps(key, rules.get(key))


func _steps(key: String, values: Array) -> void:
	_ok(values.size() == 5, key + " needs five steps")
	var up := true
	var down := true
	for i in range(1, values.size()):
		up = up and values[i] >= values[i - 1]
		down = down and values[i] <= values[i - 1]
	_ok(up or down, key + " goes both ways")


func _bot(team: int, seat: int, ai: BotAI) -> BotAI:
	var champ := Champion.new()
	champ.team = team
	ai.champ = champ
	ai.follow_sheet(BotSheet.for_team(team), seat)
	return ai


func _free(bots: Array) -> void:
	for bot: BotAI in bots:
		bot.champ.free()
		bot.free()


func _check_bots() -> void:
	var shared := BotTuning.get_rules()
	var before := shared.aggression
	var sheet := BotSheet.average()
	sheet.players[0].skills = {"farming": 1, "reactions": 1, "fight_sense": 1, "map_sense": 1}
	sheet.players[0].style = 5
	sheet.players[4].skills = {"farming": 5, "reactions": 5, "fight_sense": 5, "map_sense": 5}
	sheet.plan.group_up = 5
	BotSheet.set_team(0, sheet)
	var low := _bot(0, 0, BotAI.new())
	var high := _bot(0, 4, BotAI.new())
	var jungle := _bot(0, 0, JungleAI.new())
	var plain := _bot(1, 0, BotAI.new())
	_ok(low.miss_last_hit_chance > high.miss_last_hit_chance, "Farming doesn't change missed last hits")
	_ok(low.decision_interval > high.decision_interval, "Reactions doesn't change the decision interval")
	_ok(low.awareness_range < high.awareness_range, "Map Sense doesn't change what it notices")
	_ok(low.tune.aggression > high.tune.aggression, "style doesn't change bravery")
	_ok(jungle._camp_rest > 0.0, "a poor farmer clears camps without a pause")
	_ok(BotTuning.for_team(0).squad_early > shared.squad_early, "the team plan isn't used")
	_ok(is_equal_approx(high._reading(), 1.0), "Fight Sense 5 misreads fights")
	var off := false
	for i in 20:
		low._misread_until = -INF
		off = off or not is_equal_approx(low._reading(), 1.0)
	_ok(off, "Fight Sense 1 reads every fight right")
	_ok(plain.tune == shared and is_equal_approx(shared.aggression, before), "the other team's bots changed")
	_ok(is_equal_approx(plain._reading(), 1.0) and is_equal_approx(plain.decision_interval, BotAI.DECISION_INTERVAL) \
		and plain._delay_scale == 1.0 and not plain._sticky_misses, "bots without a sheet changed")
	_free([low, high, jungle, plain])
	BotSheet.clear()
	_ok(BotTuning.for_team(0) == shared and BotSheet.for_team(0) == null, "clear() leaves a sheet behind")
