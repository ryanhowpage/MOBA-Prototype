class_name JammerRules
extends Resource

@export var spots: PackedVector2Array = PackedVector2Array([Vector2(-2.4, 36), Vector2(-60, 8), Vector2(-36, 2.4), Vector2(-20.3, 20.3), Vector2(-8, 60)])
@export var spot_names := PackedStringArray(["South Major Camp", "Top Jungle Hollow", "West Major Camp", "Mid T1-T2", "Bottom Jungle Hollow"])
@export var ring_radius := 6.0
@export var pick_seconds := 15.0
@export var active_at := 510.0
@export var warning_seconds := 45.0
@export var capture_seconds: PackedFloat32Array = PackedFloat32Array([20.0, 15.0, 12.0])
@export var decay_per_second := 0.10
@export var fallback_unlock := 1500.0
@export var capture_gold_each := 50

static func enabled(map_id: String, size: int, teams: int) -> bool:
	return map_id == MatchSetup.MAP_PRIME and size == MatchSetup.THREE_LANE_SIZE and teams == 2

func world(spot: int, team: int) -> Vector3:
	var p := spots[spot]
	if spot == 0 or spot == 2:
		# The closest lane at both major camps is mid (z = -x).
		p += Vector2.ONE.normalized() * signf(p.x + p.y) * 3.0
	return Vector3(p.x, 0, p.y) * (1.0 if team == 0 else -1.0)
