shader_type spatial;
// Petals, leaves and whatever else light shines through: fx_grow.gdshader
// with soft edges, drawn after the solid world so it gets no ink outline.
render_mode cull_disabled, depth_draw_always;

#define SOFT
#include "res://visuals/shaders/fx_grow.gdshaderinc"
