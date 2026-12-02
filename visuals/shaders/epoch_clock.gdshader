shader_type spatial;
// Epoch's clock face, drawn on one QuadMesh (visuals/epoch_clock.gd and
// visuals/epoch_fx.gd): a dark glass face, a brass rim, twelve cyan tick
// marks, an ivory hand (and an optional shorter hour hand), and up to four
// chime pips outside the rim at twelve, three, six and nine. `billboard`
// turns it to face the camera (the clock over a target, Midnight's halo);
// off, it lies on the ground (Wind Up's dial, on a quad turned flat).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tick_color : source_color = vec4(0.30, 0.95, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.85, 0.68, 0.32, 1.0);
uniform vec4 hand_color : source_color = vec4(0.96, 0.92, 0.82, 1.0);
uniform vec4 face_color : source_color = vec4(0.04, 0.07, 0.11, 1.0);
// Hand angles in radians, clockwise from twelve.
uniform float hand_angle = 0.0;
uniform float hand2_angle = 0.0;
// 0 hides the hour hand.
uniform float hand2 = 0.0;
// Chime pips lit (0 to 4); `pop` brightens the newest one.
uniform float chimes = 1.0;
uniform float pop = 0.0;
// 0 to 1: the whole face lights up (the last second, a strike, Midnight).
uniform float flash = 0.0;
// Face opacity (0 draws only the lines, for the ground dial).
uniform float face_alpha = 0.6;
// Ticks skipped from drawing: -1 for none (Leap Second's missing tick).
uniform float skip_tick = -1.0;
uniform float alpha = 1.0;
uniform bool billboard = true;

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	}
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - (a + ab * t));
}

float line(float d, float w) {
	return 1.0 - smoothstep(w * 0.55, w, d);
}

void fragment() {
	// p: -1..1, y up, so angles read like a clock face.
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float r = length(p);
	// Clockwise angle from twelve.
	float ang = atan(p.x, p.y);
	if (ang < 0.0) ang += 6.2831853;

	vec3 col = face_color.rgb;
	float a = step(r, 0.78) * face_alpha;
	// Soft glass gradient so the face reads as a disc, not a hole.
	col += tick_color.rgb * 0.12 * (1.0 - r);

	// Brass rim.
	float rim = line(abs(r - 0.81), 0.06);
	col = mix(col, rim_color.rgb * 1.5, rim);
	a = max(a, rim);

	// Twelve ticks; the quarters longer and thicker.
	float sector = 0.5235988;
	float k = floor(ang / sector + 0.5);
	float da = ang - k * sector;
	vec2 tp = vec2(sin(da), cos(da)) * r;
	bool quarter = mod(k, 3.0) < 0.5;
	float inner = quarter ? 0.56 : 0.64;
	float tw = quarter ? 0.055 : 0.035;
	float tick = line(abs(tp.x), tw) * step(inner, tp.y) * step(tp.y, 0.74);
	if (abs(mod(k, 12.0) - skip_tick) < 0.5) tick = 0.0;
	col = mix(col, tick_color.rgb * 1.8, tick);
	a = max(a, tick);

	// Chime pips: diamonds just outside the rim at 12, 3, 6 and 9.
	float qk = floor(ang / 1.5707963 + 0.5);
	float qa = ang - qk * 1.5707963;
	vec2 qp = vec2(sin(qa), cos(qa)) * r;
	float dia = abs(qp.x) + abs(qp.y - 0.92);
	float pip_shape = line(dia, 0.09);
	float pip_edge = line(abs(dia - 0.075), 0.03);
	float idx = mod(qk, 4.0);
	float lit = step(idx + 0.5, chimes);
	float newest = step(abs(idx - (chimes - 1.0)), 0.5) * pop;
	vec3 pip_col = mix(rim_color.rgb * 1.6, vec3(1.0), 0.35 + 0.65 * newest);
	col = mix(col, pip_col, pip_shape * lit);
	col = mix(col, rim_color.rgb, pip_edge * (1.0 - lit) * 0.7);
	a = max(a, max(pip_shape * lit, pip_edge * (1.0 - lit) * 0.6));

	// Hands from the hub, each with a short tail.
	vec2 hd = vec2(sin(hand_angle), cos(hand_angle));
	float hand = line(seg(p, -hd * 0.14, hd * 0.66), 0.05);
	vec2 hd2 = vec2(sin(hand2_angle), cos(hand2_angle));
	float hour = line(seg(p, -hd2 * 0.08, hd2 * 0.44), 0.075) * hand2;
	float hands = max(hand, hour);
	col = mix(col, hand_color.rgb * 1.6, hands);
	a = max(a, hands);
	// Hub.
	float hub = line(r, 0.09);
	col = mix(col, tick_color.rgb * 2.0, hub);
	a = max(a, hub);

	// Flash: the face lights up cyan-white.
	col += mix(tick_color.rgb, vec3(1.0), 0.5) * flash * step(r, 0.8) * 0.9;
	a = max(a, flash * 0.8 * step(r, 0.8));
	// A soft outer glow so it reads over busy ground.
	float glow = exp(-max(r - 0.8, 0.0) * 14.0) * step(0.8, r) * 0.35;
	col = mix(col, tick_color.rgb, glow * (1.0 - a));
	a = max(a, glow);

	ALBEDO = col;
	ALPHA = clamp(a * alpha, 0.0, 1.0);
}
