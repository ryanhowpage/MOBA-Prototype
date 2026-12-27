#include "geo.h"

#include <algorithm>
#include <climits>

#include <godot_cpp/core/math.hpp>

namespace relay {

static constexpr float EPS = 0.00001f; // Godot's CMP_EPSILON

static inline float clampf(float v, float lo, float hi) {
	return v < lo ? lo : (v > hi ? hi : v);
}

bool segments_cross(const Vector2 &from_a, const Vector2 &to_a, const Vector2 &from_b, const Vector2 &to_b, Vector2 *hit) {
	Vector2 B = to_a - from_a;
	Vector2 C = from_b - from_a;
	Vector2 D = to_b - from_a;
	float ab_len = B.dot(B);
	if (ab_len <= 0) {
		return false;
	}
	Vector2 Bn = B / ab_len;
	C = Vector2(C.x * Bn.x + C.y * Bn.y, C.y * Bn.x - C.x * Bn.y);
	D = Vector2(D.x * Bn.x + D.y * Bn.y, D.y * Bn.x - D.x * Bn.y);
	if ((C.y < -EPS && D.y < -EPS) || (C.y > EPS && D.y > EPS)) {
		return false;
	}
	if (godot::Math::is_equal_approx(C.y, D.y)) {
		return false;
	}
	float pos = D.x + (C.x - D.x) * D.y / (D.y - C.y);
	if (pos < 0 || pos > 1) {
		return false;
	}
	if (hit) {
		*hit = from_a + B * pos;
	}
	return true;
}

float segment_gap(const Vector2 &p1, const Vector2 &q1, const Vector2 &p2, const Vector2 &q2) {
	Vector2 d1 = q1 - p1;
	Vector2 d2 = q2 - p2;
	Vector2 r = p1 - p2;
	float a = d1.dot(d1);
	float e = d2.dot(d2);
	float f = d2.dot(r);
	float s, t;
	if (a <= EPS && e <= EPS) {
		return p1.distance_to(p2);
	}
	if (a <= EPS) {
		s = 0.0f;
		t = clampf(f / e, 0.0f, 1.0f);
	} else {
		float c = d1.dot(r);
		if (e <= EPS) {
			t = 0.0f;
			s = clampf(-c / a, 0.0f, 1.0f);
		} else {
			float b = d1.dot(d2);
			float denom = a * e - b * b;
			s = denom != 0.0f ? clampf((b * f - c * e) / denom, 0.0f, 1.0f) : 0.0f;
			t = (b * s + f) / e;
			if (t < 0.0f) {
				t = 0.0f;
				s = clampf(-c / a, 0.0f, 1.0f);
			} else if (t > 1.0f) {
				t = 1.0f;
				s = clampf((b - c) / a, 0.0f, 1.0f);
			}
		}
	}
	Vector2 c1 = p1 + d1 * s;
	Vector2 c2 = p2 + d2 * t;
	return c1.distance_to(c2);
}

bool point_in_polygon(const Vector2 &p, const std::vector<Vector2> &poly) {
	int n = (int)poly.size();
	if (n < 3) {
		return false;
	}
	Vector2 away(-1e20, -1e20);
	Vector2 opposite(1e20, 1e20);
	for (const Vector2 &v : poly) {
		away = away.max(v);
		opposite = opposite.min(v);
	}
	away += (away - opposite) * Vector2(1.221313, 1.512312);
	int hits = 0;
	for (int i = 0; i < n; i++) {
		Vector2 at;
		if (segments_cross(poly[i], poly[(i + 1) % n], p, away, &at)) {
			hits++;
			if (at.is_equal_approx(p)) {
				return true;
			}
		}
	}
	return hits & 1;
}

void ShapeGrid::build(const std::vector<Rect2> &boxes) {
	cells.clear();
	w = h = 0;
	if (boxes.empty()) {
		return;
	}
	int x1 = INT_MIN, z1 = INT_MIN;
	x0 = z0 = INT_MAX;
	for (const Rect2 &b : boxes) {
		Vector2 end = b.get_end();
		x0 = std::min(x0, floori(b.position.x / CELL));
		z0 = std::min(z0, floori(b.position.y / CELL));
		x1 = std::max(x1, floori(end.x / CELL));
		z1 = std::max(z1, floori(end.y / CELL));
	}
	w = x1 - x0 + 1;
	h = z1 - z0 + 1;
	cells.resize((size_t)w * h);
	for (int i = 0; i < (int)boxes.size(); i++) {
		const Rect2 &b = boxes[i];
		Vector2 end = b.get_end();
		for (int cx = floori(b.position.x / CELL); cx <= floori(end.x / CELL); cx++) {
			for (int cz = floori(b.position.y / CELL); cz <= floori(end.y / CELL); cz++) {
				cells[(size_t)(cz - z0) * w + (cx - x0)].push_back(i);
			}
		}
	}
}

} // namespace relay
