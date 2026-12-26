shader_type canvas_item;
// Mother Lode's kill effect: purple crystals grow in from the corners of the
// screen, out of plain gray rock.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.20, 0.06, 0.40);
const vec3 VIOLET = vec3(0.58, 0.24, 0.92);
const vec3 PALE = vec3(0.90, 0.74, 1.0);
const vec3 ROCK = vec3(0.30, 0.295, 0.30);

void fragment() {
	// From the nearest corner, x and y running inward.
	vec2 c = vec2(aspect, 1.0) - abs(spot(UV));
	float corner = sign(UV.x - 0.5) + 2.0 * sign(UV.y - 0.5) + 4.0;
	vec3 col = vec3(0.0);
	float solid = 0.0;
	float glint = 0.0;
	float halo = 0.0;
	for (int i = 0; i < 11; i++) {
		float k = float(i);
		float h = hash(vec2(k, corner));
		float h2 = hash(vec2(k + 40.0, corner));
		// The long ones lie along the edges, the short ones point at the middle.
		float a = mix(0.05, 1.52, (k + 0.5 + 0.7 * (h - 0.5)) / 11.0);
		float flat_ = abs(a - 0.785) / 0.785;
		float late = 0.02 + 0.20 * h2;
		float grown = 1.0 - pow(1.0 - clamp((t - late) / 0.20, 0.0, 1.0), 3.0);
		float long_ = (0.34 + 0.50 * flat_ * flat_ + 0.16 * h) * grown;
		float wide = (0.050 + 0.030 * h2) * (0.4 + 0.6 * grown);
		vec2 way = vec2(cos(a), sin(a));
		vec2 q = vec2(dot(c, way), dot(c, vec2(-way.y, way.x)));
		// A prism with a slanted point.
		float tip = wide * 2.6;
		float half_ = wide * clamp((long_ - q.x - q.y * 0.8) / tip, 0.0, 1.0);
		float in_ = smoothstep(0.0, 0.004, half_ - abs(q.y)) * step(0.0, q.x) * step(0.001, grown);
		halo = max(halo, exp(-max(max(abs(q.y) - half_, q.x - long_), 0.0) * 30.0) * grown);
		if (in_ > 0.0) {
			float face_ = q.y / max(half_, 0.001);
			float shade = face_ < -0.35 ? 0.45 : (face_ < 0.30 ? 1.0 : 0.70);
			vec3 gem = mix(DEEP, VIOLET, shade * (0.45 + 0.55 * clamp(q.x / 0.5, 0.0, 1.0)));
			gem += PALE * (1.0 - smoothstep(0.0, 0.10, abs(face_ + 0.35))) * 0.45;
			gem += PALE * exp(-max(long_ - q.x, 0.0) * 18.0) * 0.35;
			// One slow gleam along each, never a flash.
			float gleam = exp(-pow((q.x - (t - late - 0.1) * 1.3) * 11.0, 2.0));
			gem += PALE * gleam * 0.35;
			col = mix(col, gem, in_);
			solid = max(solid, in_);
			glint = max(glint, gleam);
		}
	}
	// The rock they stand in.
	float rough = noise(c * 16.0 + corner * 7.0) * 0.6 + noise(c * 41.0) * 0.4;
	float stone_ = smoothstep(0.0, 0.01, (0.17 + 0.11 * noise(c * 7.0 + corner * 3.0)) * smoothstep(0.0, 0.12, t) - (c.x + c.y) * 0.72);
	col = mix(col, ROCK * (0.55 + 0.8 * rough), stone_);
	solid = max(solid, stone_);
	float shown = frame(0.85, UV);
	COLOR = vec4(min(col, vec3(1.0)) * solid * min(shown * 1.1, 1.0) + VIOLET * halo * (1.0 - solid) * 0.35 * shown, frame(max(solid, halo * 0.25), UV));
}
