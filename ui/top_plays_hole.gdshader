shader_type canvas_item;
// Leaves out one part of the window (ui/top_plays_view.gd): left, top, right
// and bottom, as shares of it.
uniform vec4 hole = vec4(0.0);

void fragment() {
	if (SCREEN_UV.x > hole.x && SCREEN_UV.x < hole.z && SCREEN_UV.y > hole.y && SCREEN_UV.y < hole.w) {
		discard;
	}
}
