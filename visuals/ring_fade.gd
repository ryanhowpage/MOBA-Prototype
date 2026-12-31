class_name RingFade
extends RefCounted
## Makes a ground ring that is no danger to the viewer (an ally's ward sight or
## ability reach) step back while Voyagers fight near it, so the rings left at
## full strength are the ones to walk out of. One per ring; call step() every
## frame. Presentation only: the ring keeps its size and place.

## How see-through a ring gets in a fight.
const FAINT := 0.75
## A fight this far (m) past the ring's edge still counts.
const MARGIN := 3.0
## Seconds between two looks for a fight, and to fade all the way.
const LOOK_EVERY := 0.25
const FADE_TIME := 0.4

## How see-through this one gets.
var faint := FAINT
var _until_look := 0.0
var _fight := false
var _faint := 0.0


func step(ring: Node3D, reach: float, delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_EVERY
		_fight = fight_near(ring.global_position, reach)
	var want := faint if _fight else 0.0
	if _faint == want:
		return
	_faint = move_toward(_faint, want, faint * delta / FADE_TIME)
	if ring is GeometryInstance3D:
		ring.transparency = _faint
	for part in ring.get_children():
		if part is GeometryInstance3D:
			part.transparency = _faint


## True while a Voyager of the viewer's team and an enemy Voyager the viewer
## can see are both within `reach` (and MARGIN) of `at`. A copy counts as a
## Voyager, or the ring would tell which one is real.
static func fight_near(at: Vector3, reach: float) -> bool:
	var team := Game.viewer_team()
	if team < 0:
		return false
	var ours := false
	var theirs := false
	for u in Game.voyagers + (Engine.get_main_loop() as SceneTree).get_nodes_in_group(Champion.COPIES):
		if not is_instance_valid(u) or not u.alive or Game.flat_dist(u.global_position, at) > reach + MARGIN:
			continue
		if u.team == team:
			ours = true
		elif u.is_visible_in_tree() and Game.can_see(team, u):
			theirs = true
		if ours and theirs:
			return true
	return false
