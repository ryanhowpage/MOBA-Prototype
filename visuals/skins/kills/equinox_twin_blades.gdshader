shader_type canvas_item;
// Twin Blades' kill effect: a brush paints black ink down the left edge of the
// screen while white light is drawn up the right one, and both dry away.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

void fragment() {
	vec2 p = spot(UV);
	// The two run into each other raggedly where they meet.
	float ink = step(p.x + 0.5 * (noise(vec2(p.x * 5.0, p.y * 40.0)) - 0.5), 0.0);
	// How far along its stroke this pixel is: the ink comes down the left side,
	// the light goes up the right one, both from the middle of an end.
	float from = ink > 0.5 ? 1.0 - UV.y : UV.y;
	float cap = abs(p.x) / aspect;
	float along = abs(p.y) > 1.0 - 0.28 ? (from > 0.5 ? 0.22 * cap : 1.0 - 0.22 * cap) : 0.22 + 0.56 * (1.0 - from);
	float hand = mix(-0.15, 1.15, smoothstep(0.02, 0.42, t));
	float wet = noise(vec2(along * 5.0 + 3.0 * ink, 2.0)) - 0.5;
	float drawn = smoothstep(hand + 0.05, hand - 0.05, along + 0.05 * wet);
	float e = edge(UV);
	// Bristles: streaks that run with the brush, thinner toward the middle.
	vec2 lane = abs(p.y) > 0.72 ? vec2(p.x * 1.2, p.y * 34.0) : vec2(p.y * 1.2, p.x * 34.0);
	float hair = 0.65 * noise(lane) + 0.35 * noise(lane * vec2(2.0, 2.3) + 9.0);
	float dry = smoothstep(0.55, 1.0, t);
	float body = smoothstep(0.30 + 0.4 * dry, 0.62 + 0.4 * dry, e + 0.55 * (hair - 0.5) + 0.12 * wet);
	float spots = smoothstep(0.80, 0.86, noise(p * 15.0 + 4.0)) * smoothstep(0.18, 0.5, e) * (1.0 - dry);
	float stroke = max(body, spots) * drawn;
	vec3 black = mix(vec3(0.02, 0.015, 0.045), vec3(0.17, 0.13, 0.32), smoothstep(0.45, 0.85, hair));
	vec3 white = mix(vec3(0.84, 0.82, 0.90), vec3(1.0, 0.985, 0.94), hair);
	// The tip of each brush.
	float tip = smoothstep(0.10, 0.0, abs(along - hand)) * (1.0 - ink);
	COLOR = vec4(mix(white, black, ink) + 0.10 * tip, frame(stroke * (ink > 0.5 ? 1.5 : 1.0), UV));
}
