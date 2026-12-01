class_name BuildChannel
extends RefCounted
## Which client this build is: the main client or the DEV client (DEV BUILD).
## Both come from the same branch; the export preset picks the channel. The
## "Windows Desktop" and "Linux" presets export the main client; the
## "Windows Desktop DEV" and "Linux DEV" presets add the custom feature "dev".
## That feature also switches project.godot's ".dev" overrides (project name,
## so DEV keeps its own settings folder, and version). A checkout run from the
## editor or headless is the main client unless "--channel=dev" comes after "--".

const DEV_FEATURE := "dev"


## True in the DEV client.
static func is_dev() -> bool:
	return OS.has_feature(DEV_FEATURE) or "--channel=dev" in OS.get_cmdline_user_args()


## "dev" or "main".
static func id() -> String:
	return "dev" if is_dev() else "main"
