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
	map_info = LaneMap.build(self)

	var vision := Vision.new()
	add_child(vision)
	Game.vision = vision

	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var list := SETUP.roster_for(team, null, size)
		for i in list.size():
			var z := (i - (list.size() - 1) * 0.5) * SPAWN_SPACING
			var c := _spawn_champion(list[i], team, Vector3(0, 0, z))
			c.set_meta("hold_z", BOT_HOLD_Z[i % BOT_HOLD_Z.size()])
			give_bot(c)
	_started = true


## A bot plays `champ` (at the start, and when its player leaves).
func give_bot(champ) -> void:
	if _bots.has(champ):
		return
	var ai := BotAI.new()
	ai.champ = champ
	ai.hold_z = champ.get_meta("hold_z", 0.0)
	add_child(ai)
	_bots[champ] = ai


## Stops the bot playing `champ` so a player can take over.
func take_bot(champ) -> void:
	if _bots.has(champ):
		_bots[champ].queue_free()
		_bots.erase(champ)


## The server has no keyboard: ignore main.gd's F1 handler.
func _unhandled_input(_event: InputEvent) -> void:
	pass
