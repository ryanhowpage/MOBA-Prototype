class_name MapPaint
extends RefCounted
## Painted ground and wall surfaces for every map: worn plating, roadway,
## broken slabs, rubble, growth and bare rock (art/map/surfaces.png, painted
## by tools/map_look/bake_surfaces.py). One stack of six seamless tiles, 8 MB
## of video memory in all.
##
## In a shader: paste with code.replace("#SURF", MapPaint.GLSL), give the
## material the pictures with MapPaint.dress(material), then per surface
##   vec4 s = surf(SURF_PLATE, p, 6.0, id, dFdx(p), dFdy(p));
##   lay(col, tilt, s, how_much, second_color, how_much_of_it);
## `id` (any number per plate) turns and shifts the tile, so no two plates
## show the same scratches and the tile never visibly repeats.
##
## Every tile averages the map's own color, so the value ladder in MapLook
## holds: paint adds detail, never a brighter or darker floor.

const SURFACES := preload("res://art/map/surfaces.png")

const GLSL := """
uniform sampler2DArray surfaces : filter_linear_mipmap, repeat_enable, hint_default_white;
// Settings > Map Detail: 0 leaves every surface plain.
global uniform float map_detail;
const float SURF_PLATE = 0.0;
const float SURF_ROAD = 1.0;
const float SURF_BROKEN = 2.0;
const float SURF_RUBBLE = 3.0;
const float SURF_GROWTH = 4.0;
const float SURF_ROCK = 5.0;
// xy: tilt along p's axes, z: painted tone (0.5 neutral), w: second color.
// `size` is the tile's width in meters; quarter turns come from `id`.
vec4 surf_turned(float layer, vec2 p, float size, vec2 shift, vec2 cs, vec2 dx, vec2 dy) {
	if (map_detail < 0.5) {
		return vec4(0.0, 0.0, 0.5, 0.0);
	}
	mat2 r = mat2(vec2(cs.x, cs.y), vec2(-cs.y, cs.x));
	vec4 s = textureGrad(surfaces, vec3(r * p / size + shift, layer), r * dx / size, r * dy / size);
	return vec4(transpose(r) * (s.xy * 2.0 - 1.0), s.z, s.w);
}
vec4 surf(float layer, vec2 p, float size, float id, vec2 dx, vec2 dy) {
	float q = floor(fract(id * 7.13) * 4.0);
	vec2 cs = q < 1.0 ? vec2(1.0, 0.0) : (q < 2.0 ? vec2(0.0, 1.0) : (q < 3.0 ? vec2(-1.0, 0.0) : vec2(0.0, -1.0)));
	return surf_turned(layer, p, size, fract(vec2(id * 3.71, id * 9.17)), cs, dx, dy);
}
// surf() for a surface with a direction (the lanes): only half turns.
vec4 surf_along(float layer, vec2 p, float size, float id, vec2 dx, vec2 dy) {
	return surf_turned(layer, p, size, fract(vec2(id * 3.71, id * 9.17)), vec2(fract(id * 7.13) < 0.5 ? 1.0 : -1.0, 0.0), dx, dy);
}
// Dark strokes lean cool and light ones warm, as a painter would mix them.
vec3 surf_tone(vec3 col, float tone) {
	float t = tone * 2.0;
	return col * t * mix(vec3(0.94, 0.97, 1.1), vec3(1.05, 1.01, 0.95), clamp(tone, 0.0, 1.0));
}
void lay(inout vec3 col, inout vec2 tilt, vec4 s, float m, vec3 second, float cover) {
	col = mix(col, surf_tone(mix(col, second, s.w * cover), s.z), m);
	tilt += s.xy * m;
}
"""


## Nodes in this group are props: Settings > Map Detail hides them.
const PROPS := "map_props"


static func props(root: Node3D) -> void:
	root.add_to_group(PROPS)
	root.visible = Display.map_detail


static func show_detail(on: bool) -> void:
	RenderingServer.global_shader_parameter_set("map_detail", 1.0 if on else 0.0)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.set_group(PROPS, "visible", on)


static func dress(m: ShaderMaterial) -> void:
	m.set_shader_parameter("surfaces", SURFACES)
