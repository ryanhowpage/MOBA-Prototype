#pragma once
#include "geo.h"

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_int64_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/packed_vector4_array.hpp>

/// The queries of core/sight_blockers.gd: is the line between two points clear
/// of walls, block edges and rocks, and which cloud does a point stand in.
class SightKernel : public godot::RefCounted {
	GDCLASS(SightKernel, godot::RefCounted)

public:
	void setup(const godot::PackedVector4Array &p_segments, const godot::PackedVector3Array &p_circles, const godot::Array &p_clouds);
	bool blocked(const godot::Vector2 &a, const godot::Vector2 &b);
	bool can_see_point(const godot::Vector2 &from, const godot::Vector2 &to, double radius);
	int cloud_at(const godot::Vector2 &p) const;

	bool has_walls() const { return !stamp.empty(); }

protected:
	static void _bind_methods();

private:
	std::vector<godot::Vector4> segs;
	std::vector<godot::Vector3> circles;
	std::vector<std::vector<godot::Vector2>> clouds;
	std::vector<godot::Rect2> cloud_boxes;
	// Shape i is segs[i], then circles[i - segs.size()].
	relay::ShapeGrid grid;
	std::vector<uint64_t> stamp;
	uint64_t query = 0;

	bool hits(int shape, const godot::Vector2 &a, const godot::Vector2 &b) const;
};

/// The part of core/vision.gd that runs for every pair: which units each
/// team's sight sources see.
class VisionKernel : public godot::RefCounted {
	GDCLASS(VisionKernel, godot::RefCounted)

public:
	static constexpr int TEAMS = 3;
	static constexpr double CELL = 16.0; // Vision.CELL
	static constexpr double CLOUD_TOUCH = 2.5; // SightBlockers.CLOUD_TOUCH
	enum Flag {
		SOURCE = 1, // reveals the fog for its team
		TRUE_SIGHT = 2,
		STRUCTURE = 4,
		STEALTHED = 8,
		EXPOSED = 16, // gave its cloud away
	};

	/// One entry per living unit in every array. `forced` has bit t set where
	/// team t sees the unit whatever the terrain says; `teams` has bit t set for
	/// each team in play. Returns one Dictionary of seen ids per team.
	godot::Array rebuild(const godot::Ref<SightKernel> &p_blockers, const godot::PackedInt64Array &ids, const godot::PackedInt32Array &unit_teams,
			const godot::PackedVector2Array &positions, const godot::PackedFloat64Array &radii, const godot::PackedFloat64Array &sights,
			const godot::PackedFloat64Array &reveals, const godot::PackedByteArray &flags, const godot::PackedByteArray &forced, int teams);
	bool point_spotted(int team, const godot::Vector2 &p, double radius, int cloud) const;
	godot::PackedVector2Array source_positions(int team) const;

protected:
	static void _bind_methods();

private:
	struct Source {
		godot::Vector2 pos;
		float sight, size;
		int cloud, cx, cz;
		bool true_sight, structure;
	};
	std::vector<Source> sources[TEAMS];
	double max_sight[TEAMS] = { 0.0, 0.0, 0.0 };
	godot::Ref<SightKernel> blockers;

	bool spotted(int team, const godot::Vector2 &p, double radius, bool stealthed, double reveal, int cloud) const;
};
