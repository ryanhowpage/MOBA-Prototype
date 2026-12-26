# Sculpted Voyager meshes (visual overhaul Phase 3, Tier B)

Brand-new Voyager models built as real meshes in Blender, driven by Python,
instead of the stacks of primitive parts the model scripts build. The model
script stays: it still builds its joints and parts and animates them every
frame. At runtime `SculptedBody` (visuals/sculpted_body.gd) loads
`art/voyager_meshes/<id>.res`, stops drawing the parts, and skins the mesh to
the model's nodes, so every walk, attack, cast and death pose plays on the
new mesh unchanged. On top it adds knees (bend as a foot lifts, fold in a
deep crouch) and elbows (relax when the arm hangs). A sculpted mesh wins over
a blended body (tools/blended_bodies).

All 78 Voyagers on DEV have a mesh in `art/voyager_meshes/`.

**Who does it:** Claude threads (Opus 5.6) build the models here and Ryan approves
each one. Astra then animates it in the model script and with
[motion styles](../voyager_motion/README.md), without touching parts, pivots or
rest transforms, because those are what the mesh is fitted to.

## Tools

- Godot 4.7 (headless; xvfb-run plus a Vulkan driver such as lavapipe for renders).
- Blender as a Python module: `pip install bpy` (Python 3.11 wheel, Blender 5.0)
  in its own venv, e.g. `uv venv -p 3.11 bpyenv && uv pip install bpy`.

## Build

    godot --headless --path . res://tools/voyager_meshes/export_rig.tscn -- ids=astronaut,keel out=/tmp/rigs
    bpyenv/bin/python tools/voyager_meshes/build.py /tmp/rigs /tmp/vmesh astronaut keel
    godot --headless --path . res://tools/voyager_meshes/import_mesh.tscn -- in=/tmp/vmesh ids=astronaut,keel
    godot --headless --path . --import

Review renders (old parts vs new mesh, close-ups, back, poses, game camera)
and a real match frame:

    xvfb-run -a godot --path . res://tools/voyager_meshes/stage.tscn -- ids=astronaut,keel out=/tmp/vm_renders
    xvfb-run -a godot --path . res://tools/voyager_meshes/ingame.tscn -- ids=astronaut,keel,chorus out=/tmp/vm_ingame

Then redraw the Voyager's portraits (tools/champion_portraits).

## Modeling a Voyager

`voyagers/<id>.py` defines `build(b)`. `vm.py` is the kit:

- Shapes (bmesh, in a node's local space): `loft` (smooth body through
  soft-square cross sections: torsos, limbs, boots, coats), `rbox`,
  `ellipsoid`, `cylinder`, `torus`, `band` (belts, cuffs), `ribbon` (straps
  and stripes on a surface), `slab` (flat outlines: fins, flukes, peaks),
  `tube` (cables, rails, arcs), `sphere_patch` (visors, beards), `lathe`.
- Bones: `b.bone("torso")` follows a node; `b.leg("leg_l", knee_y, ankle_y)`
  and `b.arm("arm_l", elbow_y)` add the knee and elbow joints.
- Weights: a bone index (rigid), `vm.split(upper, lower, joint_y, width)`
  for limbs, or any `fn(local co) -> {bone: weight}` (Keel's coat skirt
  blends hips and thighs by height and side).
- Roles (materials): `hull`, `trim`, `tint`, `core`, `team`, `paint2`,
  `accent`, `var:<name>` (a material the model script animates, such as
  `var:_visor_mat`), `rgb:RRGGBB`; add `+ink` for the outline and `+metal`.
  A model's own paint material that the script never changes can take the
  baked shading too: `var:_mat_suit+ao` (a `var:` role is shared as is
  otherwise, so animated materials keep working).
  Team color only goes on `team` pieces (Lit Hull rule).
- `b.keep_part(name)` leaves an effect part of the model drawing (Chorus's
  sound rings).
- `b.add(..., at="arm_l", local=tr(...) @ rot(...))` places a piece in that
  node's space.

Save joins the pieces, bakes ambient occlusion into vertex colors with
Cycles and writes the JSON the importer reads.

A pet (the Pickler) builds the same way by its model id. List it with its owner in
`any_model.gd`, since it has no data file of its own.

## Higher tier skins

Dock, Orbit, Deep Space and Flagship skins ($5 to $50) have a body of their own,
built from the Voyager's default one. Each skin is a few files named by its id
(`visuals/skin_kit.gd` lists them), so any number can be made side by side:

- `skins/<skin id>.py`: the body. `Skin.body()` runs the Voyager's own build in the
  skin's colors and `drop` leaves pieces out, `Skin.draft()` adds the parts of the
  approved design (`skins/designs/<skin id>.json`), and `Skin.on(node).add(...)` adds
  what you model. `skinkit.py` explains all three.
- `visuals/skins/<skin id>.gd`: glow, effect colors, recall and death, forms, kill effect.
- `visuals/fx_kits/skins/<skin id>.gd`: ability effects of its own, extending the Voyager's kit.
- `entities/models/skins/<skin id>.gd`: poses of its own, extending the Voyager's model.
- `audio/sfx/skins/<skin id>_<slot>.wav`: sounds in place of `champions/<voyager id>_<slot>.wav`. A Flagship can add `_2` and `_3` for its later forms. They are made in `tools/sfx_gen/kits/skins/<skin id>.py`; test with `tests/skin_sounds_smoke.tscn`.

Build, then photograph next to the default look:

    PYTHON=bpyenv/bin/python tools/voyager_meshes/skin.sh drydock_rubber_duck
    xvfb-run -a godot --path . res://tools/voyager_meshes/skin_stage.tscn -- ids=drydock_rubber_duck out=/tmp/skins

`team_light.tscn` draws small pictures of a skin in both team colors from five sides
and prints how much team light each side shows; "LOW" means that side needs a
`light` or a `band`. `Skin.bring()` keeps the parts a design draws beside the Voyager.

`pieces.py` lists the default body's pieces with the names `drop` takes. A Flagship's
later forms are `<skin id>_2` and `<skin id>_3`, built by the same file as `build(b, form)`.

A skin never changes size, hit area or ability edges, team light always shows, and
animal heads are masks over the sealed helmet. Faces that nothing can ever see are
taken out by themselves, and a body stays under 25,000 triangles.

## When to rebuild

The mesh stores a fingerprint of the model (every node's path and class,
every part's mesh and size, and the rest transform of every node a bone
follows). A model script change makes `SculptedBody.attach` skip the stale
mesh (the parts draw) and `tests/sculpted_body_smoke` fail until the rig is
exported and the mesh rebuilt. A color-only change (ArtDirection palette,
`color_tint`) needs no rebuild: surfaces use the model's own materials.
