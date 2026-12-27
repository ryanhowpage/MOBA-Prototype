shader_type spatial;
// Living things for ability effects (visuals/grow_fx.gd): petals, leaves,
// vines, bark, mushrooms, shell halves. They sprout out of the deck, can fold
// open or closed around their foot, sway a little, then wilt back into it.
// Lit and opaque like a model, with light shining through thin parts.
// INSTANCE_CUSTOM is (delay, life, seed, how far it ends up folded open in
// radians). The mesh's COLOR.r mixes `low` into `high`; COLOR.g is where the
// veins run, 0 at the midrib and 1 at the rim.
render_mode cull_disabled;

#include "res://visuals/shaders/fx_grow.gdshaderinc"
