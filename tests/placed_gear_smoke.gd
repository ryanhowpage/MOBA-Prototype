extends Node3D
## Headless test: the gear Voyagers place or drop (visuals/placed_gear.gd).
## Run from the project folder:
##   godot --headless --path . res://tests/placed_gear_smoke.tscn
## Every piece draws its sculpt, keeps the nodes its owner animates and shows
## team light in its team's color; Vesper's mine lies in Proximity Mine's
## warning only, folds its arms out and goes when it blows; Summit's dropped
## pack is dressed once and hides the plain one.
## Prints PASS/FAIL lines; exits 1 on any failure.

const RED := Color(1.0, 0.32, 0.28)
const NODES := {
	"photon_mirror": ["Stand", "Panel", "Pane"],
	"lagrange_buoy": ["Orb", "Lamp", "Spin/Tilt"],
	"vesper_mine": ["Eye", "Arm0", "Arm1", "Arm2"],
}
var _failures := 0


func _ready() -> void:
	AbilityFx.force = true
	Game.world = self
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1


func _run() -> void:
	for id: String in PlacedGear.LOOKS:
		var m := PlacedGear.build(id, RED)
		add_child(m)
		_check(m.get_meta("npc_sculpt", "") == id, "%s draws its sculpt" % id)
		var team := PlacedGear.mat(m, "Team")
		if id == "astronaut_sample":
			_check(team.emission.is_equal_approx(PlacedGear.sample_glow(RED)), "%s glows in its team's tint" % id)
		elif not id in ["summit_axe", "summit_rope"]:
			_check(team != null and team.emission.is_equal_approx(RED), "%s shows its team's light" % id)
		for path in NODES.get(id, []):
			_check(m.find_child(String(path).get_file(), true, false) != null, "%s keeps %s" % [id, path])
		m.free()
	var owned := []
	for who in PlacedGear.OWNERS:
		owned.append_array(PlacedGear.OWNERS[who])
	_check(owned.size() == PlacedGear.LOOKS.size() and PlacedGear.LOOKS.keys().all(func(id): return id in owned), "every piece is warmed for its owner")
	await _mine()
	_dress()
	AbilityFx.force = false
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _area(style: String) -> AreaEffect:
	var a := AreaEffect.new()
	a.visual_only = true
	a.fx_style = style
	a.radius = 1.8
	a.delay = 0.6
	add_child(a)
	return a


func _mine() -> void:
	var other := _area("vesper:R")
	_check(other.find_child("ProximityMine", true, false) == null, "other areas have no mine")
	other.queue_free()
	var a := _area("vesper:W")
	var mine := a.find_child("ProximityMine", true, false) as Node3D
	_check(mine != null, "Proximity Mine lies in its warning")
	if mine == null:
		return
	_check(mine.position.y > 0.1 and mine.get_node("Arm0").rotation.x < -0.5, "it drops in with its arms folded")
	a.set_process(false)
	a._time = 0.5
	await get_tree().process_frame
	await get_tree().process_frame
	_check(absf(mine.position.y) < 0.001 and absf(mine.get_node("Arm0").rotation.x) < 0.01, "it rests on the ground with its arms out")
	a.set_process(true)
	a._time = 0.61
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not is_instance_valid(mine) or not mine.is_visible_in_tree(), "it is gone once it blows")


func _dress() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var plain := MeshInstance3D.new()
	plain.mesh = BoxMesh.new()
	holder.add_child(plain)
	PlacedGear.dress(holder, "summit_shell", RED)
	PlacedGear.dress(holder, "summit_shell", RED)
	_check(holder.get_child_count() == 2 and not plain.visible and holder.get_node("Gear").visible, "a dropped piece is dressed once, over the plain one")
	holder.free()
