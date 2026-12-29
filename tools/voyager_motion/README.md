# Voyager motion styles (Dec 2026)

Each Voyager carries its body its own way on top of the model script's
poses: `MotionStyle` (visuals/motion_style.gd), set in the model's
`_build()` with `motion_style({...})` and played by `ChampionModel._motion()`
every frame. It covers:

- **Idle**: breath speed and depth, weight-shift speed and size, and one
  idle flourish (`fidget`) every `fidget_every` seconds.
- **Walk**: heel-strike dip (`bounce`), hip roll, shoulder/hip `swagger`,
  head `nod` (negative holds it level), `crouch`, upper-body waddle (`tilt`).
- **Attack**: `atk_lean`, `atk_twist` (coil and whip, negative for left
  hand), `atk_recoil`, `atk_follow` (release fade per second; 4 = old).
- **Cast**: `cast_snap` (hold; 2.5 = old, lower holds longer) and a body
  beat on every cast (`cast_accent`, `cast_amp`).

**Who does it:** Astra makes the motion passes and a Claude thread reviews them. Parts, pivots
and rest transforms belong to the 3D models (Claude threads, `tools/voyager_meshes`).

Rules the layer keeps:

- Presentation only, driven by the inputs the model already has, so online
  puppets match and no gameplay timing changes.
- Still at model time 0, so the sculpted meshes' rest pose (their
  signature) is unchanged: no rebuild needed.
- Moves hips, torso, head and legs of a humanoid() body, never the arms
  (models pose arms to hold props). For other bodies it moves
  `motion_body`, which such a model must set in `_build()` (its main hull
  or core node; never the model root, which others move).
- Walk `bounce`/`crouch` show mostly in the torso: the hips sink at most
  `ChampionModel.WALK_SINK` (6 mm) while walking, because sculpted knees
  can't fold fast enough between steps to keep boots above the floor.
- Undone each frame, so model scripts that use `+=` stay correct.

Before/after clips (left without the style, right with it):

    xvfb-run -a -s "-screen 0 960x540x24" godot --path . res://tools/voyager_motion/clips.tscn -- out=/tmp/clips ids=keel,chorus
    ffmpeg -framerate 30 -i /tmp/clips/keel/%04d.jpg -pix_fmt yuv420p keel.mp4

`tests/voyager_motion_smoke.tscn` checks every Voyager has a style (minus
its PENDING list), no two are alike, each flourish plays and the layer
leaves no trace.
