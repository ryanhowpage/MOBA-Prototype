# Blended Voyager bodies

Turns a Voyager's main body parts (boxes, cylinders, spheres, rings built by
its model script) into one smooth, skinned mesh, saved as
`art/bodies/<voyager id>.res`. At runtime `BlendedBody` (visuals/blended_body.gd)
loads it, hides the parts it replaces from cameras and moves one bone per part
every frame, so the model script's own procedural animation keeps driving the
body. Thin trims, props, straps and all glow parts stay as separate pieces.

Pilot (Dec 2026): Astronaut, Keel, Rivet, Beepis, Oort, Flashpoint.

## Bake

Needs Godot 4.7 and Python with `numpy scikit-image fast-simplification`.

    godot --headless --path . res://tools/blended_bodies/export_parts.tscn -- ids=astronaut,keel out=/tmp/parts
    python3 -I tools/blended_bodies/bake.py /tmp/parts/astronaut.json /tmp/bodies/astronaut.json
    godot --headless --path . res://tools/blended_bodies/import_body.tscn -- in=/tmp/bodies ids=astronaut,keel
    godot --headless --path . --import

Then redraw the Voyager's portraits (tools/champion_portraits).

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
