class_name NpcMoveFx
extends RefCounted
## Warning shapes, impact bursts and model poses for the big neutrals' moves:
## the Relay Leviathan's Void Slam, Wing Gust and Abyssal Dive (entities/
## relay_beast.gd) and the Salvage Haulers' slam (entities/salvage_hauler.gd).
## Played by FxDirector from the "npc_move" (a move winds up) and
## "npc_impact" (it lands) events, offline and online alike. Presentation
## only. The slam's own ring and burst still come from "beast_slam_windup"
## and "beast_slam"; here it only poses the model.

## Gold of the Hauler's warning ring and slam.
const HAULER_RING := Color(1.0, 0.72, 0.25)


## A move winds up: its warning shape on the ground and the model's pose.
static func move(ev: Dictionary) -> void:
	if not Game.presentation or Game.world == null:
		return
	var u = ev.get("unit")
	var mv := str(ev.get("mv", ""))
	var dur := float(ev.get("dur", 1.0))
	var at := Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0)))
	var seen := seen_point(u, at)
	match mv:
		"hauler_slam":
			if seen:
				warning_disc(at, float(ev.get("r", 3.0)), HAULER_RING, dur)
		"dive":
			if seen:
				warning_disc(at, float(ev.get("r", 3.0)), DarkRelay.NEBULA.lightened(0.2), dur)
		"gust":
			if seen:
				warning_cone(at, float(ev.get("yaw", 0.0)), float(ev.get("len", 8.0)), float(ev.get("ang", 90.0)), DarkRelay.NEBULA.lightened(0.25), dur)
	var a := MonsterAnim.of(u)
	if a != null and a.has_method("move"):
		a.move(mv, dur)


## A move lands: its burst and the model's impact pose.
static func impact(ev: Dictionary) -> void:
	if not Game.presentation or Game.world == null:
		return
	var u = ev.get("unit")
	var mv := str(ev.get("mv", ""))
	var at := Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0)))
	var seen := seen_point(u, at)
	var a := MonsterAnim.of(u)
	match mv:
		"hauler_slam":
			if a != null:
				a.strike()
			if seen:
				var r := float(ev.get("r", 3.0))
				AbilityFx.shock_ring(Game.world, at, HAULER_RING, r, 0.45, 0.12)
				NpcFx.death(Game.world, at, "salvage", HAULER_RING, 0.9)
		"gust":
			if seen:
				var yaw := float(ev.get("yaw", 0.0))
				var dir := Vector3(sin(yaw), 0.0, cos(yaw))
				var length := float(ev.get("len", 8.0))
				for i in 3:
					AbilityFx.shock_ring(Game.world, at + dir * length * (0.3 + i * 0.3), DarkRelay.NEBULA.lightened(0.3), 1.2 + i * 0.6, 0.35 + i * 0.08, 0.1)
		"dive":
			if seen:
				var r := float(ev.get("r", 3.0))
				AbilityFx.shock_ring(Game.world, at, NpcModels.RELAY, r, 0.5, 0.14)
				NpcFx.death(Game.world, at, "relay_beast", DarkRelay.NEBULA, 1.2)
	if a != null and a.has_method("impact"):
		a.impact(mv)


## True when the viewer's team (offline the player's, online the client's,
## or a team-fog spectator's) can see spot `at`, or `u` is its own unit.
static func seen_point(u, at: Vector3) -> bool:
	return RecallFx._seen_point(u, at)


## A flat warning disc on the ground at `at` for `dur` seconds.
static func warning_disc(at: Vector3, r: float, col: Color, dur: float) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.04
	return _ground(disc, at, 0.0, col, dur)


## A flat warning cone from `at`, facing `yaw`, `length` meters long and
## `angle_deg` wide, for `dur` seconds.
static func warning_cone(at: Vector3, yaw: float, length: float, angle_deg: float, col: Color, dur: float) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var half := deg_to_rad(angle_deg) * 0.5
	var steps := 16
	for i in steps:
		var a0 := -half + 2.0 * half * i / steps
		var a1 := -half + 2.0 * half * (i + 1) / steps
		verts.append(Vector3.ZERO)
		verts.append(Vector3(sin(a1), 0.0, cos(a1)) * length)
		verts.append(Vector3(sin(a0), 0.0, cos(a0)) * length)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _ground(mesh, at, yaw, col, dur)


static func _ground(mesh: Mesh, at: Vector3, yaw: float, col: Color, dur: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := Unit.make_ground_mat(Color(col, 0.35))
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("npc_move_warning")
	Game.world.add_child(mi)
	mi.global_position = Vector3(at.x, 0.06, at.z)
	mi.rotation.y = yaw
	# Brightens as the move is about to land, then clears.
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color", Color(col.lightened(0.2), 0.6), maxf(dur, 0.05)).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
	return mi
