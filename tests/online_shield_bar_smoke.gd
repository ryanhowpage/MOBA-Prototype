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
	for champ_id in ["vela", "roche", "accretor", "kessler", "quasar", "summit"]:
		var source := spawn(champ_id, 0, Vector3.ZERO)
		var remote := spawn(champ_id, 0, Vector3.ZERO)
		remote.puppet = true
		client._units[2] = remote
		source.vela_sail_ready = true
		source.timed_stats[VelaKit.SOLAR_KEY] = {"until": Game.match_time + 1.0, "stats": {}}
		source.passive_stacks = 3
		source.roche_bank = 120.0
		var active := DedicatedServer._quantize_row(2, source)
		client._on_snapshot(0, DedicatedServer.unpack_rows(DedicatedServer._pack_row(active, DedicatedServer.ROW_ALL), cache), {})
		if champ_id == "vela":
			check(remote.vela_sail_ready and remote.vela_remote_solar, "both sail states reach a remote Vela")
		elif champ_id == "roche":
			check(remote.roche_bank == 120.0, "banked Tidal Mass reaches a remote Roche")
		else:
			check(remote.passive_stacks == (0 if champ_id == "summit" else 3), "Stack visibility for " + champ_id)
		source.passive_stacks = 0
		source.vela_sail_ready = false
		source.timed_stats.erase(VelaKit.SOLAR_KEY)
		source.roche_bank = 0.0
		var cleared := DedicatedServer._quantize_row(2, source)
		var mask := DedicatedServer._changed_mask(cleared, active)
		client._on_snapshot(0, DedicatedServer.unpack_rows(DedicatedServer._pack_row(cleared, mask), cache), {})
		check(not remote.vela_sail_ready and not remote.vela_remote_solar and remote.roche_bank == 0.0 and remote.passive_stacks == 0, "appearance delta clears " + champ_id)
	var quasar := spawn("quasar", 1, Vector3.ZERO)
	quasar.puppet = true
	client._remote_beam_pose({"e": "cast", "unit": quasar, "ak": "channel_beam", "dur": 3.0})
	check(quasar.beam_channel_left > 3.0, "Remote Quasar braces for wind-up and beam")
	client._remote_beam_pose({"e": "channel_cancel", "unit": quasar})
	check(quasar.beam_channel_left == 0.0, "Cancelling releases the beam pose")
	client.net.free()
	client.free()
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
