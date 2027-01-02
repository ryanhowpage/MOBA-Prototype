# The C++ add-on: walking and fog of war

`addons/relay_native/` is a Godot add-on (GDExtension) that answers the walking
questions in C++: pushing units out of rocks and walls, sliding along them,
finding the way round a wall, following a lane, and keeping minions from
standing on each other. Most updates of a minion are one call: where it walks,
whether it may fight its target, the step or the turn, and the crowd
(`LaneKernel.march` and `fight`). It also works out the fog of war: which lines of sight
are clear, and which units each team sees. The source is in this folder.

- **Same answers.** It follows the GDScript line by line and gives the same
  result to the last bit, so a match plays out identically with or without it.
  `tests/native_walk_smoke.tscn` checks that on all three maps.
- **The GDScript stays.** `core/native_walk.gd` uses the add-on when it loads
  and the GDScript when it doesn't. Start the game with `-- --no-native` to turn
  it off.
- **Change both.** A change to the walking code in `core/game.gd`,
  `map/lane_walls.gd`, `map/lane.gd`, `entities/unit.gd` (`_tick_combat`,
  `_walk_step`, `_bypass_direction`, `_route_aim`) or `entities/minion.gd`
  (`_think`, `_may_fight`, crowding, `_lane_walk_point`), or to the sight code in
  `core/vision.gd` and `core/sight_blockers.gd`, needs the same change
  here, then new libraries. The smoke test fails when the two disagree.

## Build

Needs `scons`, a C++ compiler and a checkout of
[godot-cpp](https://github.com/godotengine/godot-cpp) (built with commit
`7d69bf214ce5f4bd2a75ce9047f606bdd536e679`, API 4.7). From this folder:

```
scons godot_cpp=<path to godot-cpp> platform=linux
scons godot_cpp=<path to a second copy> platform=windows use_mingw=yes
```

Both libraries go to `addons/relay_native/bin/` and are committed. An exported
game ships the library as a separate file beside the executable.

The game servers install only the exported `MOBA.x86_64`, so the Linux exports
also carry the library inside their pack. When the engine finds none beside the
executable (it prints three error lines about that at startup),
`core/native_walk.gd` writes the packed copy to `user://native/` and loads it
from there: the server log then says "Native add-on: loaded". The deploy
workflows check for that line. `.github/workflows/native-windows.yml` tests the
Windows library on a Windows machine whenever it changes.

## Compare whole matches

`tests/native_match_probe.tscn` plays a seeded bot match without drawing, times
every update and fingerprints the match once a game second. Run it twice, once
with `--no-native`, and compare the `prints` in the two files.
