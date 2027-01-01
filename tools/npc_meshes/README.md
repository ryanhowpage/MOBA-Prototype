# Sculpted NPC meshes (lane minions, jungle monsters, objectives, structures)

The non-Voyager half of visual overhaul Phase 3: models built as real meshes
in Blender, driven by Python, instead of stacks of boxes, cylinders and
spheres. Same kit as the Voyagers (tools/voyager_meshes: `vm.py` shapes,
occlusion bake), different runtime: NPC models are machines and armored
creatures whose parts move rigidly, so every sculpted piece belongs to ONE
node of the model and is drawn by a plain MeshInstance3D under that node
(`NpcSculpt`, visuals/npc_sculpt.gd). Rig idles, CreepAnim, MonsterAnim and
the Hauler/Leviathan moves keep moving the same nodes; nothing to sync per
frame, and pieces under the same node still merge in StaticBatch.

Ids and how each model is built: `catalog.gd` (`IDS`). Runtime hooks:
NpcModels (minions, jungle, objectives, ruins), StructureModels (tower,
lane gate, core, fountain turret), JammerModel, TrussModel (what Truss builds),
PlacedGear (what Voyagers place or drop: `visuals/placed_gear.gd`), SiegeWalkerModel,
ReactorModel (the Delta Reactor and the Spire Beacon).

**Who does it:** Claude threads (Opus 5.6) build the models. Astra animates them
(for minions, in `visuals/creep_anim.gd`) without touching parts, pivots or rest transforms.

## Tools

- Godot 4.7 (headless; xvfb-run plus a Vulkan driver such as lavapipe for renders).
- Blender as a Python module (`bpy` 5.0 in a Python 3.11 venv), as for the Voyagers.

## Build

    godot --headless --path . res://tools/npc_meshes/export_rig.tscn -- ids=minion_melee,tower out=/tmp/npc_rigs
    bpyenv/bin/python tools/npc_meshes/build.py /tmp/npc_rigs /tmp/npc_mesh minion_melee tower
    godot --headless --path . res://tools/npc_meshes/import_mesh.tscn -- in=/tmp/npc_mesh ids=minion_melee,tower
    godot --headless --path . --import
    xvfb-run -a godot --path . res://tools/npc_meshes/stage.tscn -- ids=minion_melee,tower out=/tmp/npc_renders
    godot --headless --path . res://tests/npc_sculpt_smoke.tscn

Leave out `ids=` to export or render every model.

`shark_jarvis`, `shark_javelin` and `shark_fin` belong to a Voyager: they are parts
of Sharkbite's model (`entities/models/sharkbite.gd`), which puts them on itself
once its own sculpted body is on. If a part of his model changes, rebuild them too.

## Modeling a model

`npcs/<id>.py` defines `build(b)` with a `vm.Build` (see
tools/voyager_meshes/README.md for the shapes). Read the exported rig JSON
first: every node with its path, name, model-space transform, mesh size and
material role.

- Bones: `b.bone("Body")`, a pose key (`b.bone("blade_l")`, `"leg_fl"`,
  `"knee_fl"`, `"jaw"`) or a raw path (`b.bone("0/4")`). Joints in the JSON
  list every name. **Pieces are rigid**: pass a bone index as the weight,
  never `split`/`blend` (the importer files each triangle under its first
  vertex's bone). A piece may hang on any node, an unnamed mesh part too
  (that part then stays as an empty pivot), and `at=` may differ from the
  bone (place in a tilted part's space, follow its pivot). Build each piece in its node's space with `at=` the same
  node and place it with `local=`.
- Roles: `paint`, `paint2`, `trim` (the model's NpcLook body paints, lightest
  first), `part:<name or path>` (the material of that part: glow, team light,
  materials gameplay flashes or animates, e.g. `part:Eye`, `part:Core`,
  `part:0/4/1`), `rgb:RRGGBB` (matte, ink outlined); add `+metal` to a
  painted role. Every glowing piece takes its glow from a `part:` role so
  team color, hit flashes and Lit Hull glow caps carry over. Team color only
  on team pieces (Lit Hull: faction is paint, team is light).
- `b.keep_part(path)` leaves a part drawing as it is (see-through effect
  discs, thrusters, capture rings, parts whose material a script swaps
  later such as the Leviathan's enraged Core).
- Every mesh part of the model that is not kept stops drawing, so model
  everything the old parts showed (or keep it).
- Stay inside the old silhouette's footprint: radii, collision and
  selection were tuned for it.

## Minion looks

`minion_<kind>_armored`, `_heavy` and `_super` are the looks later waves and super
minions wear (`Minion.look`). Each builds the plain minion, then adds the pieces in
`npcs/_uparmor.py`, only on surfaces the minion already draws, so a look costs no
draw call. Rebuild all three when the plain minion changes.

## When to rebuild

The set stores the model's fingerprint (SculptedBody.signature). A change
to the model's builder (a part added, moved or resized) makes NpcSculpt skip
the stale set (the old parts draw) and tests/npc_sculpt_smoke fail until
the rig is exported and the set rebuilt. A color change needs no rebuild.
