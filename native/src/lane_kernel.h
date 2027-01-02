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

	/// What march() and fight() did, added up. Nothing: GDScript does the whole step.
	enum Step {
		ACTED = 1,
		SETTLED = 2, ///< It was pushed out of the crowd and the rocks too.
		STOOD = 4, ///< It walks, but was on the spot already.
		ROUTED = 8, ///< Looked for a way round the walls: none in between (routed_to).
		NEAR = 16, ///< In reach of its target, and turned to it.
		WALKED = 32,
	};
	/// One frame of a minion with nobody to fight: Minion._think, _tick_combat
	/// and what Unit._process does after them. `route_goal`: Unit._route_goal
	/// (null without walls); `look`: time to look for a way round them again.
	int march(godot::Node3D *unit, bool from_a, double lane_z, double look_ahead, double radius, double max_step, double side,
			const godot::Variant &route_goal, bool look, bool crowd, double delta, const godot::Ref<WalkKernel> &walk);
	/// Where march() walked to.
	godot::Vector3 goal() const { return marched_to; }
	godot::Vector3 routed_to() const { return routed; }
	/// The same for one with a target: turns to it within `reach`, else walks
	/// after it. `leash`: how far off the lane it may fight (below 0:
	/// anywhere). `chase`: the farthest it may be from `chase_from` (below 0: it
	/// may not go after anything). `winding`: in the middle of an attack.
	int fight(godot::Node3D *unit, godot::Node3D *target, double reach, double leash, double chase, const godot::Vector3 &chase_from,
			bool winding, double radius, double max_step, double side, const godot::Variant &route_goal, bool look, bool crowd, double delta,
			const godot::Ref<WalkKernel> &walk);

protected:
	static void _bind_methods();

private:
	std::vector<godot::Vector3> points;
	std::vector<float> cum;
	godot::Vector3 memo_p = godot::Vector3(INFINITY, INFINITY, INFINITY);
	double memo_s = 0.0;
	godot::Vector3 marched_to, routed;

	double length() const { return cum.empty() ? 0.0 : cum.back(); }
	int segment_at(double s) const;
	godot::Vector3 dir_at(double s) const;
	godot::Vector3 normal_at(double s) const;
	double offset(const godot::Vector3 &p);
	int step(godot::Node3D *unit, const godot::Vector3 &at, const godot::Vector3 &to, double radius, double max_step, double side,
			const godot::Variant &route_goal, bool look, WalkKernel *walk);
	static int spread(godot::Node3D *unit, double radius, double delta, WalkKernel *walk);
};
