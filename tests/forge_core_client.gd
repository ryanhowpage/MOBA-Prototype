extends Node
## Online test for Forge Cores. Start the test server first (it gives each
## player six completed items and 5000 gold a few seconds into the match),
## then:
##   godot --headless --path . res://tests/forge_core_server.tscn -- --port=7781 --quick-draft &
##   godot --headless --path . res://tests/forge_core_client.tscn -- --port=7781
## Options: --address=<server>  --port=N
## It joins and drafts like client_smoke, buys a Forge Core at the fountain
## through the shop's order, checks the two offers sync back, picks one
## through the shop panel's button, and checks the stat and the price step
## sync back and a bad pick index is ignored.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--address="):
			address = a.get_slice("=", 1)
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_check(_net.start_client(address, port) == OK, "client starts (%s:%d)" % [address, port])
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	_check(_net.my_champ_id != 0, "the server gave us a Voyager after the draft")
	if _net.my_champ_id == 0:
		_finish()
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(1.0)
	var me: NetChampion = world.player
	_check(me != null and is_instance_valid(me), "our Voyager is on screen")
	if me == null:
		_finish()
		return
	var core := Shop.get_item("forge_core")
	t = 0.0
	while ForgeRules.completed_count(me) < 6 and t < 30.0:
		await _wait(0.1)
		t += 0.1
	_check(ForgeRules.completed_count(me) == 6 and me.gold >= 5000, "the server filled our build (%d completed, %d gold)" % [ForgeRules.completed_count(me), me.gold])
	_check(Shop.why_cannot_buy(me, core) == "", "a Forge Core can be bought (%s)" % Shop.why_cannot_buy(me, core))
	var gold0: int = me.gold
	_check(me.order_buy("forge_core"), "a Forge Core order is sent")
	t = 0.0
	while me.forge_offer.is_empty() and t < 5.0:
		await _wait(0.1)
		t += 0.1
	_check(me.forge_offer.size() == 2 and me.forge_offer[0]["id"] != me.forge_offer[1]["id"], "two different offers sync back (%s)" % str(me.forge_offer))
	_check(me.gold == gold0 - 500 and me.forge_bought == 1, "the server charged 500 g (%d -> %d)" % [gold0, me.gold])
	_check(not Shop.can_buy(me, core), "a second Core waits for the pick")

	var shop: ShopPanel = world._hud._shop if world._hud.get("_shop") != null else null
	var picked: String = me.forge_offer[0]["id"] if me.forge_offer.size() == 2 else ""
	if shop != null:
		shop.show()
		await _wait(0.2)
		_check(shop._forge_box.visible and shop._forge_buttons[0].text.ends_with(ForgeRules.get_rules().find(picked).display_name), "the shop shows the offer (%s / %s)" % [shop._forge_buttons[0].text, shop._forge_buttons[1].text])
		shop._forge_buttons[0].pressed.emit()
	else:
		_check(false, "the HUD has a shop panel")
		me.order_forge_pick(0)
	await _wait(0.8)
	_check(me.forge_offer.is_empty() and ForgeRules.picks_of(me, picked) == 1, "the server applied the pick (%s)" % picked)
	_check(Shop.buy_price(me, core) == 550, "the next Core costs 550 g")
	DedicatedServer.instance(get_tree()).send_forge_pick(1)
	await _wait(0.6)
	_check(ForgeRules.picks_of(me, picked) == 1 and me.forge_picks.size() + me.forge_over.size() == 1, "the server ignores a pick with no offer open")
	_finish()
