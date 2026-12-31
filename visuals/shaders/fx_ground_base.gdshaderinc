// The uniforms and helpers every ground decal shares: the plain patterns in
// fx_ground.gdshader and each Voyager's own in visuals/fx_kits/<id>.gdshader.
// Include it right after render_mode, write motif(), then include
// fx_ground_frame.gdshaderinc, which draws the rim, team band and fill.

uniform vec4 color : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.45, 0.2, 1.0);
uniform int pattern = 0;
// Telegraphs fill from the center as `progress` goes from 0 to 1.
uniform float progress = 1.0;
uniform float intensity = 1.0;
uniform float spin = 0.6;
uniform float edge_width = 0.06;
uniform float fade = 1.0;
// Whose zone: an outer band in the caster's team color. `hostile` (1 when
// the caster is not on the viewer's team) makes the band pulse and adds
// inward ticks, so enemy zones read as danger at a glance.
uniform vec4 team_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float hostile = 0.0;
// What the zone does, drawn as the rim's pattern: 0 solid (damage),
// 1 hazard dashes (hard crowd control), 2 dots (slow), 3 a thin line with
// small pluses along it (heals allies).
uniform int rim_style = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float line(float v, float w) {
	return 1.0 - smoothstep(0.0, w, abs(v));
}
