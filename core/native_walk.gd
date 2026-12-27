class_name NativeWalk
extends RefCounted
## Switch for the C++ walking add-on (native/, addons/relay_native/). The add-on
## answers the same questions as the GDScript in Game, LaneWalls, Lane, Unit,
## Minion, SightBlockers and Vision, to the last bit, only faster. Where it is missing (another platform,
## a build without the library) or turned off with --no-native, the GDScript
## runs instead and the match plays out the same.

static var on: bool = ClassDB.class_exists(&"WalkKernel") \
	and not OS.get_cmdline_args().has("--no-native") and not OS.get_cmdline_user_args().has("--no-native")


## A new kernel of `kind` (WalkKernel, WallKernel, LaneKernel, SightKernel
## or VisionKernel), or null when
## the GDScript should do the work.
static func make(kind: StringName) -> RefCounted:
	return ClassDB.instantiate(kind) if on else null
