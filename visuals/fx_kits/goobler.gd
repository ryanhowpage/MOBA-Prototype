extends FxKit
## Goobler's effects: his probe the Pickler carries a scrap of star. Loops of
## solar fire arch up and fall back, a lasso ties the two together, and the
## docking jets burn blue.

## Halo, body and heart of sunfire, of the red giant, and of the docking jets.
const SUN := ["B4560A", "FFC61E", "FFF8D8"]
const GIANT := ["7A0F3C", "F0447A", "FFE2A0"]
const DOCK := ["0C6E8C", "5FF3FF", "F2FFFF"]
const ROPE := ["3E2A14", "C79A56", "FFE6B0"]
const DUST := [Color("3B3226"), Color("B9A67E")]
const ROCK := Color("6A5C48")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/goobler.gdshader")
	grounds = ["intercept", "solar_flare", "docking_burn", "red_giant", "binary_lock"]


## Solar loops: arches of fire standing on the deck, `count` around a ring.
## They leap up, stretch and fall back.
func _loops(root: Node3D, count: int, r: float, wide: float, tall: float, life: float, colors := SUN, delay := 0.0, turn := 0.0, width := 0.36) -> void:
	var parts := []
	for i in count:
		var a := TAU * i / count + turn + 0.5 * RiseFx.odd(i * 3)
		var way := Vector3(sin(a), 0, cos(a))
		var low := 1.0 - 0.45 * maxf(way.z, 0.0)
		# An arc lies around +Z; stand it up so it bows over the deck.
		var stand := Basis(Vector3.UP, a + 0.6 * (RiseFx.odd(i + 5) - 0.5)) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.35)
		stand *= Basis.from_scale(Vector3(wide, 1, tall * low * (0.75 + 0.5 * RiseFx.odd(i))))
		parts.append([Transform3D(stand, way * r), delay + 0.05 * RiseFx.odd(i * 7), width])
	if count > 2:
		PuffFx.burst(root, Color(colors[0]), Color(colors[1]), PuffFx.ring(count, r * 0.8, tall * 0.5, 0.8, 1.2, delay), life, 0.28, {"glow": 0.9, "rise": 0.5})
	StrandFx.up(root, StrandFx.arc(PI), colors, parts, life, {"swell": Vector2(0.35, 1.15), "wriggle": 0.1, "beads": 3.0, "bead_speed": 2.5, "taper": 0.0})


## A loop of rope swinging flat at `high`.
func _lasso(root: Node3D, r: float, high: float, life: float) -> void:
	StrandFx.up(root, StrandFx.hoop(), ROPE, [[Transform3D(Basis(Vector3.RIGHT, 0.16) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, 0)), 0.0, 0.075]], life, {"braid": 30.0, "taper": 0.0, "spin": 11.0, "swell": Vector2(0.5, 1.1)})
	StrandFx.up(root, StrandFx.hoop(), SUN, [[Transform3D(Basis(Vector3.RIGHT, 0.16) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, 0)), 0.02, 0.2]], life, {"beads": 2.0, "bead_speed": 3.0, "taper": 0.0, "swell": Vector2(0.5, 1.1), "strength": 0.6})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"intercept":
			_lasso(root, 0.95 * sc, 2.15 * sc, 0.6)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(7, 0.4 * sc, 0.6 * sc, 2.2, 0.4), 0.7, 0.45)
		"solar_flare":
			_loops(root, 6, 0.55 * sc, 0.4 * sc, 1.5 * sc, 0.55)
			FlameFx.light(root, SUN, FlameFx.ring(6, 0.5 * sc, 0.55 * sc, 1.1 * sc), 0.45)
		"docking_burn":
			FlameFx.light(root, DOCK, FlameFx.ring(9, 0.6 * sc, 0.55 * sc, 1.2 * sc), 0.5)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(9, 0.5 * sc, 0.75 * sc, 3.0, 0.4), 0.8, 0.45)
		"red_giant":
			_lasso(root, 1.1 * sc, 2.2 * sc, 0.7)
			FlameFx.light(root, GIANT, FlameFx.ring(8, 0.65 * sc, 0.7 * sc, 1.5 * sc), 0.6)
			_loops(root, 5, 0.7 * sc, 0.45 * sc, 1.7 * sc, 0.7, GIANT)
		_:
			# Two small suns swing around each other over his head.
			StrandFx.up(root, StrandFx.helix(1.0, 0.5), SUN, [[Transform3D(Basis.from_scale(Vector3(0.6, 1.2, 0.6) * sc), Vector3(0, 0.9 * sc, 0)), 0.0, 0.24], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.6, 1.2, 0.6) * sc), Vector3(0, 0.9 * sc, 0)), 0.0, 0.24]],
				0.55, {"spin": 9.0, "draw_time": 0.2, "beads": 1.0, "bead_speed": 3.0})


func _pet(u) -> Node3D:
	var pet = u.get("pet")
	return pet if pet != null and is_instance_valid(pet) and pet.alive and AbilityFx.viewer_sees(pet) else null


## What the Pickler does when Goobler calls: it launches, or it swells.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	var pet := _pet(u)
	if pet == null:
		return
	match rec.ground:
		"intercept":
			StrandFx.cord(u, pet, 0.4, SUN, ROPE, 0.2)
			var at := AbilityFx.spawn_root(Vector3(pet.global_position.x, 0, pet.global_position.z), 1.2)
			if at != null:
				FlameFx.light(at, SUN, FlameFx.ring(7, 0.35, 0.55, 0.9, 0.2), 0.45)
				PuffFx.burst(at, DUST[0], DUST[1], PuffFx.ring(9, 0.4, 0.75, 3.0, 0.5, 0.22), 0.85, 0.5)
			# It burns like a falling star the whole way over.
			var f := AbilityFx.Follow.new()
			f.target = pet
			f.offset = Vector3(0, 0.55, 0)
			f.face_motion = true
			f.max_time = maxf(float(ev.get("dl", 0.25)), 0.1) + 0.45
			f.linger = 0.7
			if AbilityFx.spawn_into_world(f, pet.global_position + f.offset):
				var seen := PilotFx.Seen.new()
				seen.unit = pet
				f.add_child(seen)
				var tail := Vector3(0, 0.12, -1).normalized()
				FlameFx.light(f, SUN, [[Vector3(0, 0, 0.1), 1.0, 1.9, 0.18, tail], [Vector3(0.15, 0.1, 0), 0.6, 2.4, 0.2, tail], [Vector3(-0.15, 0, 0), 0.6, 2.2, 0.2, tail]], 60.0)
				PilotFx.path(f, 0.8, func(root: Node3D, _way: Vector3, _n: int) -> void:
					_loops(root, 1, 0.0, 0.35, 0.8, 0.45, SUN, 0.0, PI / 2.0, 0.3), 0.9)
		"red_giant":
			_giant(pet, float(ev.get("dl", 0.4)), clampf(float(ev.get("dur", 8.0)), 1.0, 12.0), float(ev.get("ar", 2.0)))


## The pet carries the enlarged flag online too. Allow the windup and a
## snapshot to arrive, then keep the corona at full burn through refreshes.
class Giant extends Node3D:
	var grace := 0.0
	var corona: FlameFx.Fire

	func _process(delta: float) -> void:
		grace -= delta
		var pet = get_parent()
		if not pet.alive or (grace <= 0.0 and pet.grow_time <= 0.0):
			queue_free()
		elif corona.age > 2.0:
			# The shader animates with TIME. Age only drives ignition and fade.
			corona.set_process(false)


## Red Giant: the star in the Pickler collapses, then swells and keeps burning.
func _giant(pet: Node3D, wait: float, long: float, r: float) -> void:
	var on := Giant.new()
	on.grace = wait + 0.4
	on.add_to_group("ability_fx")
	pet.add_child(on)
	var rings := []
	for i in 4:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.8), Vector3(0, 0.15 + 0.4 * i, 0)), 0.04 * i, 0.26])
	StrandFx.up(on, StrandFx.hoop(), GIANT, rings, maxf(wait, 0.2) * 0.9, {"swell": Vector2(1.0, 0.15), "taper": 0.0})
	FlameFx.light(on, GIANT, FlameFx.ring(11, r * 0.42, r * 0.42, r * 0.95, wait), 0.9)
	_loops(on, 8, r * 0.42, r * 0.28, r * 0.95, 0.8, GIANT, wait, 0.0, 0.46)
	PuffFx.burst(on, Color(GIANT[0]), Color(GIANT[1]), PuffFx.ring(10, r * 0.3, r * 0.42, 2.6, 1.0, wait), 0.9, 0.35, {"glow": 0.9})
	# A low corona for as long as it lasts, with a loop now and then.
	on.corona = FlameFx.light(on, GIANT, FlameFx.ring(8, r * 0.36, r * 0.24, r * 0.34, wait + 0.4), maxf(long, 6.0))
	PilotFx.beat(on, 0.7, INF, 1.2, func(at: Node3D, n: int) -> void:
		_loops(at, 2, r * 0.38, r * 0.22, r * 0.62, 0.75, GIANT, 0.0, 1.9 * n, 0.34), wait + 0.8)


## Solar Flare on the Pickler, and Docking Burn's shield on both of them.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"solar_flare":
			_loops(root, 7, 0.55 * sc, 0.42 * sc, 1.4 * sc, 0.65)
			FlameFx.light(root, SUN, FlameFx.ring(8, 0.55 * sc, 0.6 * sc, 1.2 * sc), 0.55)
			PilotFx.sparks(root, Color(SUN[1]), Vector3(0, 0.6, 0), Vector3.UP, 16, 5.0)
			var on := PilotFx.held(u, 5.2)
			if on != null:
				FlameFx.light(on, SUN, FlameFx.ring(5, 0.45 * sc, 0.38 * sc, 0.6 * sc, 0.4), 4.4)
				PilotFx.beat(on, 0.7, 4.5, 1.1, func(at: Node3D, n: int) -> void:
					_loops(at, 2, 0.45 * sc, 0.3 * sc, 0.85 * sc, 0.65, SUN, 0.0, 1.3 * n, 0.3), 0.7)
			return true
		"docking_burn":
			# Docking rings lock on from the feet up, over a burst of jets.
			var rings := []
			for i in 3:
				rings.append([Transform3D(Basis.from_scale(Vector3(0.85, 1, 0.85) * sc), Vector3(0, (0.2 + 0.6 * i) * sc, 0)), 0.07 * i, 0.24])
			StrandFx.up(root, StrandFx.hoop(), DOCK, rings, 0.8, {"swell": Vector2(1.7, 1.0), "taper": 0.0, "spin": 3.0, "beads": 4.0, "bead_speed": 1.5})
			FlameFx.light(root, DOCK, FlameFx.ring(7, 0.6 * sc, 0.5 * sc, 0.95 * sc), 0.5)
			if AbilityFx._ok(src) and u != src:
				StrandFx.cord(src, u, 0.7, DOCK, ROPE, 0.22)
			return true
	return false


## The Pickler rams in: loops of fire leap off whoever it hit.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	var colors: Array = GIANT if rec.ground == "red_giant" else SUN
	_loops(feet, 5, 0.6 * sc, 0.4 * sc, 1.35 * sc, 0.6, colors)
	FlameFx.light(feet, colors, FlameFx.ring(7, 0.55 * sc, 0.55 * sc, 1.0 * sc), 0.5)
	TossFx.fling(feet, TossFx.shard(), ROCK, Color(colors[1]), 8, Vector3(0, 0.4, 0), {"size": 0.26, "out": 3.0, "up": 4.0, "life": 0.8, "heat": 0.8})
	PuffFx.burst(feet, DUST[0], DUST[1], PuffFx.ring(7, 0.4 * sc, 0.7 * sc, 2.4, 0.6), 0.8, 0.45)


## Binary Lock pays out: two suns close on the target and meet.
func struck(_ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> bool:
	var coils := []
	for i in 2:
		coils.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(1.1, 1.4, 1.1)), Vector3(0, 0.1, 0)), 0.0, 0.3])
	StrandFx.up(root, StrandFx.helix(1.1, 0.12), SUN, coils, 0.5, {"spin": 10.0, "draw_time": 0.22, "swell": Vector2(1.2, 0.7)})
	FlameFx.light(root, SUN, [[Vector3(0, 0.8, 0), 0.8, 1.2, 0.18], [Vector3(0.2, 0.7, 0), 0.5, 0.9, 0.2], [Vector3(-0.2, 0.7, 0), 0.5, 0.9, 0.2]], 0.4)
	PilotFx.sparks(root, Color(SUN[1]), Vector3(0, 1.1, 0), Vector3.ZERO, 14, 5.5)
	return true
