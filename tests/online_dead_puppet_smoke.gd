extends Node3D
## N39: online, a Voyager's death message marks its puppet dead. The server
## stops sending dead enemies (they drop out of sight), so before the fix
## the puppet stayed alive: the death animation was cut after a frame, the
## LastSeen ghost spawned on the corpse and the scoreboard showed it alive.
## Allies and spectated Voyagers also showed "respawn 0". Calls ClientWorld
## directly (no sockets):
##   godot --headless --path . res://tests/online_dead_puppet_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Held := preload("res://tests/held.gd")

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
	c.puppet = true
	return c


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = true
	var enemy := spawn("glass", 1, Vector3(5, 0, 0))
	var ally := spawn("summit", 0, Vector3(-5, 0, 0))
	ally.level = 6
	var client := ClientWorld.new()
	client.net = DedicatedServer.new()
	client.net.my_team = 0
	GunCharge.force = true
	var gunner := spawn("spall", 1, Vector3.RIGHT)
	client._units[9] = gunner
	gunner._windup_left = 0.1
	gunner._update_model(0.016)
	gunner.cancel_attack()
	gunner._update_model(0.016)
	check(gunner.model.gun_shots != null and gunner.model.attack_kick == 0.0, "A canceled puppet wind-up does not fire the gun")
	client._on_effects([{"k": "ev", "e": "attack", "u": 9, "x": 1.0, "z": 0.0}])
	check(gunner.model.attack_kick == 1.0, "An actual gun release kicks even without a wind-up snapshot")
	client._units.erase(9)
	gunner.free()
	GunCharge.force = false
	client._units[1] = enemy
	client._units[2] = ally
	client._targets[1] = enemy.global_position
	client._targets[2] = ally.global_position
	check(enemy.alive and ally.alive, "both puppets start alive")
	# The server sends the death, then drops the enemy from our view.
	enemy.set_meta("net_seen", true)  # in sight, as _on_spawned leaves it
	client._on_died(1, 2, 0)
	client._on_gone(PackedInt32Array([1]))
	check(not enemy.alive, "the dead enemy's puppet is marked dead")
	check(enemy.hp == 0.0, "the dead enemy's puppet shows no health")
	enemy._process(0.016)
	check(enemy.is_dying(), "its death animation keeps playing after a frame")
	# Our fog: the server no longer sends the enemy (net_seen false), but we
	# watched it die, so its body stays drawn while the animation plays.
	var vision := ClientVision.new()
	add_child(vision)
	Game.vision = vision
	Game.player = ally
	enemy._process(0.016)
	check(enemy.is_dying() and enemy.visible, "the dying enemy stays visible in our fog until its animation ends")
	# An enemy that dies in our fog: no body pops up where we last saw it.
	var hidden := spawn("glass", 1, Vector3(9, 0, 0))
	client._units[3] = hidden
	client._targets[3] = hidden.global_position
	client._on_gone(PackedInt32Array([3]))
	client._on_died(3, 2, 0)
	hidden._process(0.016)
	check(not hidden.is_dying() and not Game.can_see(ally.team, hidden) and not hidden.visible,
		"an enemy that dies in our fog stays hidden (no death animation at its last spot)")
	# It respawns in our fog: no snapshot comes, so the timer brings it back.
	client._process(hidden.respawn_left + 1.0)
	check(hidden.alive and hidden.respawn_left == 0.0, "an enemy that respawns in our fog counts as alive again")
	check(not Game.can_see(ally.team, hidden), "and stays hidden until it's seen")
	client._units.erase(3)
	hidden.free()
	Game.player = null
	Game.vision = null
	vision.free()
	if not Held.out("stowaway"):
		var rider := spawn("stowaway", 0, Vector3.ZERO)
		client._units[4] = rider
		rider.stow_left = 1.0
		rider._process(0.016)
		check(not rider.model.visible, "a living stowed puppet hides its model")
		client._on_died(4, 1, 0)
		check(rider.is_dying() and rider.model.visible, "a visible stowed ally plays its death animation")
		client._units.erase(4)
		rider.free()
	client._on_died(2, 1, 0)
	var mr := Game.mode_rules()
	var expect: float = mr.respawn_base + mr.respawn_per_level * 6
	check(not ally.alive and is_equal_approx(ally.respawn_left, expect), "a dead ally's respawn timer starts at %.1f s (got %.1f)" % [expect, ally.respawn_left])
	client._process(1.0)
	check(is_equal_approx(ally.respawn_left, expect - 1.0), "the ally's respawn timer counts down between updates (%.1f)" % ally.respawn_left)
	Game.paused = true
	client._process(1.0)
	Game.paused = false
	check(is_equal_approx(ally.respawn_left, expect - 1.0), "the respawn timer holds during a tournament pause (%.1f)" % ally.respawn_left)
	Game.presentation = false
	client.net.free()
	client.free()
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
