#include "lane_kernel.h"

#include <algorithm>

using namespace godot;
using relay::clampd;
using relay::len;

void LaneKernel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "points"), &LaneKernel::setup);
	ClassDB::bind_method(D_METHOD("progress", "p"), &LaneKernel::progress);
	ClassDB::bind_method(D_METHOD("point_at", "s"), &LaneKernel::point_at);
	ClassDB::bind_method(D_METHOD("distance_to", "p"), &LaneKernel::distance_to);
	ClassDB::bind_method(D_METHOD("walk_point", "p", "from_a", "lane_z", "look_ahead", "radius", "walk"), &LaneKernel::walk_point);
	ClassDB::bind_method(D_METHOD("march", "unit", "from_a", "lane_z", "look_ahead", "radius", "max_step", "side", "route_goal", "look", "crowd", "delta", "walk"), &LaneKernel::march);
	ClassDB::bind_method(D_METHOD("goal"), &LaneKernel::goal);
	ClassDB::bind_method(D_METHOD("routed_to"), &LaneKernel::routed_to);
	ClassDB::bind_method(D_METHOD("fight", "unit", "target", "reach", "leash", "chase", "chase_from", "winding", "radius", "max_step", "side", "route_goal", "look", "crowd", "delta", "walk"), &LaneKernel::fight);
}

void LaneKernel::setup(const PackedVector3Array &p_points) {
	points.assign(p_points.ptr(), p_points.ptr() + p_points.size());
	cum.resize(points.size());
	double total = 0.0;
	for (size_t i = 0; i < points.size(); i++) {
		if (i > 0) {
			total += points[i - 1].distance_to(points[i]);
		}
		cum[i] = (float)total;
	}
	memo_p = Vector3(INFINITY, INFINITY, INFINITY);
	memo_s = 0.0;
}

double LaneKernel::progress(const Vector3 &p) {
	if (p == memo_p) {
		return memo_s;
	}
	double best_s = 0.0;
	double best_d = INFINITY;
	for (size_t i = 1; i < points.size(); i++) {
		const Vector3 &a = points[i - 1];
		const Vector3 &b = points[i];
		Vector2 ab(b.x - a.x, b.z - a.z);
		Vector2 ap(p.x - a.x, p.z - a.z);
		double len2 = ab.length_squared();
		double f = len2 <= 0.0 ? 0.0 : clampd(ap.dot(ab) / len2, 0.0, 1.0);
		double d = len(ap - ab * f);
		if (d < best_d) {
			best_d = d;
			best_s = cum[i - 1] + f * std::sqrt(len2);
		}
	}
	memo_p = p;
	memo_s = best_s;
	return best_s;
}

int LaneKernel::segment_at(double s) const {
	int n = (int)points.size();
	for (int i = 1; i < n; i++) {
		if (s <= cum[i] || i == n - 1) {
			return i;
		}
	}
	return -1;
}

Vector3 LaneKernel::point_at(double s) const {
	if (points.size() == 1) {
		return points[0];
	}
	s = clampd(s, 0.0, length());
	int i = segment_at(s);
	if (i < 0) {
		return Vector3();
	}
	double seg = (double)cum[i] - cum[i - 1];
	double f = seg <= 0.0 ? 0.0 : (s - cum[i - 1]) / seg;
	return points[i - 1].lerp(points[i], f);
}

Vector3 LaneKernel::dir_at(double s) const {
	int i = segment_at(clampd(s, 0.0, length()));
	return i < 0 ? Vector3(1, 0, 0) : (points[i] - points[i - 1]).normalized();
}

Vector3 LaneKernel::normal_at(double s) const {
	Vector3 d = dir_at(s);
	return Vector3(d.z, 0.0, -d.x);
}

double LaneKernel::distance_to(const Vector3 &p) {
	Vector3 q = point_at(progress(p));
	return len(Vector2(p.x - q.x, p.z - q.z));
}

Vector3 LaneKernel::walk_point(const Vector3 &p, bool from_a, double lane_z, double look_ahead, double radius, const Ref<WalkKernel> &walk) {
	double end = length();
	double s = progress(p);
	double ts = from_a ? s : end - s;
	double off = distance_to(p);
	double ahead = clampd(look_ahead - off, 1.0, look_ahead);
	if (ts + ahead >= end) {
		double at = from_a ? end : end - end;
		Vector3 d = dir_at(at);
		if (!from_a) {
			d = -d;
		}
		Vector3 last = point_at(at);
		return last + d * 6.0 + normal_at(progress(last)) * lane_z;
	}
	auto spot = [&](double t) {
		Vector3 target = point_at(from_a ? t : end - t);
		target += normal_at(progress(target)) * lane_z;
		return target;
	};
	Vector3 target = spot(ts + ahead);
	if (walk->near_structure(target, radius + 0.55)) {
		target = spot(ts + ahead + 4.5);
	}
	return target;
}

/// Minion._lane_offset.
double LaneKernel::offset(const Vector3 &p) {
	double s = progress(p);
	return s <= 0.01 || s >= length() - 0.01 ? 0.0 : distance_to(p);
}

/// Unit._move_toward while nothing stands in the way. 0: GDScript walks.
int LaneKernel::step(Node3D *unit, const Vector3 &at, const Vector3 &to, double radius, double max_step, double side,
		const Variant &route_goal, bool look, WalkKernel *walk) {
	Vector3 target = walk->push_out(to, radius, at, true);
	int out = ACTED | WALKED;
	if (route_goal.get_type() == Variant::VECTOR3 && (look || !(((Vector3)route_goal).distance_to(target) < 1.0))) {
		if (!walk->straight(at, target, radius)) {
			return 0;
		}
		routed = target;
		out |= ROUTED;
	}
	switch (walk->move(unit, target, radius, max_step, side)) {
		case WalkKernel::HAND_BACK:
			return 0;
		case WalkKernel::STAYED:
			return out | STOOD;
	}
	return out;
}

/// Minion._collide_with_units and Unit._push_out_of_rocks.
int LaneKernel::spread(Node3D *unit, double radius, double delta, WalkKernel *walk) {
	if (walk->crowd(unit, radius, delta) != WalkKernel::DONE) {
		return 0;
	}
	walk->settle(unit, radius);
	return SETTLED;
}

int LaneKernel::march(Node3D *unit, bool from_a, double lane_z, double look_ahead, double radius, double max_step, double side,
		const Variant &route_goal, bool look, bool crowd, double delta, const Ref<WalkKernel> &walk) {
	Vector3 at = unit->get_global_position();
	double s = progress(at);
	// In the enemy base it may have to look for a tower to fight first.
	if (!((from_a ? s : length() - s) < length() - 3.0)) {
		return 0;
	}
	Vector3 to = walk_point(at, from_a, lane_z, look_ahead, radius, walk);
	if (len(Vector2(at.x - to.x, at.z - to.z)) < 0.08) {
		return 0;
	}
	int out = step(unit, at, to, radius, max_step, side, route_goal, look, *walk);
	if (out == 0) {
		return 0;
	}
	marched_to = to;
	return crowd ? out | spread(unit, radius, delta, *walk) : out;
}

int LaneKernel::fight(Node3D *unit, Node3D *target, double reach, double leash, double chase, const Vector3 &chase_from,
		bool winding, double radius, double max_step, double side, const Variant &route_goal, bool look, bool crowd, double delta,
		const Ref<WalkKernel> &walk) {
	Vector3 at = unit->get_global_position();
	Vector3 foe = target->get_global_position();
	bool near = len(Vector2(at.x - foe.x, at.z - foe.z)) <= reach;
	// Minion._may_fight.
	if (leash >= 0.0) {
		if (offset(at) > leash) {
			return 0;
		}
		if (!near && (chase < 0.0 || offset(foe) > leash || len(Vector2(at.x - chase_from.x, at.z - chase_from.z)) > chase)) {
			return 0;
		}
	}
	int out = ACTED;
	if (!winding) {
		if (near) {
			WalkKernel::face(unit, at, foe);
			out |= NEAR;
		} else {
			out = step(unit, at, foe, radius, max_step, side, route_goal, look, *walk);
			if (out == 0) {
				return 0;
			}
		}
	}
	return crowd ? out | spread(unit, radius, delta, *walk) : out;
}
