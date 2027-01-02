#include "walk_kernel.h"

#include <algorithm>

#include <godot_cpp/core/math.hpp>
#include <godot_cpp/core/object.hpp>

using namespace godot;
using relay::clampd;
using relay::floori;
using relay::len;

void WalkKernel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_world", "circles", "terrain", "bounds", "arena", "walls", "pylon_radius", "pylon_offset"), &WalkKernel::set_world);
	ClassDB::bind_method(D_METHOD("push_out", "p", "radius", "from", "include_towers"), &WalkKernel::push_out);
	ClassDB::bind_method(D_METHOD("slide", "from", "to", "radius"), &WalkKernel::slide);
	ClassDB::bind_method(D_METHOD("spot_clear", "p", "radius"), &WalkKernel::spot_clear);
	ClassDB::bind_method(D_METHOD("near_structure", "p", "radius"), &WalkKernel::near_structure);
	ClassDB::bind_method(D_METHOD("structure_ahead", "a", "dir", "distance", "radius", "skip"), &WalkKernel::structure_ahead);
	ClassDB::bind_method(D_METHOD("move", "unit", "target", "radius", "max_step", "side"), &WalkKernel::move);
	ClassDB::bind_method(D_METHOD("settle", "unit", "radius"), &WalkKernel::settle);
	ClassDB::bind_method(D_METHOD("set_crowd", "minions", "minion_radii", "voyagers", "voyager_radii"), &WalkKernel::set_crowd);
	ClassDB::bind_method(D_METHOD("crowd_drop", "unit"), &WalkKernel::crowd_drop);
	ClassDB::bind_method(D_METHOD("crowd", "unit", "radius", "delta"), &WalkKernel::crowd);
	ClassDB::bind_method(D_METHOD("crowd_near", "unit", "radius"), &WalkKernel::crowd_near);
	ClassDB::bind_method(D_METHOD("crowd_within", "p", "reach"), &WalkKernel::crowd_within);
	ClassDB::bind_method(D_METHOD("crowd_push"), &WalkKernel::crowd_push);
}

static inline float flat_dist(const Vector3 &a, const Vector3 &b) {
	return len(Vector2(a.x - b.x, a.z - b.z));
}

void WalkKernel::set_world(const PackedVector3Array &p_circles, int p_terrain, const PackedVector2Array &p_bounds,
		const Rect2 &p_arena, const Ref<WallKernel> &p_walls, double p_pylon_radius, double p_pylon_offset) {
	circles.assign(p_circles.ptr(), p_circles.ptr() + p_circles.size());
	terrain = p_terrain;
	bounds.assign(p_bounds.ptr(), p_bounds.ptr() + p_bounds.size());
	double area = 0.0;
	for (size_t i = 0; i < bounds.size(); i++) {
		area += bounds[i].cross(bounds[(i + 1) % bounds.size()]);
	}
	bounds_ccw = area > 0.0;
	arena = p_arena;
	has_arena = p_arena.size != Vector2();
	walls = p_walls;
	pylon_radius = p_pylon_radius;
	pylon_offset = p_pylon_offset;
	std::vector<Rect2> boxes;
	for (const Vector3 &o : circles) {
		double r = o.z + GRID_REACH + 0.01;
		boxes.push_back(Rect2(o.x - r, o.y - r, r * 2.0, r * 2.0));
	}
	rocks.build(boxes);
	cells.assign((size_t)(CELLS * 2 + 1) * (CELLS * 2 + 1), -1);
	bypasses.clear();
}

bool WalkKernel::in_arena(const Vector3 &p) const {
	return has_arena && arena.grow(ARENA_MARGIN).has_point(Vector2(p.x, p.z));
}

Vector3 WalkKernel::inside_bounds(const Vector3 &p, double margin) const {
	int n = (int)bounds.size();
	if (n < 3) {
		return p;
	}
	Vector2 q(p.x, p.z);
	for (int pass = 0; pass < 2; pass++) {
		for (int i = 0; i < n; i++) {
			const Vector2 &a = bounds[i];
			Vector2 e = bounds[(i + 1) % n] - a;
			Vector2 inward = bounds_ccw ? Vector2(-e.y, e.x).normalized() : Vector2(e.y, -e.x).normalized();
			double d = inward.dot(q - a);
			if (d < margin) {
				q += inward * (margin - d);
			}
		}
	}
	return Vector3(q.x, p.y, q.y);
}

Vector3 WalkKernel::walk_bounds(const Vector3 &p, double radius, bool p_in_arena) const {
	if (p_in_arena) {
		Rect2 b = arena.grow(-radius);
		Vector2 end = b.get_end();
		return Vector3(clampd(p.x, b.position.x, end.x), p.y, clampd(p.z, b.position.y, end.y));
	}
	return bounds.empty() ? p : inside_bounds(p, radius);
}

int WalkKernel::first_rock_inside(const Vector3 &p, double radius) const {
	if (circles.empty() || radius > GRID_REACH) {
		return 0;
	}
	for (int i : rocks.at(Vector2(p.x, p.z))) {
		const Vector3 &o = circles[i];
		if (len(Vector2(p.x - o.x, p.z - o.y)) < o.z + radius) {
			return i;
		}
	}
	return (int)circles.size();
}

bool WalkKernel::clear_cell(const Vector3 &p) {
	// Written so that not-a-number fails it too.
	if (!(std::abs(p.x) <= CELLS && std::abs(p.z) <= CELLS)) {
		return false;
	}
	int cx = floori(p.x), cz = floori(p.z);
	int8_t &known = cells[(size_t)(cz + CELLS) * (CELLS * 2 + 1) + (cx + CELLS)];
	if (known >= 0) {
		return known;
	}
	Vector3 center(cx + 0.5, 0.0, cz + 0.5);
	Vector2 flat(center.x, center.z);
	known = (!has_arena || !arena.grow(ARENA_MARGIN + 1.0).has_point(flat)) &&
			inside_bounds(center, CELL_REACH) == center &&
			(walls.is_null() || walls->disk_clear(flat, CELL_REACH)) &&
			first_rock_inside(center, CELL_REACH) == (int)circles.size();
	return known;
}

bool WalkKernel::point_clear(const Vector3 &p, double radius, bool include_towers, bool p_in_arena) const {
	if (!walk_bounds(p, radius, p_in_arena).is_equal_approx(p)) {
		return false;
	}
	if (walls.is_valid() && !walls->push(p, radius, nullptr).is_equal_approx(p)) {
		return false;
	}
	int count = include_towers ? (int)circles.size() : terrain;
	for (int i = first_rock_inside(p, radius); i < count; i++) {
		const Vector3 &c = circles[i];
		if (len(Vector2(p.x - c.x, p.z - c.y)) < c.z + radius - 0.0001) {
			return false;
		}
	}
	return true;
}

Vector3 WalkKernel::resolve(Vector3 p, double radius, const Vector3 *from, bool include_towers, bool p_in_arena) const {
	p = walk_bounds(p, radius, p_in_arena);
	if (walls.is_valid()) {
		p = walls->push(p, radius, from);
	}
	int count = include_towers ? (int)circles.size() : terrain;
	for (int i = first_rock_inside(p, radius); i < count; i++) {
		const Vector3 &o = circles[i];
		Vector2 d(p.x - o.x, p.z - o.y);
		double rr = o.z + radius;
		double dl = len(d);
		if (dl < rr) {
			Vector2 n = dl > 0.001 ? d / dl : Vector2(1, 0);
			p = Vector3(o.x + n.x * rr, p.y, o.y + n.y * rr);
		}
	}
	return p;
}

Vector3 WalkKernel::push(Vector3 p, double radius, const Vector3 *from, bool include_towers) {
	if (radius <= CELL_RADIUS && clear_cell(p)) {
		return p;
	}
	bool here = in_arena(p);
	for (int attempt = 0; attempt < 4; attempt++) {
		if (point_clear(p, radius, include_towers, here)) {
			return p;
		}
		Vector3 clear = resolve(p, radius, from, include_towers, here);
		if (p.is_equal_approx(clear)) {
			break;
		}
		p = clear;
	}
	if (from && flat_dist(p, *from) <= radius && in_arena(*from) == here && point_clear(*from, radius, include_towers, here)) {
		return *from;
	}
	for (int ring = 1; ring < 9; ring++) {
		for (int side = 0; side < 16; side++) {
			Vector2 offset = Vector2(1, 0).rotated(side * Math::TAU / 16.0) * ring * std::max(radius, 0.25);
			Vector3 candidate = p + Vector3(offset.x, 0, offset.y);
			if (point_clear(candidate, radius, include_towers, here)) {
				return candidate;
			}
		}
	}
	return walk_bounds(p, radius, here);
}

Vector3 WalkKernel::push_out(const Vector3 &p, double radius, const Variant &from, bool include_towers) {
	if (from.get_type() == Variant::VECTOR3) {
		Vector3 f = from;
		return push(p, radius, &f, include_towers);
	}
	return push(p, radius, nullptr, include_towers);
}

bool WalkKernel::spot_clear(const Vector3 &p, double radius) const {
	return point_clear(p, radius, true, in_arena(p));
}

Vector3 WalkKernel::slide(const Vector3 &from, const Vector3 &p_to, double radius) {
	Vector3 to = p_to;
	if (circles.empty() && walls.is_null()) {
		return walk_bounds(to, radius, in_arena(from));
	}
	if (radius <= CELL_RADIUS && clear_cell(to)) {
		return to;
	}
	if (walls.is_valid()) {
		to = walls->push(to, radius, &from);
	}
	Vector2 mv(to.x - from.x, to.z - from.z);
	Vector3 p = to;
	for (int i = first_rock_inside(p, radius); i < (int)circles.size(); i++) {
		const Vector3 &o = circles[i];
		Vector2 c(o.x, o.y);
		double rr = o.z + radius;
		Vector2 d = Vector2(p.x, p.z) - c;
		double dl = len(d);
		if (dl >= rr) {
			continue;
		}
		Vector2 n = dl > 0.001 ? d / dl : (Vector2(from.x, from.z) - c).normalized();
		Vector2 q = c + n * rr;
		if (len(mv) > 0.0001 && n.dot(mv.normalized()) < -0.92) {
			Vector2 tangent(-n.y, n.x);
			if (tangent.dot(mv) < 0.0f) {
				tangent = -tangent;
			}
			q += tangent * len(mv);
		}
		p = Vector3(q.x, p.y, q.y);
	}
	return push(p, radius, &from, true);
}

bool WalkKernel::near_structure(const Vector3 &p, double radius) const {
	int i = first_rock_inside(p, radius);
	return i >= terrain && i < (int)circles.size();
}

double WalkKernel::steer_radius(const Vector3 &c, double radius) const {
	double size = c.z + radius;
	if (Math::is_equal_approx((double)c.z, pylon_radius) && size < pylon_offset) {
		return size + std::min(STEER_MARGIN, (pylon_offset - size) * 0.8);
	}
	return size + STEER_MARGIN;
}

int WalkKernel::structure_ahead(const Vector2 &a, const Vector2 &dir, double distance, double radius, int skip) const {
	if ((int)circles.size() == terrain) {
		return -1;
	}
	double reach = std::min(distance, 2.0 * std::max(0.0, GRID_REACH - radius - STEER_MARGIN));
	double nearest = INFINITY;
	int hit = -1;
	const std::vector<int> &candidates = rocks.at(a + dir * (0.5 * reach));
	if (candidates.empty() || candidates.back() < terrain) {
		return -1;
	}
	for (int i : candidates) {
		if (i < terrain || i == skip) {
			continue;
		}
		const Vector3 &c = circles[i];
		Vector2 v = Vector2(c.x, c.y) - a;
		double along = v.dot(dir);
		if (along <= 0.0 || along - c.z - radius - STEER_MARGIN >= std::min(nearest, reach)) {
			continue;
		}
		double size = steer_radius(c, radius) - 0.001;
		if ((v - dir * std::min(along, reach)).length_squared() >= size * size) {
			continue;
		}
		if (along >= distance) {
			continue;
		}
		nearest = along - size;
		hit = i;
	}
	return hit;
}

/// Game.structure_group.
void WalkKernel::structure_group(int hit, double radius, std::vector<int> &group) const {
	group.assign(1, hit);
	for (size_t k = 0; k < group.size(); k++) {
		const Vector3 c = circles[group[k]];
		for (int i : rocks.at(Vector2(c.x, c.y))) {
			if (i < terrain || std::find(group.begin(), group.end(), i) != group.end()) {
				continue;
			}
			const Vector3 &other = circles[i];
			if (len(Vector2(c.x - other.x, c.y - other.y)) <= (double)c.z + other.z + 2.0 * radius) {
				group.push_back(i);
			}
		}
	}
}

/// Unit._bypass_clear.
bool WalkKernel::bypass_clear(const std::vector<int> &group, const Vector2 &a, const Vector2 &dir, double side, double radius) {
	Vector2 normal = Vector2(-dir.y, dir.x) * side;
	double outer = -INFINITY;
	Vector2 edge;
	for (int i : group) {
		const Vector3 &c = circles[i];
		Vector2 p = Vector2(c.x, c.y) + normal * steer_radius(c, radius);
		if (p.dot(normal) > outer) {
			outer = p.dot(normal);
			edge = p;
		}
	}
	Vector2 entry = edge - dir * std::min(1.4, std::max(0.0, (double)(edge - a).dot(dir)));
	Vector2 exit = edge + dir * 1.4;
	if (walls.is_valid() && (walls->crosses(a, entry, radius) || walls->crosses(entry, exit, radius))) {
		return false;
	}
	return spot_clear(Vector3(edge.x, 0.0, edge.y), radius) && spot_clear(Vector3(entry.x, 0.0, entry.y), radius) &&
			spot_clear(Vector3(exit.x, 0.0, exit.y), radius);
}

/// Unit._tangent.
Vector2 WalkKernel::tangent(const Vector2 &a, int i, double side, double radius) const {
	const Vector3 &c = circles[i];
	Vector2 toward = Vector2(c.x, c.y) - a;
	double length = std::max(0.001, (double)len(toward));
	Vector2 axis = toward / length;
	double sine = std::min(1.0, steer_radius(c, radius) / length);
	return axis * std::sqrt(std::max(0.0, 1.0 - sine * sine)) + Vector2(-axis.y, axis.x) * (side * sine);
}

/// Unit._bypass_direction for anything but a Voyager.
Vector2 WalkKernel::steer(uint64_t unit, const Vector3 &at, const Vector2 &dir, double d, const Vector3 &target,
		int hit, double radius, double even) {
	Vector2 a(at.x, at.z);
	auto known = bypasses.find(unit);
	bool fresh = known == bypasses.end();
	Bypass &way = fresh ? bypasses[unit] : known->second;
	if (fresh || way.radius != radius || target.distance_to(way.goal) > 1.0 || at.distance_to(way.from) > 1.0 ||
			std::find(way.group.begin(), way.group.end(), hit) == way.group.end()) {
		structure_group(hit, radius, way.group);
		way.radius = radius;
		Vector2 center;
		for (int i : way.group) {
			center += Vector2(circles[i].x, circles[i].y);
		}
		double side = (center / (real_t)way.group.size() - a).cross(dir);
		way.side = side < -0.0001 ? -1.0 : 1.0;
		if (std::abs(side) < 0.0001) {
			way.side = even;
		}
		if (!bypass_clear(way.group, a, dir, way.side, radius) && bypass_clear(way.group, a, dir, -way.side, radius)) {
			way.side *= -1.0;
		}
	}
	way.goal = target;
	way.from = at;
	Vector2 aim = tangent(a, hit, way.side, radius);
	if (way.group.size() > 1) {
		for (int i : way.group) {
			const Vector3 &circle = circles[i];
			Vector2 rel = Vector2(circle.x, circle.y) - a;
			if (rel.dot(aim) > 0.0 && std::abs((double)rel.cross(aim)) < steer_radius(circle, radius) - 0.001) {
				aim = tangent(a, i, way.side, radius);
			}
		}
	} else {
		int other = structure_ahead(a, aim, std::min(d, 1.0), radius, hit);
		if (other >= 0) {
			const Vector3 &c = circles[other];
			Vector2 v = Vector2(c.x, c.y) - a;
			aim = tangent(a, other, v.cross(aim) < 0.0 ? -1.0 : 1.0, radius);
		}
	}
	return aim;
}

/// Unit._walk_step from the point where it knows which spot to walk at.
/// With `side` 0 it hands back when a structure stands in the way.
int WalkKernel::move(Node3D *unit, const Vector3 &p_target, double radius, double max_step, double side) {
	Vector3 target = p_target;
	Vector3 at = unit->get_global_position();
	Vector3 to(target.x - at.x, 0.0, target.z - at.z);
	double d = to.length();
	if (d < 0.001) {
		return STAYED;
	}
	Vector3 dir = to / d;
	int hit = structure_ahead(Vector2(at.x, at.z), Vector2(dir.x, dir.z), d, radius, -1);
	if (hit >= 0) {
		if (side == 0.0) {
			return HAND_BACK;
		}
		Vector2 way = steer(unit->get_instance_id(), at, Vector2(dir.x, dir.z), d, target, hit, radius, side);
		dir = Vector3(way.x, 0.0, way.y);
		target = at + dir * d;
	} else if (!bypasses.empty()) {
		bypasses.erase(unit->get_instance_id());
	}
	double step = std::min(d, max_step);
	Vector3 next = slide(at, at + dir * step, radius);
	if (step > 0.0 && flat_dist(at, next) < step * 0.25) {
		for (double ang : { 0.785, -0.785, 1.571, -1.571 }) {
			Vector3 alt = slide(at, at + dir.rotated(Vector3(0, 1, 0), ang) * step, radius);
			if (flat_dist(at, alt) >= step * 0.5) {
				next = alt;
				break;
			}
		}
	}
	unit->set_global_position(next);
	face(unit, unit->get_global_position(), target);
	return DONE;
}

void WalkKernel::face(Node3D *unit, const Vector3 &at, const Vector3 &p) {
	double dx = (double)p.x - at.x;
	double dz = (double)p.z - at.z;
	if (std::abs(dx) + std::abs(dz) > 0.001) {
		Vector3 turn = unit->get_rotation();
		turn.y = std::atan2(dx, dz);
		// Set even when it is the same: a move leaves the turn to be read back
		// from the basis, and only this rounds it the way GDScript does.
		unit->set_rotation(turn);
	}
}

/// Unit._push_out_of_rocks for anything but a Voyager.
void WalkKernel::settle(Node3D *unit, double radius) {
	Vector3 p = unit->get_global_position();
	Vector3 out = push(p, radius, nullptr, true);
	if (out != p) {
		unit->set_global_position(out);
	}
}

void WalkKernel::set_crowd(const Array &minions, const PackedFloat64Array &minion_radii,
		const Array &voyagers, const PackedFloat64Array &voyager_radii) {
	for (auto &cell : crowd_cells) {
		cell.second.clear(); // Keeps each cell's memory for the next frame.
	}
	if (crowd_cells.size() > 4096) {
		crowd_cells.clear();
	}
	dropped.clear();
	for (int i = 0; i < minions.size(); i++) {
		Node3D *u = Object::cast_to<Node3D>(minions[i]);
		if (u) {
			Vector3 p = u->get_global_position();
			crowd_cells[cell_key(floori(p.x / SPREAD_CELL), floori(p.z / SPREAD_CELL))].push_back({ u->get_instance_id(), minion_radii[i] });
		}
	}
	crowd_voyagers.clear();
	for (int i = 0; i < voyagers.size(); i++) {
		Node3D *u = Object::cast_to<Node3D>(voyagers[i]);
		if (u) {
			crowd_voyagers.push_back({ u->get_instance_id(), voyager_radii[i] });
		}
	}
}

/// A minion died: it stops bumping anyone at once, not next frame.
void WalkKernel::crowd_drop(Node3D *unit) {
	if (unit) {
		dropped.push_back(unit->get_instance_id());
		bypasses.erase(unit->get_instance_id());
	}
}

bool WalkKernel::is_dropped(uint64_t id) const {
	return std::find(dropped.begin(), dropped.end(), id) != dropped.end();
}

Array WalkKernel::crowd_near(Node3D *unit, double radius) {
	Array out;
	uint64_t me = unit->get_instance_id();
	Vector3 p = unit->get_global_position();
	int cx = floori(p.x / SPREAD_CELL), cz = floori(p.z / SPREAD_CELL);
	for (int gx = cx - 1; gx <= cx + 1; gx++) {
		for (int gz = cz - 1; gz <= cz + 1; gz++) {
			auto cell = crowd_cells.find(cell_key(gx, gz));
			if (cell == crowd_cells.end()) {
				continue;
			}
			for (const Body &o : cell->second) {
				if (o.id == me) {
					continue;
				}
				Node3D *other = Object::cast_to<Node3D>(ObjectDB::get_instance(o.id));
				if (other && flat_dist(p, other->get_global_position()) < (radius + o.radius) * SPREAD_FILL) {
					out.push_back(other);
				}
			}
		}
	}
	return out;
}

/// Every bucketed minion no farther than `reach` from `p` along either axis.
Array WalkKernel::crowd_within(const Vector3 &p, double reach) const {
	Array out;
	for (const auto &cell : crowd_cells) {
		for (const Body &o : cell.second) {
			Node3D *other = Object::cast_to<Node3D>(ObjectDB::get_instance(o.id));
			if (!other) {
				continue;
			}
			Vector3 at = other->get_global_position();
			if (std::abs((double)at.x - p.x) <= reach && std::abs((double)at.z - p.z) <= reach) {
				out.push_back(other);
			}
		}
	}
	return out;
}

/// Minion._collide_with_units. Hands back (with crowd_push() so far) when a
/// Voyager is close enough to touch or two minions stand on one spot.
int WalkKernel::crowd(Node3D *unit, double radius, double delta) {
	uint64_t me = unit->get_instance_id();
	Vector3 p = unit->get_global_position();
	int cx = floori(p.x / SPREAD_CELL), cz = floori(p.z / SPREAD_CELL);
	Vector2 push_by;
	pushed = Vector2();
	for (int gx = cx - 1; gx <= cx + 1; gx++) {
		for (int gz = cz - 1; gz <= cz + 1; gz++) {
			auto cell = crowd_cells.find(cell_key(gx, gz));
			if (cell == crowd_cells.end()) {
				continue;
			}
			for (const Body &o : cell->second) {
				if (o.id == me || (!dropped.empty() && is_dropped(o.id))) {
					continue;
				}
				Node3D *other = Object::cast_to<Node3D>(ObjectDB::get_instance(o.id));
				if (!other) {
					continue;
				}
				Vector3 op = other->get_global_position();
				Vector2 d(p.x - op.x, p.z - op.z);
				double want = (radius + o.radius) * SPREAD_FILL;
				double dl = len(d);
				if (dl >= want) {
					continue;
				}
				if (dl <= 0.001) {
					pushed = Vector2(INFINITY, INFINITY); // GDScript works out the whole push.
					return HAND_BACK;
				}
				push_by += d / dl * (want - dl) * 0.5;
			}
		}
	}
	for (const Body &o : crowd_voyagers) {
		Node3D *other = Object::cast_to<Node3D>(ObjectDB::get_instance(o.id));
		if (other && flat_dist(p, other->get_global_position()) < (radius + o.radius) * SPREAD_FILL) {
			pushed = push_by;
			return HAND_BACK;
		}
	}
	if (push_by == Vector2() || delta <= 0.0) {
		return DONE;
	}
	push_by *= std::min(1.0, SPREAD_RATE * delta);
	double cap = SPREAD_MAX_SPEED * delta;
	if (len(push_by) > cap) {
		push_by = push_by.normalized() * cap;
	}
	unit->set_global_position(slide(p, Vector3(p.x + push_by.x, p.y, p.z + push_by.y), radius));
	return DONE;
}
