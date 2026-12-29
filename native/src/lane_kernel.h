#pragma once
#include "walk_kernel.h"

/// The distance questions of map/lane.gd, and Minion._lane_walk_point.
class LaneKernel : public godot::RefCounted {
	GDCLASS(LaneKernel, godot::RefCounted)

public:
	void setup(const godot::PackedVector3Array &p_points);
	double progress(const godot::Vector3 &p);
	godot::Vector3 point_at(double s) const;
	double distance_to(const godot::Vector3 &p);
	/// Where a minion standing at `p` walks next. `from_a`: its team starts at the lane's first point.
	godot::Vector3 walk_point(const godot::Vector3 &p, bool from_a, double lane_z, double look_ahead, double radius, const godot::Ref<WalkKernel> &walk);

protected:
	static void _bind_methods();

private:
	std::vector<godot::Vector3> points;
	std::vector<float> cum;
	godot::Vector3 memo_p = godot::Vector3(INFINITY, INFINITY, INFINITY);
	double memo_s = 0.0;

	double length() const { return cum.empty() ? 0.0 : cum.back(); }
	int segment_at(double s) const;
	godot::Vector3 dir_at(double s) const;
	godot::Vector3 normal_at(double s) const;
};
