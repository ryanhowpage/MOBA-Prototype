class_name MapLight
extends RefCounted
## Each map's light, worked out ahead of time (art/map/light_<map>.png, made by
## tools/map_look/light_dump.tscn and bake_light.py): corners, wall feet and
## the ground under props are darker, and glowing things (crystals, the river,
## lane edges, bases) tint the floor round them. The game only reads one small
## picture per map, about 1 MB of video memory, so this costs almost nothing
## while playing and stays on at every quality setting.
##
## MapLook.paint() pastes GLSL in with its painted pools, so every surface that
## multiplies by map_paint() has it; light(shader, map) hands over the picture.
## Red, green and blue hold how much light reaches the spot, 0.5 being the
## usual amount. Without a picture nothing changes.

## Meters from the middle to the picture's edge.
const HALF := {"prime": 84.0, "delta": 84.0, "spire": 72.0}

const GLSL := """
uniform sampler2D map_light : filter_linear_mipmap, repeat_disable, hint_default_transparent;
vec3 baked_light(vec2 p) {
	vec4 s = textureLod(map_light, p / HALF_SIZE * 0.5 + 0.5, 0.0);
	return mix(vec3(1.0), s.rgb * 2.0, step(0.5, s.a));
}
"""


static func glsl(map: String) -> String:
	return GLSL.replace("HALF_SIZE", "%.1f" % HALF[map])


static func light(shader: Shader, map: String) -> Shader:
	var path := "res://art/map/light_%s.png" % map
	if Game.presentation and ResourceLoader.exists(path):
		shader.set_default_texture_parameter("map_light", load(path))
	return shader


## Leaves `m` without a map's light: a deck elsewhere that borrows the map's
## shaders (the Practice Range, with The Spire's) has none of its walls or lanes.
static func dark(m: ShaderMaterial) -> void:
	if _none == null:
		_none = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	m.set_shader_parameter("map_light", _none)


static var _none: ImageTexture
