#include "wall_kernel.h"

#include <algorithm>
#include <cstdlib>

using namespace godot;
using relay::closest_on_segment;
using relay::floori;
using relay::len;
using relay::ShapeGrid;

void WallKernel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "segments", "half", "blocks", "nodes", "dist"), &WallKernel::setup);
	ClassDB::bind_method(D_METHOD("push_out", "p", "radius", "from"), &WallKernel::push_out);
	ClassDB::bind_method(D_METHOD("crosses", "a", "b", "radius"), &WallKernel::crosses);
	ClassDB::bind_method(D_METHOD("aim", "from", "to", "radius"), &WallKernel::aim);
	ClassDB::bind_method(D_METHOD("block_at", "q"), &WallKernel::block_at);
}

static Rect2 poly_box(const std::vector<Vector2> &poly) {
	Rect2 r(poly[0], Vector2());
	for (const Vector2 &v : poly) {
		r = r.expand(v);
	}
	return r;
}

void WallKernel::setup(const PackedVector4Array &p_segments, double p_half, const Array &p_blocks,
		const PackedVector2Array &p_nodes, const PackedFloat32Array &p_dist) {
	half = p_half;
	segs.clear();
	all.clear();
	std::vector<Rect2> boxes;
	for (int k = 0; k < p_segments.size(); k++) {
		Vector4 s = p_segments[k];
		Seg g;
		g.a = Vector2(s.x, s.y);
		g.b = Vector2(s.z, s.w);
		g.box[0] = (float)((double)std::min(s.x, s.z) - half);
		g.box[1] = (float)((double)std::min(s.y, s.w) - half);
		g.box[2] = (float)((double)std::max(s.x, s.z) + half);
		g.box[3] = (float)((double)std::max(s.y, s.w) + half);
		segs.push_back(g);
		all.push_back(k);
		double r = half + GRID_REACH + 0.01;
		boxes.push_back(Rect2(std::min(s.x, s.z) - r, std::min(s.y, s.w) - r,
				std::abs((double)s.z - s.x) + r * 2.0, std::abs((double)s.w - s.y) + r * 2.0));
	}
	grid.build(boxes);
	seen.assign(segs.size(), 0);
	query = 0;
	blocker = -1;
	blocks.clear();
	block_boxes.clear();
	for (int i = 0; i < p_blocks.size(); i++) {
		PackedVector2Array poly = p_blocks[i];
		std::vector<Vector2> pts(poly.ptr(), poly.ptr() + poly.size());
		block_boxes.push_back(poly_box(pts));
		blocks.push_back(pts);
	}
	nodes.assign(p_nodes.ptr(), p_nodes.ptr() + p_nodes.size());
	dist.assign(p_dist.ptr(), p_dist.ptr() + p_dist.size());
	node_ids.clear();
	std::vector<Rect2> near;
	for (int i = 0; i < (int)nodes.size(); i++) {
		node_ids.push_back(i);
		near.push_back(Rect2(nodes[i], Vector2()).grow(ShapeGrid::CELL * 3.0));
	}
	near_nodes.build(near);
	to_goal.assign(nodes.size(), 0.0f);
}

int WallKernel::block_at(const Vector2 &q) const {
	for (int i = 0; i < (int)blocks.size(); i++) {
		if (block_boxes[i].has_point(q) && relay::point_in_polygon(q, blocks[i])) {
			return i;
		}
	}
	return -1;
}

int WallKernel::first_inside(const Vector2 &q, double rr, double radius) const {
	if (radius > GRID_REACH) {
		return 0;
	}
	for (int i : grid.at(q)) {
		const Seg &s = segs[i];
		if (len(q - closest_on_segment(q, s.a, s.b)) < rr) {
			return i;
		}
	}
	return (int)segs.size();
}

bool WallKernel::disk_clear(const Vector2 &q, double radius) const {
	return radius <= GRID_REACH && block_at(q) < 0 && first_inside(q, half + radius, radius) == (int)segs.size();
}

Vector2 WallKernel::out_of_block(const Vector2 &q, int block, double rr, const Vector3 *from) const {
	const std::vector<Vector2> &poly = blocks[block];
	int n = (int)poly.size();
	if (from) {
		Vector2 origin(from->x, from->z);
		bool found = false;
		Vector2 entry;
		for (int i = 0; i < n; i++) {
			Vector2 hit;
			if (relay::segments_cross(origin, q, poly[i], poly[(i + 1) % n], &hit) &&
					(!found || origin.distance_squared_to(hit) < origin.distance_squared_to(entry))) {
				entry = hit;
				found = true;
			}
		}
		if (found) {
			return entry + (origin - entry).normalized() * (rr + 0.01);
		}
	}
	Vector2 best = q;
	double best_d = INFINITY;
	for (int i = 0; i < n; i++) {
		Vector2 c = closest_on_segment(q, poly[i], poly[(i + 1) % n]);
		double d = q.distance_to(c);
		if (d < best_d) {
			best_d = d;
			best = c;
		}
	}
	Vector2 out = best - q;
	if (len(out) < 0.001) {
		out = best - block_boxes[block].get_center();
	}
	return best + out.normalized() * (rr + 0.01);
}

Vector3 WallKernel::push(const Vector3 &p, double radius, const Vector3 *from) const {
	Vector2 q(p.x, p.z);
	double rr = half + radius;
	int bi = block_at(q);
	if (bi >= 0) {
		q = out_of_block(q, bi, rr, from);
	}
	for (int i = first_inside(q, rr, radius); i < (int)segs.size(); i++) {
		const Vector2 &a = segs[i].a;
		const Vector2 &b = segs[i].b;
		Vector2 c = closest_on_segment(q, a, b);
		Vector2 d = q - c;
		double dl = len(d);
		if (dl >= rr) {
			continue;
		}
		Vector2 n;
		if (from && relay::segments_cross(Vector2(from->x, from->z), q, a, b, nullptr)) {
			n = (b - a).orthogonal().normalized();
			if (n.dot(Vector2(from->x, from->z) - c) < 0.0f) {
				n = -n;
			}
		} else if (dl > 0.001) {
			n = d / dl;
		} else {
			n = (b - a).orthogonal().normalized();
			if (from && n.dot(Vector2(from->x, from->z) - c) < 0.0f) {
				n = -n;
			}
		}
		q = c + n * rr;
	}
	return Vector3(q.x, p.y, q.y);
}

Vector3 WallKernel::push_out(const Vector3 &p, double radius, const Variant &from) const {
	if (from.get_type() == Variant::VECTOR3) {
		Vector3 f = from;
		return push(p, radius, &f);
	}
	return push(p, radius, nullptr);
}

bool WallKernel::crosses(const Vector2 &a, const Vector2 &b, double radius) {
	const double CELL = ShapeGrid::CELL;
	int x = floori(a.x / CELL);
	int y = floori(a.y / CELL);
	double dx = (double)b.x - a.x;
	double dy = (double)b.y - a.y;
	int sx = dx > 0.0 ? 1 : -1;
	int sy = dy > 0.0 ? 1 : -1;
	double tx = dx != 0.0 ? ((x + (sx > 0 ? 1 : 0)) * CELL - a.x) / dx : INFINITY;
	double ty = dy != 0.0 ? ((y + (sy > 0 ? 1 : 0)) * CELL - a.y) / dy : INFINITY;
	double step_x = dx != 0.0 ? CELL / std::abs(dx) : INFINITY;
	double step_y = dy != 0.0 ? CELL / std::abs(dy) : INFINITY;
	int count = 1 + std::abs(floori(b.x / CELL) - x) + std::abs(floori(b.y / CELL) - y);
	bool scan = radius > GRID_REACH || count > (int)segs.size();
	double grow = std::max(0.0, radius + half);
	double lo_x = std::min(a.x, b.x) - grow;
	double lo_y = std::min(a.y, b.y) - grow;
	double hi_x = std::max(a.x, b.x) + grow;
	double hi_y = std::max(a.y, b.y) + grow;
	query++;
	for (int cell = 0; cell < (scan ? 1 : count); cell++) {
		for (int k : (scan ? all : grid.at(x, y))) {
			if (seen[k] == query) {
				continue;
			}
			seen[k] = query;
			const Seg &s = segs[k];
			if (s.box[0] > hi_x || s.box[2] < lo_x || s.box[1] > hi_y || s.box[3] < lo_y) {
				continue;
			}
			if (radius >= 0.0) {
				if (relay::segment_gap(a, b, s.a, s.b) < half + radius - 0.001) {
					blocker = k;
					return true;
				}
				continue;
			}
			Vector2 u = (s.b - s.a).normalized() * half;
			if (relay::segments_cross(a, b, s.a - u, s.b + u, nullptr)) {
				blocker = k;
				return true;
			}
		}
		if (tx < ty) {
			tx += step_x;
			x += sx;
		} else {
			ty += step_y;
			y += sy;
		}
	}
	return false;
}

bool WallKernel::blocked(const Vector2 &a, const Vector2 &b, double radius) {
	if (blocker >= 0 && radius >= 0.0) {
		const Seg &s = segs[blocker];
		if (relay::segment_gap(a, b, s.a, s.b) < half + radius - 0.001) {
			return true;
		}
	}
	return crosses(a, b, radius);
}

double WallKernel::route_ceiling(const Vector2 &a, const Vector2 &b, double radius) {
	int first = -1, last = -1;
	double start = INFINITY, goal = INFINITY;
	const std::vector<int> &starts = near_nodes.at(a);
	const std::vector<int> &ends = near_nodes.at(b);
	for (int i : (starts.empty() ? node_ids : starts)) {
		double d = a.distance_to(nodes[i]);
		if (d < start && d > WAYPOINT_REACHED && !blocked(a, nodes[i], radius)) {
			first = i;
			start = d;
		}
	}
	for (int i : (ends.empty() ? node_ids : ends)) {
		double d = nodes[i].distance_to(b);
		if (d < goal && !blocked(nodes[i], b, radius)) {
			last = i;
			goal = d;
		}
	}
	if (first < 0 || last < 0) {
		return INFINITY;
	}
	return start + dist[(size_t)first * nodes.size() + last] + goal;
}

Vector3 WallKernel::aim(const Vector3 &from, const Vector3 &p_to, double radius) {
	Vector3 to = p_to;
	Vector2 a(from.x, from.z);
	Vector2 b(to.x, to.z);
	int bi = block_at(b);
	if (bi >= 0) {
		b = out_of_block(b, bi, half + 0.6, nullptr);
		to = Vector3(b.x, to.y, b.y);
	}
	if (!crosses(a, b, radius)) {
		return to;
	}
	int n = (int)nodes.size();
	double ceiling = route_ceiling(a, b, radius);
	double limit = ceiling + std::max(ceiling, 1.0) * (n + 8) * 0.000001;
	eligible.clear();
	visible.clear();
	for (int j = 0; j < n; j++) {
		double d = nodes[j].distance_to(b);
		if (d + a.distance_to(nodes[j]) > limit) {
			continue;
		}
		eligible.push_back(j);
		if (!blocked(nodes[j], b, radius)) {
			to_goal[j] = (float)d;
			visible.push_back(j);
		}
	}
	if (visible.empty()) {
		return to;
	}
	double best = INFINITY;
	int best_i = -1;
	for (int i : eligible) {
		double d0 = a.distance_to(nodes[i]);
		if (d0 <= WAYPOINT_REACHED || d0 >= best || d0 > ceiling) {
			continue;
		}
		size_t row = (size_t)i * n;
		for (int j : visible) {
			double total = d0 + dist[row + j] + to_goal[j];
			if (total < best && total <= ceiling) {
				if (best_i != i && blocked(a, nodes[i], radius)) {
					break;
				}
				best = total;
				best_i = i;
			}
		}
	}
	if (best_i < 0) {
		return to;
	}
	return Vector3(nodes[best_i].x, to.y, nodes[best_i].y);
}
