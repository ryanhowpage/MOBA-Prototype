extends Node3D
## The bar over a ward shows one block per hit left and its time as a line.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func lit(w: Ward) -> int:
	var full := w._bar_color()
	return w._hit_blocks.filter(func(b): return b.material_override.albedo_color.is_equal_approx(full)).size()


func _ready() -> void:
	Game.reset()
	Game.world = self
	for id in ["scout_ward", "scouts_lantern", "null_buoy"]:
		var item: ItemData = load("res://data/items/%s.tres" % id)
		var w: Ward = NullBuoy.new() if id == "null_buoy" else Ward.new()
		w.configure(Game.TEAM_RED, null, item)
		add_child(w)
		var hits := int(item.param("hits_to_kill", 0.0))
		w._update_bar()
		check(w._hit_blocks.size() == hits and lit(w) == hits, "%s starts with %d lit blocks" % [id, hits])
		for n in range(hits - 1, 0, -1):
			w.take_damage(500.0, null)
			w._update_bar()
			check(lit(w) == n, "%s shows %d after a hit" % [id, n])
		check((w._time_line != null) == (w.max_life < INF), "%s has a time line only if it runs out" % id)
		if w._time_line != null:
			w.life = w.max_life * 0.5
			w._update_bar()
			check(is_equal_approx(w._time_line.scale.x, 0.5) and lit(w) == 1, "%s: time moves the line, not the blocks" % id)
		# Online the hit count can arrive after the bar is built.
		w.max_hp = 5.0
		w.hp = 2.0
		w._update_bar()
		check(w._hit_blocks.size() == 5 and lit(w) == 2, "%s follows a new hit count" % id)
		w.free()
	get_tree().quit(1 if failures > 0 else 0)
