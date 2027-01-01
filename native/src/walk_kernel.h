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

	int move(godot::Node3D *unit, const godot::Vector3 &target, double radius, double max_step);
	void settle(godot::Node3D *unit, double radius);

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
	static uint64_t cell_key(int x, int z) { return ((uint64_t)(uint32_t)x << 32) | (uint32_t)z; }
	bool is_dropped(uint64_t id) const;
};
