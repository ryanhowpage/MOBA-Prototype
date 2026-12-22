extends Node
## Headless test: the solid things Voyagers drop, throw and orbit
## (visuals/kit_props.gd) draw their sculpted models wherever the game shows
## them, in the colors asked for, cheaply enough to stand in numbers.
##   godot --headless --path . res://tests/kit_props_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const GLOW := Color(0.9, 0.2, 0.7)
const MAX_TRIANGLES := 4000
const MAX_DRAWS := 6
var _failures := 0


func _ready() -> void:
	AbilityFx.force = true
	for id in KitProps.IDS:
		_model(id)
	_users()
	print("kit_props_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _model(id: String) -> void:
	var team := Game.team_color(Game.TEAM_RED)
	var m := KitProps.build(id, GLOW, team)
	add_child(m)
	_check(m.get_meta("npc_sculpt", "") == id, "%s draws its sculpted model" % id)
	var draws := 0
	var tris := 0
	var glow := false
	var lamp := false
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		draws += 1
		for s in mi.mesh.get_surface_count():
			tris += mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
		var mat := mi.material_override as StandardMaterial3D
		if mat != null and mat.emission_enabled:
			glow = glow or mat.emission.is_equal_approx(GLOW)
			lamp = lamp or mat.emission.is_equal_approx(team)
	_check(draws > 0 and draws <= MAX_DRAWS, "%s takes %d draws (limit %d)" % [id, draws, MAX_DRAWS])
	_check(tris > 100 and tris <= MAX_TRIANGLES, "%s has %d triangles (limit %d)" % [id, tris, MAX_TRIANGLES])
	_check(glow, "%s glows in the color asked for" % id)
	# Accretor's debris is only his to take and Corvid's drones carry the
	# team color in their eyes, so those have no separate team light.
	if not id.begins_with("debris") and id != "corvid_drone":
		_check(lamp, "%s shows its team's light" % id)
	var other := KitProps.build(id, GLOW, team)
	_check(other != m and other.get_child_count() == m.get_child_count(), "%s: a second copy is its own node" % id)
	other.free()
	m.free()


## Every place in the game that shows one of them.
func _users() -> void:
	for kind in ["crate_heal", "crate_shield", "crate_speed"]:
		var k := _pickup(kind, 900)
		_check(_props(k) == [kind], "a %s pickup is Capcom's crate" % kind)
		k.free()
	for i in 3:
		# The same pid gives a server and its clients the same wreckage.
		var a := _pickup("debris", 30 + i)
		var b := _pickup("debris", 30 + i)
		_check(_props(a) == _props(b) and str(_props(a)[0]).begins_with("debris"), "debris %d looks the same to everyone" % i)
		a.free()
		b.free()
	var flock := Construct.new()
	flock.kind = "flock"
	flock.visual_only = true
	flock.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(flock)
	_check(_props(flock).count("corvid_drone") == 6, "Flock Strike sends six scout drones")
	flock.free()
	# Their shots are drawn by their own effects kit, as one flock of three.
	for id in ["corvid:Q", "kite:Q"]:
		var head := Node3D.new()
		add_child(head)
		AbilityFx._shape(head, FxCatalog.recipe(id), 0.6)
		_check(_flown(head) == 3, "%s flies three drones" % id)
		head.free()
	var plain := Node3D.new()
	add_child(plain)
	AbilityFx._shape(plain, FxCatalog.recipe("glass:R"), 0.6)
	_check(_props(plain).is_empty(), "Glass keeps her own swarm")
	plain.free()
	var belt := OrbitBelt.new()
	belt._root = Node3D.new()
	add_child(belt._root)
	belt._add_shards(belt._shards, 3, 1.0)
	_check(_props(belt._root).count("oort_shard") == 3, "Oort's Belt is three ice shards")
	belt._root.free()
	belt.free()
	var looks := {}
	for i in 3:
		var p := PlanetOrbiter.new()
		p.fx_style = "orrery:Q"
		p.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(p)
		looks[_props(p)[0]] = true
		p.free()
	_check(looks.size() == 3, "three planets in a row are Orrery's three worlds")


func _pickup(kind: String, pid: int) -> Pickup:
	var k := Pickup.new()
	k.kind = kind
	k.pid = pid
	k.visual_only = true
	k.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(k)
	return k


## The ids of the kit props drawn under `root`.
func _props(root: Node) -> Array:
	var out := []
	for n in root.find_children("*", "Node3D", true, false):
		if n.has_meta("npc_sculpt"):
			out.append(n.get_meta("npc_sculpt"))
	return out


## How many bodies the flocks under `root` fly.
func _flown(root: Node) -> int:
	var most := 0
	for n: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		if n.get_parent() is FlockFx.Flock or n is FlockFx.Flock:
			most = maxi(most, n.multimesh.instance_count)
	return most


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1
