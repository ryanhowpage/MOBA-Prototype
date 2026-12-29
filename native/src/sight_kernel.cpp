#include "sight_kernel.h"

#include <algorithm>

#include <godot_cpp/variant/dictionary.hpp>

using namespace godot;
using relay::floori;
using relay::ShapeGrid;

void SightKernel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "segments", "circles", "clouds"), &SightKernel::setup);
	ClassDB::bind_method(D_METHOD("blocked", "a", "b"), &SightKernel::blocked);
	ClassDB::bind_method(D_METHOD("can_see_point", "from", "to", "radius"), &SightKernel::can_see_point);
	ClassDB::bind_method(D_METHOD("cloud_at", "p"), &SightKernel::cloud_at);
}

void SightKernel::setup(const PackedVector4Array &p_segments, const PackedVector3Array &p_circles, const Array &p_clouds) {
	segs.assign(p_segments.ptr(), p_segments.ptr() + p_segments.size());
	circles.assign(p_circles.ptr(), p_circles.ptr() + p_circles.size());
	clouds.clear();
	cloud_boxes.clear();
	for (int i = 0; i < p_clouds.size(); i++) {
		PackedVector2Array poly = p_clouds[i];
		if (poly.is_empty()) {
			continue;
		}
		Rect2 box(poly[0], Vector2());
		for (int k = 0; k < poly.size(); k++) {
			box = box.expand(poly[k]);
		}
		clouds.emplace_back(poly.ptr(), poly.ptr() + poly.size());
		cloud_boxes.push_back(box);
	}
	std::vector<Rect2> boxes;
	for (const Vector4 &s : segs) {
		boxes.push_back(Rect2(std::min(s.x, s.z), std::min(s.y, s.w), std::abs(s.z - s.x), std::abs(s.w - s.y)));
	}
	for (const Vector3 &c : circles) {
		boxes.push_back(Rect2(c.x - c.z, c.y - c.z, c.z * 2.0f, c.z * 2.0f));
	}
	grid.build(boxes);
	stamp.assign(boxes.size(), 0);
	query = 0;
}

bool SightKernel::hits(int shape, const Vector2 &a, const Vector2 &b) const {
	if (shape < (int)segs.size()) {
		const Vector4 &s = segs[shape];
		return relay::segments_cross(a, b, Vector2(s.x, s.y), Vector2(s.z, s.w), nullptr);
	}
	const Vector3 &c = circles[shape - segs.size()];
	Vector2 o(c.x, c.y);
	return (double)o.distance_squared_to(relay::closest_on_segment(o, a, b)) < (double)c.z * c.z;
}

bool SightKernel::blocked(const Vector2 &a, const Vector2 &b) {
	if (stamp.empty()) {
		return false;
	}
	query++;
	const double CELL = ShapeGrid::CELL;
	// Kept to the cells that hold shapes, so an endless line can't loop for ever.
	int x0 = std::max(floori(std::min(a.x, b.x) / CELL), grid.min_x());
	int x1 = std::min(floori(std::max(a.x, b.x) / CELL), grid.max_x());
	int z0 = std::max(floori(std::min(a.y, b.y) / CELL), grid.min_z());
	int z1 = std::min(floori(std::max(a.y, b.y) / CELL), grid.max_z());
	for (int cx = x0; cx <= x1; cx++) {
		for (int cz = z0; cz <= z1; cz++) {
			for (int i : grid.at(cx, cz)) {
				if (stamp[i] == query) {
					continue;
				}
				stamp[i] = query;
				if (hits(i, a, b)) {
					return true;
				}
			}
		}
	}
	return false;
}

bool SightKernel::can_see_point(const Vector2 &from, const Vector2 &to, double radius) {
	if (!blocked(from, to)) {
		return true;
	}
	if (radius <= 0.05) {
		return false;
	}
	Vector2 d = to - from;
	Vector2 side = Vector2(d.y, -d.x).normalized() * (float)radius * 0.9f;
	return !blocked(from, to + side) || !blocked(from, to - side);
}

int SightKernel::cloud_at(const Vector2 &p) const {
	for (size_t i = 0; i < clouds.size(); i++) {
		if (cloud_boxes[i].has_point(p) && relay::point_in_polygon(p, clouds[i])) {
			return (int)i;
		}
	}
	return -1;
}

void VisionKernel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("rebuild", "blockers", "ids", "unit_teams", "positions", "radii", "sights", "reveals", "flags", "forced", "teams"), &VisionKernel::rebuild);
	ClassDB::bind_method(D_METHOD("point_spotted", "team", "p", "radius", "cloud"), &VisionKernel::point_spotted);
	ClassDB::bind_method(D_METHOD("source_positions", "team"), &VisionKernel::source_positions);
}

Array VisionKernel::rebuild(const Ref<SightKernel> &p_blockers, const PackedInt64Array &ids, const PackedInt32Array &unit_teams,
		const PackedVector2Array &positions, const PackedFloat64Array &radii, const PackedFloat64Array &sights,
		const PackedFloat64Array &reveals, const PackedByteArray &flags, const PackedByteArray &forced, int teams) {
	blockers = p_blockers;
	Dictionary seen[TEAMS];
	for (int t = 0; t < TEAMS; t++) {
		sources[t].clear();
		max_sight[t] = 0.0;
	}
	int64_t n = ids.size();
	bool whole = unit_teams.size() == n && positions.size() == n && radii.size() == n && sights.size() == n &&
			reveals.size() == n && flags.size() == n && forced.size() == n;
	ERR_FAIL_COND_V_MSG(!whole, Array::make(seen[0], seen[1], seen[2]), "VisionKernel.rebuild: the arrays differ in length.");
	std::vector<int> cloud(n, -1);
	for (int64_t i = 0; i < n; i++) {
		if (blockers.is_valid()) {
			cloud[i] = blockers->cloud_at(positions[i]);
		}
		int t = unit_teams[i];
		if (!(flags[i] & SOURCE) || t < 0 || t >= TEAMS) {
			continue;
		}
		const Vector2 &p = positions[i];
		sources[t].push_back({ p, (float)sights[i], (float)radii[i], cloud[i], floori(p.x / CELL), floori(p.y / CELL),
				(flags[i] & TRUE_SIGHT) != 0, (flags[i] & STRUCTURE) != 0 });
		max_sight[t] = std::max(max_sight[t], sights[i]);
	}
	for (int64_t i = 0; i < n; i++) {
		bool structure = flags[i] & STRUCTURE;
		int hidden_in = (flags[i] & EXPOSED) ? -1 : cloud[i];
		for (int t = 0; t < TEAMS; t++) {
			if (!(teams & (1 << t)) || t == unit_teams[i]) {
				continue;
			}
			if (structure || (forced[i] & (1 << t)) ||
					spotted(t, positions[i], radii[i], flags[i] & STEALTHED, reveals[i], hidden_in)) {
				seen[t][ids[i]] = true;
			}
		}
	}
	return Array::make(seen[0], seen[1], seen[2]);
}

bool VisionKernel::spotted(int team, const Vector2 &p, double radius, bool stealthed, double reveal, int cloud) const {
	double window = std::ceil((max_sight[team] + radius) / CELL);
	int cx = floori(p.x / CELL), cz = floori(p.y / CELL);
	for (const Source &s : sources[team]) {
		if (std::abs(s.cx - cx) > window || std::abs(s.cz - cz) > window) {
			continue;
		}
		double reach = s.sight + radius;
		if (stealthed && !s.true_sight) {
			if (reveal <= 0.0) {
				continue;
			}
			reach = std::min(reach, reveal + s.size + radius);
		}
		double d2 = s.pos.distance_squared_to(p);
		if (!(d2 <= reach * reach)) {
			continue;
		}
		// Vision.clear_line
		if (s.structure || blockers.is_null()) {
			return true;
		}
		if (cloud >= 0 && cloud != s.cloud && !s.true_sight) {
			double touch = CLOUD_TOUCH + s.size + radius;
			if (d2 > touch * touch) {
				continue;
			}
		}
		if (!blockers->has_walls() || blockers->can_see_point(s.pos, p, radius)) {
			return true;
		}
	}
	return false;
}

bool VisionKernel::point_spotted(int team, const Vector2 &p, double radius, int cloud) const {
	return team >= 0 && team < TEAMS && spotted(team, p, radius, false, 0.0, cloud);
}

PackedVector2Array VisionKernel::source_positions(int team) const {
	PackedVector2Array out;
	if (team >= 0 && team < TEAMS) {
		for (const Source &s : sources[team]) {
			out.push_back(s.pos);
		}
	}
	return out;
}
