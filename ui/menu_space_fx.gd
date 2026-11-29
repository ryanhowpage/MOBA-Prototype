class_name MenuSpaceFX
extends ColorRect
## The title screen's moving space layer, drawn over the key art
## (ui/menu_key_art.gd) and under the menu column: three layers of stars that
## drift slowly at different speeds, faint nebula haze that churns at the
## edges, two relay beacons whose signal rings pulse outward, and on the
## first menu of a launch an intro where the stars fade in and one relay
## ring sweeps out from behind the logo.
##
## Everything moves inside one fragment shader (SHADER) driven by TIME, so it
## costs no CPU per frame, never touches layout and can't shift a button or a
## label. Stars are soft dots positioned with sub-pixel precision, so the
## drift glides instead of stepping a pixel at a time (the jitter fixed in
## MenuKeyArt). The middle of the screen, where the menu sits, is kept nearly
## clear so text stays readable. Presentation only; ignores the mouse.

## Seconds the first-launch intro takes (stars fading in, the logo's ring).
const INTRO := 2.6

const SHADER := """
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec2 px_size = vec2(1920.0, 1080.0);
uniform vec2 ring_origin = vec2(960.0, 300.0);
uniform float intro : hint_range(0.0, 1.0) = 1.0;
uniform vec4 star_color : source_color = vec4(0.91, 0.93, 0.96, 1.0);
uniform vec4 nebula_color : source_color = vec4(0.48, 0.36, 0.76, 1.0);
uniform vec4 relay_color : source_color = vec4(0.31, 0.76, 0.97, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

// One layer of soft stars: one chance per cell, each a small gaussian dot
// kept clear of the cell's edges so it never gets cut off.
float stars(vec2 px, float cell, vec2 drift, float density, float seed) {
	vec2 p = px + drift * TIME;
	vec2 id = floor(p / cell);
	vec2 f = p - id * cell;
	float h = hash21(id + seed);
	if (h > density) {
		return 0.0;
	}
	vec2 at = (vec2(hash21(id + seed + 3.1), hash21(id + seed + 7.7)) * 0.7 + 0.15) * cell;
	float size = mix(0.7, 1.6, hash21(id + seed + 11.3));
	float d = length(f - at);
	float twinkle = 0.75 + 0.25 * sin(TIME * mix(0.6, 1.7, hash21(id + seed + 5.9)) + h * 40.0);
	return exp(-d * d / (size * size)) * twinkle * mix(0.45, 1.0, h / density);
}

// A thin glowing ring of radius r around c (in pixels).
float ring(vec2 px, vec2 c, float r, float width) {
	float d = abs(length(px - c) - r);
	return exp(-d * d / (width * width));
}

// Signal rings that leave a relay beacon every `period` seconds.
float beacon(vec2 px, vec2 c, float period, float offset, float reach) {
	float t = fract((TIME + offset) / period);
	float glow = 0.0;
	for (int k = 0; k < 2; k++) {
		float tk = fract(t + float(k) * 0.5);
		glow += ring(px, c, tk * reach, 1.6 + tk * 3.0) * (1.0 - tk) * (1.0 - tk);
	}
	float d = length(px - c);
	float core = exp(-d * d / 18.0) * (0.7 + 0.3 * sin(TIME * 2.0 + offset));
	float halo = exp(-d / 26.0) * 0.18;
	return glow * 0.5 + core + halo;
}

void fragment() {
	vec2 px = UV * px_size;
	float s = px_size.y / 1080.0;   // Scale with the window so 4K looks the same.
	// Keep the menu column nearly clear: full strength only toward the sides.
	float side = smoothstep(0.16, 0.42, abs(UV.x - 0.5));
	float fade_in = smoothstep(0.0, 0.7, intro);

	float st = stars(px, 64.0 * s, vec2(-2.0, 0.6) * s, 0.30, 1.0) * 0.55
		+ stars(px, 110.0 * s, vec2(-4.5, 1.2) * s, 0.35, 21.0) * 0.8
		+ stars(px, 180.0 * s, vec2(-8.0, 2.0) * s, 0.30, 47.0);
	vec3 col = star_color.rgb * st * mix(0.35, 1.0, side) * fade_in;

	vec2 q = UV * vec2(px_size.x / px_size.y, 1.0) * 2.2;
	float n = fbm(q + vec2(TIME * 0.012, -TIME * 0.007));
	float m = fbm(q * 1.7 - vec2(TIME * 0.009, TIME * 0.011) + n);
	float haze = smoothstep(0.45, 0.85, n * 0.6 + m * 0.6);
	col += mix(nebula_color.rgb, relay_color.rgb, m * 0.5) * haze * 0.10 * side * fade_in;

	float reach = 240.0 * s;
	float b = beacon(px, vec2(0.11, 0.30) * px_size, 4.5, 0.0, reach)
		+ beacon(px, vec2(0.89, 0.68) * px_size, 4.5, 2.25, reach);
	col += relay_color.rgb * b * 0.45 * fade_in;

	// Intro: one ring sweeps out from behind the logo, then it's gone.
	if (intro < 1.0) {
		float r = intro * length(px_size);
		col += relay_color.rgb * ring(px, ring_origin, r, (3.0 + 30.0 * intro) * s) * (1.0 - intro) * 0.9;
	}
	COLOR = vec4(col, 1.0);
}
"""

## The first menu of a launch plays the intro; coming back from a match doesn't.
static var intro_played := false

static var _shader: Shader = null

## The control the intro ring starts behind (the logo).
var ring_from: Control = null


func _ready() -> void:
	name = "SpaceFX"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("star_color", DarkRelay.SIGNAL)
	m.set_shader_parameter("nebula_color", DarkRelay.NEBULA)
	m.set_shader_parameter("relay_color", DarkRelay.UI_LINE)
	material = m
	resized.connect(_layout)
	_layout()
	if intro_played:
		m.set_shader_parameter("intro", 1.0)
	else:
		intro_played = true
		m.set_shader_parameter("intro", 0.0)
		# Wait a frame so the logo has its final place, then aim the ring at it.
		_start_intro.call_deferred()


func _start_intro() -> void:
	_layout()
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: (material as ShaderMaterial).set_shader_parameter("intro", v),
		0.0, 1.0, INTRO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _layout() -> void:
	var m := material as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter("px_size", size)
	var at := size * Vector2(0.5, 0.3)
	if ring_from != null and is_instance_valid(ring_from):
		at = ring_from.get_global_rect().get_center() - get_global_rect().position
	m.set_shader_parameter("ring_origin", at)


## How far the intro has played (1.0 = done or skipped), for tests.
func intro_progress() -> float:
	return float((material as ShaderMaterial).get_shader_parameter("intro"))
