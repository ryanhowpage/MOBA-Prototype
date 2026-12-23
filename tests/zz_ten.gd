extends Node
# scratch: a light player for load tests: no world drawn, real orders.
var net: DedicatedServer
var rng := RandomNumberGenerator.new()
var team_of := {}
var champ := {}
var pos := {}
var n := 0
var mine := 0
var my_team := 0
var orders := 0
var snaps := 0
var casts := 0
func _ready() -> void: _start.call_deferred()
func _start() -> void:
	Engine.max_fps = 60
	var port := 7777
	var host := "127.0.0.1"
	var secs := 150.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="): port = a.get_slice("=", 1).to_int()
		if a.begins_with("--address="): host = a.get_slice("=", 1)
		if a.begins_with("--n="): n = a.get_slice("=", 1).to_int()
		if a.begins_with("--secs="): secs = a.get_slice("=", 1).to_float()
	rng.seed = 100 + n
	net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.press_start = false
	var want := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--players="): want = a.get_slice("=", 1).to_int()
	pilot.champion = ["regolith", "flashpoint", "strafe", "epoch", "zerus", "bivouac", "corvid", "ferrite", "oort", "rivet"].map(func(x): return "res://data/%s.tres" % x)[n % 10]
	# Ready only once every test player is seated.
	net.lobby_received.connect(func(info):
		if pilot.get_parent() != null: return
		var here := 0
		for row in info.seats:
			for seat in row:
				if int(seat.peer) != 0: here += 1
		if here >= want:
			add_child(pilot)
			pilot._on_lobby(info))
	net.welcomed.connect(func(id, t):
		mine = id
		my_team = t)
	net.units_spawned.connect(func(s):
		for d in s:
			team_of[d.id] = d.team
			champ[d.id] = d.kind == "champion"
			pos[d.id] = Vector3(d.x, 0, d.z))
	net.units_gone.connect(func(ids):
		for i in ids: pos.erase(i))
	net.snapshot_received.connect(func(_t, rows, _me):
		snaps += 1
		for r in rows: pos[r[0]] = Vector3(r[1], 0, r[2]))
	net.start_client(host, port)
	var t := 0.0
	while net.my_champ_id == 0 and t < 150.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	if net.my_champ_id == 0:
		print("FAIL no champ"); get_tree().quit(1); return
	mine = net.my_champ_id
	net.send_loaded()
	print("IN champ=%d team=%d %s" % [mine, my_team, pilot.locked])
	await get_tree().create_timer(2.0).timeout
	var lane: float = [-1.0, 0.0, 1.0][n % 3]
	t = 0.0
	var i := 0
	while t < secs:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
		i += 1
		if i % 20 == 1:
			for k in ["Q", "W", "E", "R"]: net.send_level_ability(k)
		if not pos.has(mine): continue
		var at: Vector3 = pos[mine]
		var best := 0
		var bd := 14.0
		for id in pos:
			if team_of.get(id, my_team) == my_team or team_of.get(id, 3) == 3: continue
			var d: float = at.distance_to(pos[id]) - (4.0 if champ.get(id, false) else 0.0)
			if d < bd:
				bd = d
				best = id
		if best != 0:
			if i % 3 == 0:
				net.send_cast(["Q", "W", "E", "R"][rng.randi() % 4], pos[best]); casts += 1
			elif i % 3 == 1: net.send_attack(best)
			else: net.send_move(at + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)))
		else:
			net.send_attack_move(Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)))
		orders += 1
	print("RESULT orders=%d casts=%d snaps=%d at=%s" % [orders, casts, snaps, pos.get(mine)])
	get_tree().quit()
