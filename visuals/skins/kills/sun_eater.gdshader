shader_type canvas_item;
// Sun Eater's kill effect: a total eclipse closes over the edges of the
// screen, a bright ring of sun round it.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

void fragment() {
	COLOR = vec4(0.0);
}
