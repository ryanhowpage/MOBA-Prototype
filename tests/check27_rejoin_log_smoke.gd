extends Node

var failures := 0


func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	rejoin()
	rewind()
	await pulse()
	header()
	get_tree().quit(int(failures > 0))


class Sight extends RefCounted:
	var seen := true

	func is_visible_to(_team: int, _unit) -> bool:
		return seen


func rejoin() -> void:
	var server := DedicatedServer.new()
	var world := ClientWorld.new()
	var foe := Champion.new()
	foe.team = Game.TEAM_RED
	foe.inventory = Inventory.new(foe)
	foe.set_meta("net_seen", false)
	var me := Champion.new()
	me.team = Game.TEAM_BLUE
	world.net = server
	server.my_team = me.team
	server._units_by_id[42] = foe
	foe.position = Vector3(77, 0, 55)
	var sight := Sight.new()
	var previous = Game.vision
	Game.vision = sight
	var item: ItemData = Shop.all_items()[0]
	var row := [42, foe.team, "", 9, 1, 0, 43, 700, [item.id], Vector2(4, 2), [], {}, 0, 0, "", 0, {}, [], ""]
	var peer := {"champ": me}
	server._roster_delta(peer, server._roster_for(peer, [row]))
	sight.seen = false
	var hidden := row.duplicate(true)
	hidden[3] = 13
	hidden[5] = 1
	hidden[6] = 66
	hidden[7] = 950
	hidden[8] = ["secret"]
	foe.alive = false
	foe.respawn_left = 12.5
	var fresh := {"champ": me, "roster_last": {}}
	var rows := DedicatedServer.merge_roster([], server._roster_delta(fresh, server._roster_for(fresh, [hidden])))
	var r: Array = rows[0]
	check(r[3] == 9 and r.slice(6, 9) == row.slice(6, 9) and r[5] == 1, "D144 new connection remembers team sight and public deaths")
	check(r[9] == row[9] and not r[8].has("secret") and r[3] != 13, "D144 hidden location and purchases stay private")
	var outsider := Champion.new()
	outsider.team = Game.TEAM_GREEN
	var unknown: Array = server._roster_for({"champ": outsider}, [hidden])[0]
	check(unknown[3] == 1 and unknown[6] == 0 and unknown[7] == 0 and unknown[8].is_empty(), "D144 no other team history")
	# Separate client puppet, with no death event in its history.
	var puppet := Champion.new()
	puppet.apply_data(ChampionSelect.find_champions()[0], foe.team)
	puppet.puppet = true
	puppet.set_meta("net_seen", false)
	world._units[42] = puppet
	world._apply_roster(rows)
	check(puppet.inventory.get_slot(0) == item and puppet.level == 9 and puppet.cs == 43, "D144 client restores known items, level and CS")
	check(not puppet.alive and puppet.hp == 0 and puppet.respawn_left == 12.5, "D144 rejoin restores countdown in fog")
	foe.alive = true
	foe.respawn_left = 0.0
	var live := DedicatedServer.merge_roster(rows, server._roster_delta(fresh, server._roster_for(fresh, [hidden])))
	check(live[0].size() == row.size() and rows[0].size() > row.size(), "D144 respawn removes countdown without changing prior roster")
	sight.seen = true
	check(server._roster_for(fresh, [hidden])[0][3] == 13, "D144 next sight refreshes level")
	Game.vision = previous
	for node in [puppet, outsider, foe, me, world, server]:
		node.free()


func rewind() -> void:
	var w := ClientWorld.new()
	var c := Champion.new()
	c.root_until = 72.0
	c.airborne_until = 73.0
	c.charged_until = 74.0
	c.set_meta("spellblade_until", 75.0)
	c.set_meta("rhythm_until", 76.0)
	w._settle_champion(c, [0, 0, 0, 0, 0, 0, DedicatedServer.FLAG_ALIVE])
	check(c.root_until == 0 and c.airborne_until == 0 and c.charged_until == 0, "D145 rewind clears later control and charge timers")
	check(not c.has_meta("spellblade_until") and not c.has_meta("rhythm_until"), "D145 rewind clears later proc effects")
	c.free()
	w.free()


class Captures extends Logger:
	var errors := 0

	func _log_error(_fn: String, _file: String, _line: int, code: String, why: String, _notify: bool, _kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if "Lambda capture" in code + why:
			errors += 1


func pulse() -> void:
	var logger := Captures.new()
	OS.add_logger(logger)
	var target := Node3D.new()
	add_child(target)
	BondFx._pulse(target, Color.WHITE, 2)
	target.free()
	var channel := AudioStreamPlayer3D.new()
	add_child(channel)
	Audio._end_channel_after(channel, 0.05)
	channel.free()
	await get_tree().create_timer(0.4).timeout
	OS.remove_logger(logger)
	check(logger.errors == 0, "D148 delayed bond and channel callbacks tolerate freed nodes")


func header() -> void:
	var h = load("res://ui/voyager_select_header.gd").new()
	check(not h._shown.contains(String.chr(0xfffd)) and h._shown != "", "D149 valid initial select heading sentinel")
	h.title.text = "Voyager Select"
	h._process(0.0)
	check(h._shown == h.title.text, "D149 first title is drawn")
	h.free()
