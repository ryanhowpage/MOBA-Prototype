extends "res://tests/first_pick_server.gd"
## Test-only server (tests/forge_core_server.tscn) for
## tests/forge_core_client.tscn: a normal dedicated server that, a few
## seconds (--fill-after=SECONDS, default 3) after the match starts, gives
## every player's Voyager six completed items and 5000 gold, so the client
## can buy Forge Cores at its fountain.

const BUILD := ["overclock_rail", "crimson_scope", "deadeye_scope", "hullbreaker_lance", "strider_optics", "lifeline_tracer"]

var _fill_after := 3.0


func _boot() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fill-after="):
			_fill_after = a.get_slice("=", 1).to_float()
	super._boot()


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	get_tree().create_timer(_fill_after).timeout.connect(_fill_players)


func _fill_players() -> void:
	if not is_inside_tree() or Game.game_over:
		return
	# Keep the fixture's wallet fixed between the fill and the client's purchase.
	Shop.rules().passive_gold = 0.0
	var net := DedicatedServer.instance(get_tree())
	for p in net._peers.values():
		var c = p.champ
		if c == null or not is_instance_valid(c):
			continue
		for i in Inventory.ITEM_SLOTS:
			c.inventory.slots[i] = null
		for id in BUILD:
			c.inventory.add(Shop.get_item(id))
		c.gold = 5000
		c.inventory.notify_changed()
		c.recalculate_stats()
