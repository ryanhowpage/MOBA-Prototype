shader_type spatial;
// Every painted and glowing surface of a sculpted Voyager in one draw
// (MergedBody). Does what StandardMaterial3D does for each of them: the numbers
// of each one's material sit in the tables below, and every corner knows its row
// from the alpha of its color, which solid paint doesn't use otherwise.
// Writes stencil 1 like every unit (Unit.mark_xray_blocker).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;

uniform vec4 paint[32] : source_color;
uniform vec4 glow[32] : source_color;
// Metallic, roughness, strength of the glow, 1 when the corner colors count.
uniform vec4 finish[32];
// Picture in `sheets` (-1 none), its repeats a meter, 1 when laid on from three sides.
uniform vec4 picture[32];
uniform sampler2DArray sheets : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying flat int row;
varying vec3 sides;
varying vec3 place;

void vertex() {
	row = int(COLOR.a * 255.0 + 0.5) & 31;
	if (finish[row].w < 0.5) {
		COLOR = vec4(1.0);
	} else if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	}
	sides = vec3(0.0);
	place = vec3(UV, 0.0);
	if (picture[row].z > 0.5) {
		sides = abs(NORMAL);
		sides /= dot(sides, vec3(1.0));
		place = VERTEX * picture[row].y * vec3(1.0, -1.0, 1.0);
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	float sheet = picture[row].x;
	if (sheet >= 0.0) {
		if (picture[row].z > 0.5) {
			c *= texture(sheets, vec3(place.xy, sheet)).rgb * sides.z
					+ texture(sheets, vec3(place.xz, sheet)).rgb * sides.y
					+ texture(sheets, vec3(place.zy * vec2(-1.0, 1.0), sheet)).rgb * sides.x;
		} else {
			c *= texture(sheets, vec3(place.xy, sheet)).rgb;
		}
	}
	ALBEDO = paint[row].rgb * c;
	METALLIC = finish[row].x;
	ROUGHNESS = finish[row].y;
	SPECULAR = 0.5;
	EMISSION = glow[row].rgb * finish[row].z;
}
