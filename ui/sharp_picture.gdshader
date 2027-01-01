shader_type canvas_item;
// Draws a picture several times smaller than it is without losing detail:
// each screen pixel averages the patch of the picture it covers, weighted to
// keep edges crisp (a Catmull-Rom filter). Plain drawing reads one spot
// instead, which leaves jagged, sparkling edges.
// 8 x 8 smoothed reads cover a picture up to 5 times its size on screen.
// Use it through AbilityIcons.sharp_material().

const int READS = 8;
// How many screen pixels the reads reach to each side.
const float REACH = 1.5;

// A picture of something that is gone: how gray it is, and how bright it stays.
uniform float gray = 0.0;
uniform float bright = 1.0;

varying vec4 tint;

float weight(float x) {
	x = abs(x);
	if (x < 1.0) {
		return 1.0 + x * x * (1.5 * x - 2.5);
	}
	return 2.0 + x * (-4.0 + x * (2.5 - 0.5 * x));
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 across = dFdx(UV);
	vec2 down = dFdy(UV);
	vec4 sum = vec4(0.0);
	float total = 0.0;
	for (int y = 0; y < READS; y++) {
		float v = ((float(y) + 0.5) / float(READS) * 2.0 - 1.0) * REACH;
		for (int x = 0; x < READS; x++) {
			float u = ((float(x) + 0.5) / float(READS) * 2.0 - 1.0) * REACH;
			float w = weight(u) * weight(v);
			sum += w * textureLod(TEXTURE, UV + across * u + down * v, 0.0);
			total += w;
		}
	}
	sum = clamp(sum / total, 0.0, 1.0);
	sum.rgb = mix(sum.rgb, vec3(dot(sum.rgb, vec3(0.2126, 0.7152, 0.0722))), gray) * bright;
	COLOR = tint * sum;
}
