// A road round the edge of the screen for the Engines kill effects: how far
// `p` (spot()) is outside its middle line, and where along it that is, once
// round from the middle of the bottom (0 to 1). `lie` is how far in from the
// edge of the screen the line runs.
vec2 ring_road(vec2 p, float lie, float corner) {
	vec2 b = vec2(aspect, 1.0) - lie;
	vec2 q = abs(p) - b + corner;
	float off = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
	float bottom = b.x - corner;
	float bend = 1.5708 * corner;
	float side = 2.0 * (b.y - corner);
	float whole = 2.0 * bottom + 2.0 * bend + side;
	float x = abs(p.x);
	float s;
	if (x <= bottom && abs(p.y) > b.y - corner) {
		s = p.y > 0.0 ? x : whole - x;
	} else if (abs(p.y) <= b.y - corner) {
		s = bottom + bend + (b.y - corner - p.y);
	} else {
		float a = atan(max(q.x, 0.0), max(q.y, 0.0001)) * corner;
		s = p.y > 0.0 ? bottom + a : whole - bottom - a;
	}
	float half_way = 0.5 * s / whole;
	return vec2(off, p.x >= 0.0 ? half_way : 1.0 - half_way);
}

float ring_length(float lie, float corner) {
	vec2 b = vec2(aspect, 1.0) - lie;
	return 4.0 * (b.x + b.y) - (8.0 - 6.2832) * corner;
}
