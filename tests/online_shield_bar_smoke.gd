extends Node3D
## N38: online, the bottom HUD health bar (ui/champion_panel.gd) shows our
## shield. Feeds a real snapshot row of a shielded Voyager to a ClientWorld
## (no sockets) and checks the puppet the HUD draws keeps shield_time set
## while the shield is up, and clears it once the shield is gone.
##   godot --headless --path . res://tests/online_shield_bar_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func spawn(file: String, side: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/" + file + ".tres"), side)
	add_child(c)
	c.position = at
	return c


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	var server_side := spawn("summit", 0, Vector3.ZERO)
	var puppet := spawn("summit", 0, Vector3(-40, 0, -40))
	puppet.puppet = true
	var client := ClientWorld.new()
	client.net = DedicatedServer.new()
	client.net.my_team = 0
	client._units[1] = puppet
	var cache := {}
	server_side.grant_shield(120.0, 3.0)
	var row := DedicatedServer._quantize_row(1, server_side)
	client._on_snapshot(0, DedicatedServer.unpack_rows(DedicatedServer._pack_row(row, DedicatedServer.ROW_ALL), cache), {})
	check(puppet.shield > 100.0, "the snapshot carries the shield (%.0f)" % puppet.shield)
	check(puppet.shield_time > 0.0, "the puppet's shield_time is set, so ChampionPanel draws the shield segment")
	var shown: float = puppet.shield if puppet.shield_time > 0.0 else 0.0
	check(shown > 100.0, "the HUD's shield value is the snapshot's (%.0f)" % shown)
	server_side.shield = 0.0
	server_side.shield_time = 0.0
	var gone := DedicatedServer._quantize_row(1, server_side)
	client._on_snapshot(0, DedicatedServer.unpack_rows(DedicatedServer._pack_row(gone, DedicatedServer._changed_mask(gone, row)), cache), {})
	check(puppet.shield == 0.0 and puppet.shield_time == 0.0, "a snapshot without a shield clears it")
	client.net.free()
	client.free()
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
