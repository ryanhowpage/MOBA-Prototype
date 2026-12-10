extends Node
## Refuse A/B runs that would silently compare two default bot teams.

func _ready() -> void:
	var path := "res://data/bot_fight_policy.json"
	var rules := BotTuning.get_rules()
	var script_path := "res://core/learned_policy.gd"
	if rules.get("learned_weight") == 0.0 and rules.get("learned_policy_path") == path and ResourceLoader.exists(script_path):
		var policy_script = load(script_path)
		if policy_script != null and policy_script.load_from(path) != null:
			print("AB_POLICY_READY")
			get_tree().quit()
			return
	push_error("A/B needs a valid installed fight policy and learned_weight=0 in the base tuning.")
	get_tree().quit(1)
