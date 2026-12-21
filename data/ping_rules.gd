class_name PingRules
extends Resource
## How team pings behave (core/pings.gd): how long they last, the spam limit
## and how bots answer them. Edit data/ping_rules.tres to retune; nothing
## here needs a code change.
##
## Spam limit: every player has a bucket of `burst` pings that refills one
## ping every `refill_seconds`. A ping with the bucket empty is refused and
## the player is told to wait. The server keeps its own bucket per player
## (with `server_slack` extra pings, so a client a few milliseconds ahead is
## never refused for a ping it already drew).

const PATH := "res://data/ping_rules.tres"
static var _cached: PingRules = null

@export_group("Pings")
## Seconds a ping stays on the ground and the minimap.
@export var lifetime := 4.0
## A ping within this many meters of a visible unit names it ("Danger: Beepis").
@export var name_radius := 2.5

@export_group("Spam limit")
@export var burst := 4
@export var refill_seconds := 1.6
@export var server_slack := 1

@export_group("Bots")
## Bots answer "Need help" and "Objective" pings within this many meters...
@export var answer_range := 45.0
## ...this many of them (the nearest), if their health share is at least
## `answer_min_hp`, for up to `answer_seconds`.
@export var answer_count := 2
@export_range(0.0, 1.0) var answer_min_hp := 0.45
@export var answer_seconds := 14.0
## Bots within this many meters of a "Danger" ping back away from it...
@export var danger_radius := 12.0
## ...for this long, unless the fight there clearly favors them.
@export var danger_seconds := 5.0
## "Enemy missing" makes bots within this many meters play safe (no all-ins,
## hold a few meters further back) for this long.
@export var missing_radius := 35.0
@export var missing_seconds := 8.0

@export_group("Minimap drawing")
## Seconds a stroke drawn on the minimap (Ctrl + left-drag) stays, fading
## out over the last second.
@export var stroke_lifetime := 4.0
## Most points one stroke keeps; drawing on past this ends the stroke.
@export var stroke_max_points := 48
## A new point is kept once the cursor has moved this far (meters on the map).
@export var stroke_min_step := 1.0
## Strokes have their own spam bucket: `stroke_burst` strokes, one back every
## `stroke_refill_seconds`.
@export var stroke_burst := 4
@export var stroke_refill_seconds := 1.5


static func get_rules() -> PingRules:
	if _cached == null:
		_cached = load(PATH) as PingRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = PingRules.new()
	return _cached
