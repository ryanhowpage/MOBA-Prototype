class_name ServerMain
extends "res://core/main.gd"
## The dedicated server's match scene (net/server.tscn). It builds the same
## match as core/main.gd (lane, towers, both teams, fog of war, minion waves)
## but with no camera, HUD, input, fog drawing or champion select. Every
## champion starts as a bot; DedicatedServer hands one to each player who joins
## and gives it back to a bot when they leave.

## champion -> its BotAI, while a bot is playing it.
var _bots := {}


func _ready() -> void:
	Game.reset()
	_boot.call_deferred()


func _boot() -> void:
	var net := DedicatedServer.instance(get_tree())
	if not net.is_server and net.start_server() != OK:
		get_tree().quit(1)
		return
	_start_server_match(net.team_size)
	net.attach_world(self)


func _start_server_match(size: int) -> void:
	Game.reset()
	Game.world = self
	_build_environment()
	var per_team := size if size > 0 else SETUP.team_size
	_build_map(mini(per_team, SETUP.max_team_size()))

	var vision := Vision.new()
	add_child(vision)
	Game.vision = vision

	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var list := SETUP.roster_for(team, null, size)
		for i in list.size():
			var z := (i - (list.size() - 1) * 0.5) * SPAWN_SPACING
			var c := _spawn_champion(list[i], team, Vector3(0, 0, z))
			c.set_meta("hold_z", BOT_HOLD_Z[i % BOT_HOLD_Z.size()])
			c.set_meta("bot_slot", i)
			give_bot(c)
	_started = true


## A bot plays `champ` (at the start, and when its player leaves).
func give_bot(champ) -> void:
	if _bots.has(champ):
		return
	var ai := BotAI.new()
	ai.champ = champ
	ai.hold_z = champ.get_meta("hold_z", 0.0)
	ai.lane = _bot_lane(champ.get_meta("bot_slot", 0))
	add_child(ai)
	_bots[champ] = ai


## Stops the bot playing `champ` so a player can take over.
func take_bot(champ) -> void:
	if _bots.has(champ):
		_bots[champ].queue_free()
		_bots.erase(champ)


## Swaps `old` for a new champion playing `pick` (a player joining with a
## champion different from the bot's). The newcomer starts at the fountain and
## keeps the slot's progress: level (with a skill point per level to spend),
## XP, score, and gold plus the full price of the bot's items.
func replace_champion(old, pick: ChampionData):
	var c := Champion.new()
	c.apply_data(pick, old.team)
	c.spawn_point = old.spawn_point
	c.set_meta("hold_z", old.get_meta("hold_z", 0.0))
	c.set_meta("bot_slot", old.get_meta("bot_slot", 0))
	add_child(c)
	c.global_position = c.spawn_point
	c._last_pos = c.spawn_point
	c.face_point(Vector3.ZERO)
	var refund := 0
	if old.inventory != null:
		for it in old.inventory.items():
			refund += it.cost
	c.gold = old.gold + refund
	c.xp = old.xp
	c.kills = old.kills
	c.deaths = old.deaths
	c.cs = old.cs
	while c.level < old.level:
		c._level_up()
	c.hp = c.max_hp
	c.mana = c.max_mana
	c.order_buy("scout_ward")
	if not old.alive:
		c.alive = false
		c.respawn_left = old.respawn_left
		c.visible = false
	take_bot(old)
	old.queue_free()
	return c


## The server has no keyboard: ignore main.gd's F1 handler.
func _unhandled_input(_event: InputEvent) -> void:
	pass
