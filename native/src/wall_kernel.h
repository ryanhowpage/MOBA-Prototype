#pragma once
#include "geo.h"

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_vector4_array.hpp>
#include <godot_cpp/variant/typed_array.hpp>

/// The queries of map/lane_walls.gd: push a unit out of a wall, test whether a
/// straight walk crosses one, and pick the waypoint that leads round it.
class WallKernel : public godot::RefCounted {
	GDCLASS(WallKernel, godot::RefCounted)

public:
	static constexpr double GRID_REACH = 3.0;
	static constexpr double WAYPOINT_REACHED = 0.05;

	/// `segments` are the free walls, then the block edges, as in LaneWalls.
	void setup(const godot::PackedVector4Array &p_segments, double p_half, const godot::Array &p_blocks,
			const godot::PackedVector2Array &p_nodes, const godot::PackedFloat32Array &p_dist);
	godot::Vector3 push_out(const godot::Vector3 &p, double radius, const godot::Variant &from) const;
	bool crosses(const godot::Vector2 &a, const godot::Vector2 &b, double radius);
	godot::Vector3 aim(const godot::Vector3 &from, const godot::Vector3 &to, double radius);
	int block_at(const godot::Vector2 &q) const;

	godot::Vector3 push(const godot::Vector3 &p, double radius, const godot::Vector3 *from) const;
	bool disk_clear(const godot::Vector2 &q, double radius) const;

protected:
	static void _bind_methods();

private:
	struct Seg {
		godot::Vector2 a, b;
		float box[4];
	};
	std::vector<Seg> segs;
	std::vector<std::vector<godot::Vector2>> blocks;
	std::vector<godot::Rect2> block_boxes;
	double half = 0.4;
	relay::ShapeGrid grid;
	std::vector<int> all;
	std::vector<uint64_t> seen;
	uint64_t query = 0;
	int blocker = -1;
	std::vector<godot::Vector2> nodes;
	std::vector<int> node_ids;
	std::vector<float> dist;
	relay::ShapeGrid near_nodes;
	std::vector<float> to_goal;
	std::vector<int> eligible, visible;

	int first_inside(const godot::Vector2 &q, double rr, double radius) const;
	godot::Vector2 out_of_block(const godot::Vector2 &q, int block, double rr, const godot::Vector3 *from) const;
	bool blocked(const godot::Vector2 &a, const godot::Vector2 &b, double radius);
	double route_ceiling(const godot::Vector2 &a, const godot::Vector2 &b, double radius);
};
