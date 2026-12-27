# Blended Voyager bodies

Turns a Voyager's main body parts (boxes, cylinders, spheres, rings built by
its model script) into one smooth, skinned mesh, saved as
`art/bodies/<voyager id>.res`. At runtime `BlendedBody` (visuals/blended_body.gd)
loads it, hides the parts it replaces from cameras and moves one bone per part
every frame, so the model script's own procedural animation keeps driving the
body. Thin trims, props, straps and all glow parts stay as separate pieces.

All 78 Voyagers on DEV have a body in `art/bodies/`. It is now the fallback: a
Voyager's sculpted mesh (`tools/voyager_meshes`) is used first, and the blended
body only shows if that mesh can't attach.

## Bake

Needs Godot 4.7 and Python with `numpy scikit-image fast-simplification`.

    godot --headless --path . res://tools/blended_bodies/export_parts.tscn -- ids=astronaut,keel out=/tmp/parts
    python3 -I tools/blended_bodies/bake.py /tmp/parts/astronaut.json /tmp/bodies/astronaut.json
    godot --headless --path . res://tools/blended_bodies/import_body.tscn -- in=/tmp/bodies ids=astronaut,keel
    godot --headless --path . --import

Then redraw the Voyager's portraits (tools/champion_portraits).

`import_body` saves each body with distance LODs (fewer triangles when the
body is small on screen). Bodies saved before that get them without a rebake:

    godot --headless --path . res://tools/blended_bodies/import_body.tscn -- relod

## When to rebake

Rebake a Voyager whenever its model script adds, removes, reorders or resizes
parts, or its paint changes. Bodies name their parts by child-index path, and
`tests/blended_body_smoke.tscn` fails when a body no longer fits its model.
Delete `art/bodies/<id>.res` to go back to the separate parts.

## How the bake works

- Parts thicker than 6 cm, opaque and not glowing are body parts; each is one bone.
- Parts under the same pivot are smooth-unioned and meshed together. Groups are
  meshed separately, so arms never fuse to the torso along their sides.
- At each joint a group grows a short collar into its neighbour (weighted to the
  neighbour's bones), so the skin bends at shoulders, hips and neck.
- Marching cubes at 1.2 cm, decimated to about 9,000 triangles per Voyager.
  The surface sits 6 mm inside the parts so flush trims and strips stay visible.
- Vertex colors carry the parts' paint. The material is the Voyager's paint
  material (detail texture and ink outline) with vertex colors as albedo.

## Joints, stretch and staleness

- `export_parts` also plays each model through a fixed set of poses (10 s
  idle, a walk, an attack, Q/W/E/R casts, death) and records every part's
  transform in each. Parts placed at random (different in two copies of the
  model, like Roche's debris) are marked and never baked.
- `bake.py` grows a joint collar only into the parent group (shoulder into
  torso), and only if the group moves like a joint in every pose (its pivot
  stays on the parent and it turns less than `JOINT_TURN`). Spinning props
  and weapons that swing loose or drop stay rigid. It then skins the body
  through every pose; a group whose edges stretch past `MAX_STRETCH` and
  `STRETCH_SLACK` loses its collar, and a group that still stretches sheds
  the parts that move inside it. Each body JSON records its worst stretch.
- `import_body` stores a fingerprint of the model (every drawn part's path,
  mesh type and size, plus the rest transform of each replaced part).
  `BlendedBody.attach` skips a body whose model no longer matches it, so a
  model change without a rebake draws the plain parts, and
  `tests/blended_body_smoke` fails until it is rebaked.
