#pragma once
// Plane geometry shared by the kernels. The functions below follow Godot's own
// Geometry2D (core/math/geometry_2d.h) and GDScript's arithmetic step by step:
// vectors are 32-bit floats, plain numbers are doubles. Keep it that way. The
// GDScript fallback must give the same answer to the last bit, or a match on
// the add-on would drift away from one without it.
#include <cmath>
#include <cstdint>
#include <vector>

#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/vector3.hpp>
#include <godot_cpp/variant/vector4.hpp>

namespace relay {

using godot::Rect2;
using godot::Vector2;
using godot::Vector3;
using godot::Vector4;

inline float len(const Vector2 &v) {
	return std::sqrt(v.x * v.x + v.y * v.y);
}

// Kept inside +-LIMIT (and 0 for not-a-number), where a cast to int is defined.
inline int floori(double v) {
	constexpr double LIMIT = 5e8;
	if (!(std::abs(v) <= LIMIT)) {
		return v > 0.0 ? (int)LIMIT : (v < 0.0 ? -(int)LIMIT : 0);
	}
	return (int)std::floor(v);
}

inline double clampd(double v, double lo, double hi) {
	return v < lo ? lo : (v > hi ? hi : v);
}

inline Vector2 closest_on_segment(const Vector2 &p, const Vector2 &a, const Vector2 &b) {
	Vector2 ap = p - a;
	Vector2 n = b - a;
	float l2 = n.length_squared();
	if (l2 < 1e-20f) {
		return a;
	}
	float d = n.dot(ap) / l2;
	if (d <= 0.0f) {
		return a;
	}
	if (d >= 1.0f) {
		return b;
	}
	return a + n * d;
}

bool segments_cross(const Vector2 &from_a, const Vector2 &to_a, const Vector2 &from_b, const Vector2 &to_b, Vector2 *hit);
/// How far apart two segments are, measured between the closest points.
float segment_gap(const Vector2 &p1, const Vector2 &q1, const Vector2 &p2, const Vector2 &q2);
bool point_in_polygon(const Vector2 &p, const std::vector<Vector2> &poly);

/// map/shape_grid.gd: for each 8 m cell, the shapes whose grown box touches it,
/// in ascending order.
class ShapeGrid {
public:
	static constexpr double CELL = 8.0;

	void build(const std::vector<Rect2> &boxes);
	const std::vector<int> &at(int cx, int cz) const {
		int x = cx - x0, z = cz - z0;
		if (x < 0 || z < 0 || x >= w || z >= h) {
			return none;
		}
		return cells[(size_t)z * w + x];
	}
	// The first and last cells that hold anything (last < first when empty).
	int min_x() const { return x0; }
	int max_x() const { return x0 + w - 1; }
	int min_z() const { return z0; }
	int max_z() const { return z0 + h - 1; }
	const std::vector<int> &at(const Vector2 &q) const {
		return at(floori(q.x / CELL), floori(q.y / CELL));
	}

private:
	std::vector<std::vector<int>> cells;
	std::vector<int> none;
	int x0 = 0, z0 = 0, w = 0, h = 0;
};

} // namespace relay
