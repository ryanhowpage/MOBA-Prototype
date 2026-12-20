class_name CastAim
extends Node
## Aiming an ability before it casts (Settings > Controls > Casting, see
## Display.CAST_MODE_NAMES). Owned by the player controller, which starts an
## aim when an ability key goes down in Quick Cast With Indicator or Normal
## Cast, and ends it: a Quick-with-indicator aim casts when its key is let
## go; a Normal aim casts on a left-click (the ground or the minimap). Either
## is canceled by right-click, Esc, the same key again (Normal), another
## ability key, or the ability becoming uncastable (stunned, died).
##
## While aiming, the ability's shape (visuals/ability_range_preview.gd) sits
## on the ground around the Voyager and points at the cursor, a ground area's
## circle following the cursor inside the cast range. Presentation and input
## only: the cast itself still goes through Champion.cast (the server online).

## Kinds with nothing to aim: they center on the Voyager or need no point.
const NO_AIM_KINDS := ["hot_mags", "twin_overclock", "empower", "brood_shift"]

var champ = null
## The ability key being aimed ("Q".."R"), or "" when nothing is.
var key := ""
## Display.CAST_INDICATOR or Display.CAST_NORMAL for the current aim.
var mode := Display.CAST_QUICK
var _preview: AbilityRangePreview = null


## True when ability `key` of `c` should be aimed before casting: it can be
## cast right now (else the cast goes through at once so its "why not"
## notice shows), it isn't a hold-to-charge ability (its key already aims
## while held), not a recast, and it has a direction or point to aim.
static func wants_aim(c, k: String) -> bool:
	if c == null or not is_instance_valid(c) or not c.abilities.has(k):
		return false
	var a: AbilityData = c.abilities[k]
	if a == null or not c.can_cast(k) or a.is_charged():
		return false
	if float(c._recast_until.get(k, 0.0)) > Game.match_time:
		return false
	# Sharkbite surfacing casts its other form's ability: cast at once.
	if c.get("shark") != null and c.shark.ready_to_surface(c):
		return false
	return aims(a, DrogueKit.cast_range(c, k, a))


## True when ability `a`, with cast range `reach`, has a direction or point
## to aim: never with no cast range (centered on the Voyager) or for the
## self-centered kinds; a field with a range is placed on the ground.
static func aims(a: AbilityData, reach: float) -> bool:
	if a == null or reach <= 0.0:
		return false
	if a.kind in NO_AIM_KINDS or (a.kind in AbilityRangePreview.SELF_KINDS and a.kind != "field"):
		return false
	if DroneDruidKit.is_spawn(a) or OrbitKit.is_global(a):
		return false
	return true


func is_aiming() -> bool:
	return key != ""


## Starts aiming ability `k` in mode `m` (shows its shape at the cursor).
func start(c, k: String, m: int) -> void:
	cancel()
	champ = c
	key = k
	mode = m
	if Game.world == null:
		return
	_preview = AbilityRangePreview.new()
	_preview.setup(c, c.abilities[k])
	Game.world.add_child(_preview)


## Points the shape at ground point `p` (the cursor, or a minimap spot).
func aim_at(p: Vector3) -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.aim = p


## Stops aiming without casting.
func cancel() -> void:
	key = ""
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null


## Casts the aimed ability at `p` and stops aiming. False if nothing was
## aimed (the cast itself may still be refused, as a quick cast would be).
func confirm(p: Vector3) -> bool:
	if key == "" or champ == null or not is_instance_valid(champ):
		cancel()
		return false
	var k := key
	cancel()
	champ.cast(k, p)
	return true


func _process(_delta: float) -> void:
	# The aim ends by itself once the ability can't be cast any more (it went
	# on cooldown from elsewhere, the Voyager was stunned or died).
	if key != "" and (champ == null or not is_instance_valid(champ) or not champ.alive or Game.game_over \
			or not champ.abilities.has(key) or not champ.can_cast(key)):
		cancel()


func _exit_tree() -> void:
	cancel()
