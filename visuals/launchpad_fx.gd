class_name LaunchpadFx
extends RefCounted
## Launchpad's own effects (Star Command, Voyager Test). His casts and his
## kit's events come in here; what they look like is his effects kit
## (visuals/fx_kits/launchpad.gd), which also draws Flame Trench's cone, the
## launch pad, the countdown and the warning where he comes down.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (keyed on the recipe or the champion id "launchpad"):
##   AbilityFx.cast     cast() for all four of his abilities
##   AbilityFx.passive  on_passive() for the kit's events (abilities/launchpad_kit.gd):
##                      pad_launch (dur), pad_land, ignition_land (px/pz),
##                      countdown (dur, r), liftoff (dur), touchdown (px/pz, r)
##                      (target = "tgt")

const KIT := preload("res://visuals/fx_kits/launchpad.gd")
## Numbers from the design, used when an event leaves one out.
const FLIGHT := 1.25
const HOP := 0.5
const TOUCH_R := 4.0
const LAND_R := 2.0
const GUARD_SECS := 2.0


## True for a unit built from data/launchpad.tres.
static func is_launchpad(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "launchpad"


static func _ground(ev: Dictionary, u) -> Vector3:
	if ev.has("px") and ev.has("pz"):
		return Vector3(float(ev.px), 0.0, float(ev.pz))
	if ev.has("x") and ev.has("z"):
		return Vector3(float(ev.x), 0.0, float(ev.z))
	if AbilityFx._ok(u):
		var p: Vector3 = u.global_position
		return Vector3(p.x, 0.0, p.z)
	return Vector3.ZERO


# ------------------------------------------------------------------ casts

## Draws his four casts at his feet, and the exhaust he rides on Ignition.
## Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	if not AbilityFx._ok(u):
		return false
	var key := str(ev.get("st", ""))
	if not key in ["launchpad:Q", "launchpad:W", "launchpad:E", "launchpad:R"]:
		return false
	var root := AbilityFx.spawn_root(_ground({}, u), 1.6)
	if root != null:
		AbilityFx.cast_form(root, rec, AbilityFx._scale(u))
	if key == "launchpad:E":
		KIT.ride(u, HOP, 1.0)
	return true


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:launchpad":
		return false
	var t = ev.get("tgt")
	var seen: bool = AbilityFx._ok(t) and AbilityFx.viewer_sees(t)
	match str(ev.get("pe", "")):
		"pad_launch":
			if seen:
				var root := AbilityFx.spawn_root(_ground({}, t), 1.4)
				if root != null:
					KIT.pad_launch(root, AbilityFx._scale(t))
				KIT.ride(t, float(ev.get("dur", 0.6)), AbilityFx._scale(t))
		"pad_land":
			if AbilityFx._ok(t):
				_guard(t, u)
		"ignition_land":
			_land(_ground(ev, u), float(ev.get("r", LAND_R)), u, "launchpad:E")
		"countdown":
			pass  # its zone draws it, and takes it along when he is interrupted
		"liftoff":
			if seen:
				var root := AbilityFx.spawn_root(_ground({}, t), 1.6)
				if root != null:
					if t == u:
						KIT.liftoff(root, AbilityFx._scale(t), 1.45)
					else:
						KIT.pad_launch(root, AbilityFx._scale(t))
				KIT.ride(t, float(ev.get("dur", FLIGHT)), AbilityFx._scale(t))
		"touchdown":
			_land(_ground(ev, u), float(ev.get("r", TOUCH_R)), u, "launchpad:R")
		_:
			return false
	return true


## Clear the Pad: barricades round the lander for as long as it is protected.
static func _guard(t, u) -> void:
	var p = u.data.passive if u != null and u.get("data") != null else null
	var secs: float = p.duration if p != null and p.duration > 0.0 else GUARD_SECS
	KIT.barricades(OrbitFx.wear(t, "ClearThePad", secs + 0.1), secs, AbilityFx._scale(t), is_launchpad(t))


## A landing `r` meters wide, with its real reach on the floor.
static func _land(at: Vector3, r: float, u, key: String) -> void:
	if not Game.viewer_sees_landing(int(u.team), at):
		return
	var root := AbilityFx.spawn_root(at, 1.7)
	if root == null:
		return
	var rec := FxCatalog.recipe(key, "", u)
	rec["ground"] = "scorch"
	AbilityFx.mark_zone(AbilityFx.ground_flash(root, rec, r, AbilityFx.DAMAGE_EDGE), int(u.team), null)
	KIT.touchdown(root, r, key == "launchpad:R")
