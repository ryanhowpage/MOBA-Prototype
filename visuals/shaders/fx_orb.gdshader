shader_type spatial;
// Bodies in the sky for ability effects (visuals/orb_fx.gd): a boiling sun, a
// crescent moon, and an eclipse with its corona. One quad per body in a
// MultiMesh, turned to the camera and painted as a ball with soft light
// streaming off it. The instance's scale is the ball's radius;
// INSTANCE_CUSTOM is (delay, life, seed, tilt in radians).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

// 0 sun, 1 crescent moon, 2 eclipse.
uniform int kind = 0;
uniform vec4 deep : source_color = vec4(0.90, 0.50, 0.05, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.80, 0.25, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.97, 0.86, 1.0);
uniform float age = 0.0;
// Size when it starts and when it ends, as a share of its full size.
uniform vec2 swell = vec2(1.0, 1.0);
// Seconds it takes to light up and to go out.
uniform float dawn = 0.18;
uniform float dusk = 0.25;
uniform float power = 1.0;
// How far its light reaches, in ball radii. The quad is this big.
uniform float reach = 2.6;
// How fast the surface and the streamers move.
uniform float boil = 1.0;

varying float seed;
varying float tilt;
varying float shown;
varying float height;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)));
	i.z += 1.0;
	vec4 up = vec4(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)));
	vec4 m = mix(low, up, f.z);
	vec2 n = mix(m.xz, m.yw, f.x);
	return mix(n.x, n.y, f.y);
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	float u = clamp(t / life, 0.0, 1.0);
	seed = INSTANCE_CUSTOM.z;
	tilt = INSTANCE_CUSTOM.w;
	float lit = smoothstep(0.0, max(min(dawn, life * 0.4), 0.01), t);
	shown = lit * (1.0 - smoothstep(life - max(min(dusk, life * 0.5), 0.01), life, t)) * step(0.0, t);
	float size = length(MODEL_MATRIX[1].xyz) * mix(swell.x, swell.y, 1.0 - (1.0 - u) * (1.0 - u)) * (0.35 + 0.65 * lit);
	vec3 at = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * 2.0 * reach * size * step(0.001, shown);
	height = at.y;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0 * reach;
	float r = length(p);
	if (r >= reach || shown <= 0.0) {
		discard;
	}
	float t = TIME * boil;
	vec2 way = p / max(r, 0.001);
	// Which way the light leans: a crescent's horns, an eclipse's last bead.
	vec2 side = vec2(cos(tilt), sin(tilt));
	float inside = 1.0 - smoothstep(0.96, 1.02, r);
	float out_ = max(r - 1.0, 0.0) / (reach - 1.0);
	// Streamers: long uneven rays that drift outward.
	float ray = 0.6 * noise(vec3(way * 2.6 + seed * 9.0, r * 0.7 - t * 0.7)) + 0.4 * noise(vec3(way * 6.5 - seed * 5.0, r * 1.1 - t * 1.3));
	float halo = pow(max(1.0 - out_, 0.00001), 3.2);
	vec3 col;
	float a;
	if (kind == 1) {
		// The moon: a lit crescent, the rest of the disc barely there.
		float bite = length(p - side * -0.46);
		float lit = inside * smoothstep(0.80, 1.02, bite);
		vec3 n = vec3(p, sqrt(max(1.0 - r * r, 0.0)));
		float sea = noise(n * 3.1 + seed * 11.0) * 0.6 + noise(n * 7.0) * 0.4;
		vec3 face = mix(mid.rgb * 1.25, hot.rgb * 2.1, smoothstep(0.25, 0.65, sea) * 0.7 + 0.3 * smoothstep(0.7, 1.0, r));
		float shade = inside * (1.0 - lit) * 0.5;
		float lean = 0.45 + 0.55 * smoothstep(-0.6, 0.9, dot(way, side));
		float glow = (1.0 - inside) * halo * lean * (0.55 + 0.35 * ray);
		col = face * lit + deep.rgb * 0.55 * shade + mix(deep.rgb, mid.rgb, halo) * 1.3 * glow;
		a = clamp(lit + shade + glow * 0.55, 0.0, 1.0);
	} else if (kind == 2) {
		// The eclipse: a black disc, a burning rim, and the corona behind it.
		float rim = exp(-pow(max(abs(r - 1.02) * 11.0, 0.00001), 1.4));
		float bead = exp(-dot(p - side * 1.02, p - side * 1.02) * 16.0);
		float stream = (1.0 - inside) * max(1.0 - out_, 0.0) * max(1.0 - out_, 0.0) * smoothstep(0.20, 0.85, ray + 0.25 * halo) * 1.15;
		float glow = (1.0 - inside) * halo * 0.65;
		vec3 night = vec3(0.012, 0.006, 0.022) + deep.rgb * 0.05 * smoothstep(0.55, 1.0, r);
		float fire = clamp(stream + glow, 0.0, 1.2);
		col = night * inside * (1.0 - rim) + mix(deep.rgb, mid.rgb * 1.35, smoothstep(0.05, 0.75, fire)) * fire
				+ mix(mid.rgb * 1.6, hot.rgb * 2.6, rim) * rim + hot.rgb * 3.0 * bead;
		a = clamp(inside + fire * 0.75 + rim + bead, 0.0, 1.0);
	} else {
		// The sun: granules boiling over a ball, dimmer at the limb.
		float z = sqrt(max(1.0 - r * r, 0.0));
		vec3 n = vec3(p, z);
		float turn = t * 0.35 + seed * 6.0;
		n = vec3(n.x * cos(turn) + n.z * sin(turn), n.y, n.z * cos(turn) - n.x * sin(turn));
		float grain = 0.55 * noise(n * 3.4 + vec3(0.0, t * 0.5, seed * 7.0)) + 0.45 * noise(n * 8.0 - vec3(t * 0.8, 0.0, 0.0));
		float heat = clamp(0.30 + 0.75 * z + (grain - 0.5) * 0.9, 0.0, 1.0);
		vec3 face = mix(deep.rgb * 1.15, mid.rgb * 1.6, smoothstep(0.05, 0.45, heat));
		face = mix(face, hot.rgb * 2.4, smoothstep(0.42, 0.95, heat));
		float lick = (1.0 - inside) * pow(max(1.0 - out_, 0.00001), 2.2) * smoothstep(0.25, 0.95, ray + 0.55 * halo) * 1.1;
		float glow = (1.0 - inside) * halo * 0.75;
		float fire = clamp(lick + glow, 0.0, 1.2);
		col = face * inside + mix(deep.rgb, mid.rgb * 1.5, smoothstep(0.1, 0.8, fire)) * fire;
		a = clamp(inside + fire * 0.6, 0.0, 1.0);
	}
	// Its light melts into the deck instead of being cut by it.
	float keep = shown * power * mix(smoothstep(0.0, 0.35, height), 1.0, inside);
	ALBEDO = col * keep;
	ALPHA = clamp(a * keep, 0.0, 1.0);
}
