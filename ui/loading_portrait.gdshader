shader_type canvas_item;

void fragment() {
	vec4 portrait = texture(TEXTURE, UV);
	float luminance = dot(portrait.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(vec3(luminance), portrait.rgb, 0.28) * 0.72, portrait.a);
}
