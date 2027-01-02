#pragma once
#include "wall_kernel.h"

#include <unordered_map>

#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>

/// The walking rules of core/game.gd (rocks, structures, walls, map edge), the
/// step of Unit._move_toward and the minion crowding of entities/minion.gd.
/// GDScript hands over the obstacles whenever they change (set_world) and the
/// crowd once a frame (set_crowd); every other call only asks.
class WalkKernel : public godot::RefCounted {
	GDCLASS(WalkKernel, godot::RefCounted)

public:
	/// What move() and crowd() did.
	enum Result {
		DONE, ///< Moved (or had nothing to do).
		HAND_BACK, ///< Not handled here: GDScript finishes the job.
		STAYED, ///< Already there.
	};

	void set_world(const godot::PackedVector3Array &p_circles, int p_terrain, const godot::PackedVector2Array &p_bounds,
			const godot::Rect2 &p_arena, const godot::Ref<WallKernel> &p_walls, double p_pylon_radius, double p_pylon_offset);
	godot::Vector3 push_out(const godot::Vector3 &p, double radius, const godot::Variant &from, bool include_towers);
	godot::Vector3 slide(const godot::Vector3 &from, const godot::Vector3 &to, double radius);
	bool spot_clear(const godot::Vector3 &p, double radius) const;
	bool near_structure(const godot::Vector3 &p, double radius) const;
	int structure_ahead(const godot::Vector2 &a, const godot::Vector2 &dir, double distance, double radius, int skip) const;

	/// Whether the way from `from` to `to` needs no detour round a wall (Unit._route_aim).
	bool straight(const godot::Vector3 &from, const godot::Vector3 &to, double radius) const {
		return walls.is_valid() && walls->aim(from, to, radius) == to;
	}
	/// `side`: which way round a structure the unit takes when both are as
	/// long, 1 or -1. 0: GDScript leads it round (Voyagers, maps with doors).
	int move(godot::Node3D *unit, const godot::Vector3 &target, double radius, double max_step, double side);
	void settle(godot::Node3D *unit, double radius);
	/// Unit.face_point for a unit that stands `at`.
	static void face(godot::Node3D *unit, const godot::Vector3 &at, const godot::Vector3 &p);

	void set_crowd(const godot::Array &minions, const godot::PackedFloat64Array &minion_radii,
			const godot::Array &voyagers, const godot::PackedFloat64Array &voyager_radii);
	void crowd_drop(godot::Node3D *unit);
	int crowd(godot::Node3D *unit, double radius, double delta);
	/// The minions `unit` may be touching, in the order Minion.crowd_push visits them.
	godot::Array crowd_near(godot::Node3D *unit, double radius);
	godot::Array crowd_within(const godot::Vector3 &p, double reach) const;
	godot::Vector2 crowd_push() const { return pushed; }

protected:
	static void _bind_methods();

private:
	static constexpr double GRID_REACH = 3.0;
	static constexpr double CELL_RADIUS = 0.8;
	static constexpr double CELL_REACH = 0.8 + 0.71;
	static constexpr double ARENA_MARGIN = 12.0;
	static constexpr double STEER_MARGIN = 0.08;
	static constexpr int CELLS = 256; // Cells are remembered out to 256 m.
	// Crowding, from Minion.
	static constexpr double SPREAD_FILL = 0.9;
	static constexpr double SPREAD_RATE = 20.0;
	static constexpr double SPREAD_MAX_SPEED = 4.0;
	static constexpr double SPREAD_CELL = 2.0;

	std::vector<godot::Vector3> circles;
	int terrain = 0;
	std::vector<godot::Vector2> bounds;
	bool bounds_ccw = false;
	godot::Rect2 arena;
	bool has_arena = false;
	godot::Ref<WallKernel> walls;
	double pylon_radius = 0.0, pylon_offset = 0.0;
	relay::ShapeGrid rocks;
	std::vector<int8_t> cells; // -1 unknown, 0 blocked or unsure, 1 clear.

	struct Body {
		uint64_t id;
		double radius;
	};
	std::unordered_map<uint64_t, std::vector<Body>> crowd_cells;
	std::vector<Body> crowd_voyagers;
	std::vector<uint64_t> dropped;
	/// How a unit walks round a structure: Unit._bypass_*. Until the obstacles change.
	struct Bypass {
		double radius = -1.0, side = 0.0;
		godot::Vector3 from, goal;
		std::vector<int> group;
	};
	std::unordered_map<uint64_t, Bypass> bypasses;
	godot::Vector2 pushed;

	bool in_arena(const godot::Vector3 &p) const;
	godot::Vector3 inside_bounds(const godot::Vector3 &p, double margin) const;
	godot::Vector3 walk_bounds(const godot::Vector3 &p, double radius, bool in_arena) const;
	int first_rock_inside(const godot::Vector3 &p, double radius) const;
	bool clear_cell(const godot::Vector3 &p);
	bool point_clear(const godot::Vector3 &p, double radius, bool include_towers, bool in_arena) const;
	godot::Vector3 resolve(godot::Vector3 p, double radius, const godot::Vector3 *from, bool include_towers, bool in_arena) const;
	godot::Vector3 push(godot::Vector3 p, double radius, const godot::Vector3 *from, bool include_towers);
	double steer_radius(const godot::Vector3 &c, double radius) const;
	void structure_group(int hit, double radius, std::vector<int> &group) const;
	bool bypass_clear(const std::vector<int> &group, const godot::Vector2 &a, const godot::Vector2 &dir, double side, double radius);
	godot::Vector2 tangent(const godot::Vector2 &a, int i, double side, double radius) const;
	godot::Vector2 steer(uint64_t unit, const godot::Vector3 &at, const godot::Vector2 &dir, double d, const godot::Vector3 &target,
			int hit, double radius, double even);
	static uint64_t cell_key(int x, int z) { return ((uint64_t)(uint32_t)x << 32) | (uint32_t)z; }
	bool is_dropped(uint64_t id) const;
};
