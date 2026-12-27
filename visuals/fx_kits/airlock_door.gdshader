shader_type spatial;
// Outer Door's segments: solid station door, white panels on dark steel, that
// slides up out of the deck, locks, and slides back down. Lit and opaque like
// the models. COLOR.r marks the lamp strip along the top, COLOR.g the frame.
// UV.x runs along the segment and UV.y is the height in meters.
// INSTANCE_CUSTOM is (delay in seconds, how tall it stands, its place in the
// ring from 0 to 1, a made-up number).
render_mode cull_back;
// Marks its pixels like a unit's body (Unit.mark_xray_blocker).
stencil_mode write, 1;

uniform vec4 steel : source_color = vec4(0.16, 0.20, 0.24, 1.0);
uniform vec4 panel : source_color = vec4(0.80, 0.85, 0.88, 1.0);
uniform vec4 lamp : source_color = vec4(0.66, 0.89, 0.96, 1.0);
uniform vec4 alarm : source_color = vec4(1.0, 0.55, 0.12, 1.0);
// The team's own color on the stripes, once `owned` is 1.
uniform vec4 team : source_color = vec4(0.16, 0.20, 0.24, 1.0);
uniform float owned = 0.0;
uniform float full = 1.7;
uniform float age = 0.0;
// Seconds since it began to open, below zero while it is shut.
uniform float opening = -1.0;
// Share of the time left: that many lamps still burn.
uniform float left = 1.0;
// 0 to 1, the alarm's own pulse in the last second.
uniform float warn = 0.0;

varying float place;
varying float lock;

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	place = INSTANCE_CUSTOM.z;
	// Up fast, a hair too far, then down onto its bolts.
	float c = clamp(t / 0.15, 0.0, 1.0) - 1.0;
	float up = 1.0 + 2.2 * c * c * c + 1.2 * c * c;
	lock = exp(-max(t - 0.13, 0.0) * 5.0) * step(0.13, t);
	if (opening >= 0.0) {
		float o = clamp((opening - 0.07 * INSTANCE_CUSTOM.w) / 0.24, 0.0, 1.0);
		up *= 1.0 - o * o;
	}
	VERTEX.y += INSTANCE_CUSTOM.y * up - full - 0.02;
	VERTEX *= t > 0.0 && up > 0.001 ? 1.0 : 0.0;
}

void fragment() {
	// Measured down from the top, so the lower segments show the same head.
	float down = full - UV.y;
	float x = UV.x;
	float rib = step(abs(x - 0.5), 0.022);
	float seam = max(rib, step(abs(down - 0.92), 0.03));
	float frame = max(COLOR.g, max(step(x, 0.06), step(0.94, x)));
	// Slanted steel stripes under the head.
	float band = step(0.24, down) * step(down, 0.42) * (1.0 - COLOR.g);
	float stripe = band * step(0.5, fract(x * 5.0 + down * 2.6));
	vec3 mark = mix(steel.rgb, team.rgb, owned);
	float dark = max(max(frame, seam), stripe);
	ALBEDO = mix(mix(panel.rgb, steel.rgb, dark), mark, stripe * (1.0 - max(frame, seam)));
	ROUGHNESS = mix(0.32, 0.5, dark);
	METALLIC = 0.15 * dark;
	float on = step(place, left);
	// Only the flat of the head: a lamp, not a glowing lid.
	float strip = step(0.99, COLOR.r) * step(0.08, x) * step(x, 0.92);
	frame = max(COLOR.g, frame);
	vec3 shine = mix(lamp.rgb * on, alarm.rgb * (0.25 + 1.2 * warn), step(0.001, warn));
	ALBEDO = mix(ALBEDO, mix(steel.rgb, shine, max(on, step(0.001, warn))), strip);
	// The bolts strike: light runs down the seams as each segment locks.
	EMISSION = shine * strip * 1.5 + lamp.rgb * lock * max(frame, rib) * 1.8 * (1.0 - strip);
	EMISSION += alarm.rgb * warn * 0.10 * smoothstep(0.7, 0.0, down) * (1.0 - strip);
}
