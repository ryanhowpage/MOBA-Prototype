extends Node3D
## Exercise real spawn descriptions and puppet creation without a connection.
class ClientProbe extends ClientWorld:
	func _ready() -> void:
		set_process(false)

var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func check_plate(u, text: String, share: float) -> void:
	var labels := []
	for child in u.get_children():
		if child is Label3D:
			labels.append(child.text)
	check(labels == [text], "label " + text)
	var bar = null
	for child in u._bar_root.get_children():
		if child is Node3D and child.position.y < -0.1:
			bar = child
	if share < 0:
		check(bar == null, "no mana bar")
		return
	check(bar != null and bar.get_child_count() == 2 and bar.get_child(1).visible == (share > 0)
			and is_equal_approx(bar.get_child(1).scale.x, maxf(share, 0.001))
			and is_equal_approx(bar.get_child(1).position.x, -(1 - share) * u.bar_width / 2), "mana %s" % share)


func run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var client := ClientProbe.new()
	add_child(client)
	var server := DedicatedServer.new()
	var c := Champion.new()
	c.apply_data(load("res://data/redshift.tres"), 0)
	c.level = 18
	add_child(c)
	var id := 0
	for share in [0.375, 0.0, -1.0]:
		c.player_name = "" if share > 0 else "Pilot"
		if share < 0:
			c.max_mana = 0
		c.mana = maxf(0, share) * c.max_mana
		var image := Afterimage.new()
		image.configure(c, 1.5)
		var decoy := Decoy.new()
		decoy.setup(c, c.team, 3)
		for u in [image, decoy]:
			id += 1
			u.set_meta("net_id", id)
			Game.presentation = true
			add_child(u)
			u._process(0.0)
			var label := c.overhead_name() + "  Lv 18"
			check_plate(u, label, share)
			var d := server._describe(u)
			var puppet = client._make_unit(d)
			puppet._process(0.0)
			check_plate(puppet, label, share)
			d.id += 100
			d.erase("mana_share")
			d.erase("lv")
			d.erase("label")
			var legacy = client._make_unit(d)
			legacy._process(0.0)
			check_plate(legacy, "Redshift  Lv 1", -1.0)
			Game.presentation = false
	server.free()
	print("D4 failures: ", failures)
	get_tree().quit(1 if failures else 0)
