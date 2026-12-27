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
