class_name Tutorial
extends PracticeRange

const VOYAGERS := ["vesper", "corona", "rivet", "glass", "rime", "cordon", "lumen", "regolith"]
const TRIGGERS := ["markers", "camera", "dummy", "last_hits", "casts", "ultimate", "purchase", "healed", "continue", "tower_down", "bot_down", "finish"]
const MARKERS := [Vector3(-10, 0, 2), Vector3(-6, 0, -3), Vector3(-2, 0, 0)]
## Where the dummy waits while minions use the lane, so it never pulls their aggro.
const DUMMY_ASIDE := Vector3(2, 0, -14)

var steps: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial_steps.json"))
var index := -1
var trigger := ""
var lesson: TutorialPanel
var marker := 0
var last_hits := 0
var casts := {}
var recalled := false
var starters_before := 0
var basic_takedown := false
var shop: ShopPanel
var wave_left := 0.0
var tower: Tower
var rival: Champion
var dummy: TrainingDummy
var ally: TrainingDummy


func _range_title() -> String:
	return "Tutorial"


func _prepare_targets() -> void:
	dummy = TrainingDummy.make(TrainingDummy.Kind.STATIONARY, 0, 0.09)
	dummy.home = Vector3(2, 0, 0)
	dummy.allow_practice_bolts = false
	dummy.spawn_point = dummy.home
	add_child(dummy)
	dummy.position = dummy.home
	dummies.append(dummy)
	dummy.defeated.connect(func(killer, source) -> void:
		if trigger == "dummy" and killer == player and source is String and source in ["attack", "double_shot"]:
			basic_takedown = true)


func _prepare_session(hud: Hud) -> void:
	shop = hud._shop
	lesson = TutorialPanel.new()
	add_child(lesson)
	hud.top_card = lesson.card
	lesson.card.resized.connect(hud._place_feed)
	lesson.card.visibility_changed.connect(hud._place_feed)
	lesson.skip.pressed.connect(advance)
	lesson.exit_button.pressed.connect(_to_main_menu)
	lesson.proceed.pressed.connect(_continue)
	Game.fx.connect(_on_fx)
	advance()


func shop_anywhere() -> bool:
	return false


## The tutorial has no Voyager panel, so Settings hides Change Voyager.
func can_change_voyager() -> bool:
	return false


## Fills in {key:action}, {ability:Q}, {passive} and {team:0} (the team's name
## in the player's color set).
static func render_prompt(prompt: String, voyager: ChampionData) -> String:
	var tokens := RegEx.new()
	tokens.compile("\\{(key|ability|team):([^}]+)\\}")
	for token in tokens.search_all(prompt):
		var value := ""
		if token.get_string(1) == "key":
			value = Keybinds.labels(token.get_string(2))
		elif token.get_string(1) == "team":
			value = Game.side_name(int(token.get_string(2)))
		else:
			for ability in voyager.abilities:
				if ability.key == token.get_string(2):
					value = ability.display_name
					break
		prompt = prompt.replace(token.get_string(), value)
	if voyager != null and voyager.passive != null:
		prompt = prompt.replace("{passive}", voyager.passive.display_name + ": " + voyager.passive.description)
	return prompt


func advance() -> void:
	if index + 1 >= steps.size():
		return
	_clear_wave()
	index += 1
	var step: Dictionary = steps[index]
	trigger = step.trigger
	if trigger not in TRIGGERS:
		push_warning("Unknown tutorial trigger: " + trigger)
	if is_instance_valid(dummy):
		_park_dummy(trigger in ["last_hits", "tower_down"])
	match trigger:
		"casts":
			_raise_to(player, 3)
			player.skill_points = maxi(player.skill_points, 3)
			ally = TrainingDummy.make(TrainingDummy.Kind.STATIONARY, 0)
			ally.allow_practice_bolts = false
			ally.team = player.team
			ally.home = dummy.home + Vector3.BACK * 3
			add_child(ally)
			ally.position = ally.home
			ally.hp *= 0.5
		"ultimate":
			_raise_to(player, 6)
			player.skill_points = maxi(player.skill_points, 1)
		"purchase":
			dummy.queue_free()
			if is_instance_valid(ally):
				ally.queue_free()
			teleport_to(PLAYER_HOME)
			player.gold = maxi(player.gold, 600)
			# Only a starter bought during this step counts (Voyagers may start with one).
			starters_before = _starter_count()
		"healed":
			teleport_to(MARKERS.back())
			player.hp = player.max_hp * 0.5
		"last_hits", "tower_down":
			if trigger == "tower_down":
				tower = Tower.new()
				tower.configure(Game.TEAM_RED)
				add_child(tower)
				tower.position = Vector3(11, 0, 0)
			_wave()
		"bot_down":
			if is_instance_valid(tower):
				tower.queue_free()
			# A fresh level-one opponent against the player's level-six Voyager.
			rival = _spawn_champion(load("res://data/vesper.tres"), Game.TEAM_RED)
			var ai := BotAI.new()
			ai.champ = rival
			ai.fixed_post = Vector3(8, 0, 0)
			ai.lane = Game.lanes[0]
			ai.miss_last_hit_chance = 1.0
			add_child(ai)
			bots.append([rival, ai])
			rival.position = ai.fixed_post
		"finish":
			clear_bots()
			PlayerProfile.finish_lesson("basics", player.data.resource_path.get_file().get_basename())
	lesson.present(index + 1, steps.size(), step.title, render_prompt(step.prompt, player.data), trigger)


## Moves the dummy off the lane (aside) or back to its spot in front of the player.
func _park_dummy(aside: bool) -> void:
	if player.attack_target == dummy:
		player.stop()
	dummy.home = DUMMY_ASIDE if aside else Vector3(2, 0, 0)
	dummy.spawn_point = dummy.home
	dummy.position = dummy.home


func _starter_count() -> int:
	var n := 0
	for item in player.inventory.items():
		if item.tier == "starter":
			n += 1
	return n


## Keeps one skill point in hand while a step still needs a rank-0 ability,
## so spending points elsewhere can never lock the step.
func _keep_skill_point(keys: Array) -> void:
	if player.ability_points() > 0:
		return
	for k in keys:
		if player.ranks.get(k, 0) == 0:
			player.skill_points += 1
			return


func _continue() -> void:
	if trigger == "continue":
		advance()
	elif trigger == "finish":
		Game.picked_champion = null
		Game.picked_spire_lineup = []
		FirstMatches.after_lesson = PlayerProfile.lesson_voyager()
		FirstMatches.begin()
		MatchLoading.change(self, "res://main.tscn", "Voyager Select", func(message): push_warning(str(message)))


func _wave() -> void:
	for i in 3:
		_spawn_minion("melee", Game.TEAM_RED)
		if trigger == "tower_down" or i == 0:
			_spawn_minion("melee", Game.TEAM_BLUE)
	wave_left = 15.0


func _clear_wave() -> void:
	for unit in get_children():
		if unit is Minion:
			unit.queue_free()


func _on_fx(kind: String, unit, _pos: Vector3, info: Dictionary) -> void:
	if trigger == "last_hits" and kind == "last_hit_gold" and unit is Minion and info.get("champ") == player:
		last_hits += 1
	if unit != player:
		return
	if kind == "cast" and trigger in ["casts", "ultimate"]:
		casts[info.get("key", "")] = true
	elif kind == "item_buy" and trigger == "purchase":
		# Only the gold actually spent after the lesson's refill is refundable.
		if _starter_count() <= starters_before and player.gold < 600:
			var history: Array = player.inventory._undo
			if not history.is_empty():
				var purchase: Dictionary = history.back()
				purchase.gold_change = mini(0, purchase.gold_change + 600 - player.gold)
			player.gold = 600
	elif kind == "recall_done" and trigger == "healed":
		recalled = true


func _process(delta: float) -> void:
	if not _started:
		return
	if trigger in ["last_hits", "tower_down"]:
		wave_left -= delta
		if wave_left <= 0:
			_wave()
	match trigger:
		"markers":
			if Game.flat_dist(player.position, MARKERS[marker]) < 1.3:
				marker += 1
				if marker == MARKERS.size():
					advance()
		"camera":
			if Input.is_action_pressed("center_camera") or Input.is_action_just_pressed("toggle_camera_lock"):
				advance()
		"dummy":
			if basic_takedown:
				advance()
		"last_hits":
			if last_hits >= 2:
				advance()
		"casts":
			_keep_skill_point(["Q", "W", "E"])
			if casts.has_all(["Q", "W", "E"]):
				advance()
		"ultimate":
			_keep_skill_point(["R"])
			if casts.has("R"):
				advance()
		"purchase":
			if not shop.visible and _starter_count() > starters_before:
				advance()
		"healed":
			if recalled and player.at_fountain() and player.hp >= player.max_hp:
				advance()
		"tower_down":
			if not is_instance_valid(tower) or not tower.alive:
				advance()
		"bot_down":
			if not is_instance_valid(rival) or not rival.alive:
				advance()
	_highlight()


func _highlight() -> void:
	var pos: Variant = null
	match str(steps[index].target):
		"marker": pos = MARKERS[marker]
		"dummy":
			if is_instance_valid(dummy): pos = dummy.position
		"player": pos = player.position
		"base": pos = PLAYER_HOME
		"tower":
			if is_instance_valid(tower): pos = tower.position
		"bot":
			if is_instance_valid(rival): pos = rival.position
		"minion":
			for u in Game.enemies_of(player.team):
				if u is Minion and u.alive:
					pos = u.position
					break
	lesson.point_at(get_viewport().get_camera_3d(), pos)
