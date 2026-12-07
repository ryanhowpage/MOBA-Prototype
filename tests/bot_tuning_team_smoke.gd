extends Node


func _ready() -> void:
	var rules := BotTuning.get_rules()
	var original := rules.aggression
	var ok := BotTuning.override_team(1, "aggression", str(original + 0.1))
	ok = ok and is_equal_approx(BotTuning.for_team(1).aggression, original + 0.1)
	ok = ok and BotTuning.for_team(0) == rules and rules.aggression == original
	if ok:
		print("bot_tuning_team_smoke PASS")
	else:
		push_error("Team override was not isolated")
	get_tree().quit(0 if ok else 1)
