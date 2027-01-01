extends Node
## Headless test for hit reactions (HitReact, HitReactPose). Run from the
## project folder:
##   godot --headless --path . res://tests/hit_react_smoke.tscn
## 1. Every Voyager flinches and staggers: the body moves, only the joints
##    HitReactPose may touch do, the boots stay near the floor, and at the end
##    it stands exactly as one that was never hit. With `-- skins` every skin
##    that moves in its own way is checked too (about a minute).
## 2. In a match: what counts as a hit, a flinch and a stagger; that the
##    Voyager's own moves come first; and that the unit itself is untouched.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const DT := 1.0 / 60.0
## Most any joint may turn (radians) and the hips may move (m).
const MOST_TURN := 1.0
const MOST_MOVE := 0.25

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	# The match replaces the current scene; keep running after that.
	reparent(get_tree().root)
	_test_bodies()
	await _test_match()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])


# ------------------------------------------------------------------ bodies

func _test_bodies() -> void:
	print("== Every Voyager")
	var still: PackedStringArray = []
	var left: PackedStringArray = []
	var wild: PackedStringArray = []
	var count := 0
	var looks: Array = []
	for f in DirAccess.get_files_at("res://entities/models/"):
		if f.ends_with(".gd") and ResourceLoader.exists("res://data/%s.tres" % f.get_basename()):
			looks.append([f.get_basename(), ""])
	if "skins" in OS.get_cmdline_user_args():
		for f in DirAccess.get_files_at(ChampionModel.SKIN_DIR):
			var skin := f.get_basename()
			if f.ends_with(".gd") and VoyagerSkins.every().has(skin):
				looks.append([VoyagerSkins.every()[skin]["voyager"], skin])
	for look in looks:
		var id: String = look[1] if look[1] != "" else look[0]
		var hit := _spawn(look[0], look[1])
		var calm := _spawn(look[0], look[1])
		if hit == null:
			continue
		count += 1
		for m: ChampionModel in [hit, calm]:
			for i in 10:
				m.update_state(DT, 0.0, 3.8, false, false)
		hit.hits = HitReact.new()
		for kind in [HitReact.FLINCH, HitReact.STAGGER]:
			for push in [Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
				hit.hits.start(kind, push)
				var most := 0.0
				for i in ceili(HitReact.LENGTH[kind] / DT) + 1:
					hit.hits.advance(DT)
					hit.update_state(DT, 0.0, 3.8, false, false)
					calm.update_state(DT, 0.0, 3.8, false, false)
					for pair in _joints(hit, calm):
						var turn: float = pair[0].basis.get_rotation_quaternion().angle_to(pair[1].basis.get_rotation_quaternion())
						var move: float = pair[0].origin.distance_to(pair[1].origin)
						most = maxf(most, maxf(turn, move))
						if turn > MOST_TURN or move > MOST_MOVE:
							if not id in wild:
								wild.append(id)
				if most < 0.03 and not id in still:
					still.append(id)
				for pair in _joints(hit, calm):
					if not pair[0].is_equal_approx(pair[1]) and not id in left:
						left.append(id)
		hit.get_parent().free()
		calm.get_parent().free()
	_check(count >= 78, "%d looks checked" % count)
	_check(still.is_empty(), "a hit from any side shows on every one %s" % ", ".join(still))
	_check(wild.is_empty(), "no joint swings too far %s" % ", ".join(wild))
	_check(left.is_empty(), "each ends where it would have stood %s" % ", ".join(left))


func _spawn(id: String, skin := "") -> ChampionModel:
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0), skin)
	if m == null:
		return null
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(m)
	return m


## The joints a reaction may move, as [of `a`, of `b`] transforms.
func _joints(a: ChampionModel, b: ChampionModel) -> Array:
	var out := []
	for n in ["hips", "torso", "head", "leg_l", "leg_r", "motion_body"]:
		if a.get(n) != null:
			out.append([a.get(n).transform.orthonormalized(), b.get(n).transform.orthonormalized()])
	return out


# ------------------------------------------------------------------- match

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _test_match() -> void:
	print("\n== In a match")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var vd: ChampionData = load("res://data/vigil.tres")
	setup.blue_team = [vd]
	setup.red_team = [load("res://data/corvid.tres")]
	Game.picked_champion = vd
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	var me: Champion = null
	var foe: Champion = null
	for u in Game.units:
		if is_instance_valid(u) and u is Champion:
			if u.team == Game.TEAM_BLUE:
				me = u
			else:
				foe = u
	_check(me != null and foe != null and me.model != null, "Voyagers spawned with models")
	if me == null or foe == null or me.model == null:
		return
	# Stepped by hand from here on.
	for u in Game.units:
		if is_instance_valid(u):
			u.set_process(false)
	foe.global_position = me.global_position + me.global_transform.basis.z.normalized() * 3.0
	foe.visible = true
	_fresh(me)
	var r := me.model.hits

	_lose(me, 0.04)
	_check(r.now.weight == 0.0, "a small hit shows nothing")
	_fresh(me)
	_lose(me, 0.1)
	_check(r.now.kind == HitReact.FLINCH and r.now.weight == 1.0, "a solid hit makes it flinch")
	_check(r.now.push.y < -0.9, "a hit from the front pushes it back %s" % r.now.push)
	_lose(me, 0.12)
	_check(r.now.kind == HitReact.STAGGER and r.before.kind == HitReact.FLINCH, "a heavier one takes over from the flinch")
	_step(me, 50)
	_check(not r.active(), "it ends")
	_lose(me, 0.25)
	_check(not r.active(), "another right after it shows nothing")
	_step(me, 60)
	_lose(me, 0.25)
	_check(r.active(), "a while later it does again")

	_fresh(me)
	for i in 120:
		_lose(me, 0.3 * DT)
	_check(not r.active(), "burning for 30% of its health a second is no heavy hit")
	_fresh(me)
	for i in 4:
		_lose(me, 0.06)
	_check(r.now.kind == HitReact.STAGGER, "a quick combo is")

	_fresh(me)
	me.shield = me.max_hp
	me.shield_time = 5.0
	_step(me, 1)
	me.take_damage(me.max_hp * 0.3, foe, Unit.DMG_TRUE)
	_step(me, 1)
	_check(not r.active() and me.shield < me.max_hp, "a hit its shield takes shows nothing")
	me.shield = 0.0
	_step(me, 1)
	_check(not r.active(), "nor does a shield running out")
	var was := me.max_hp
	me.max_hp = was * 0.7
	me.hp = minf(me.hp, me.max_hp)
	_step(me, 1)
	_check(not r.active(), "nor does losing maximum health")
	me.max_hp = was

	_fresh(me)
	_lose(me, 0.03)
	me.stun_time = 1.0
	_step(me, 1)
	_check(r.now.kind == HitReact.STAGGER and r.active(), "a stun with even a little damage is a stagger")
	_fresh(me)
	me.stun_time = 1.0
	_step(me, 1)
	_check(not r.active(), "a stun on its own is not")
	_fresh(me)
	me.knocked = true
	_lose(me, 0.03)
	_check(r.now.kind == HitReact.STAGGER and r.active(), "a knockback with damage is a stagger")

	# Online, where the server's snapshots set health and the flags.
	_fresh(me)
	me.puppet = true
	_lose(me, 0.1)
	_check(r.active() and r.now.kind == HitReact.FLINCH, "another player's Voyager flinches online")
	_step(me, 90)
	_lose(me, 0.03)
	_step(me, 6)
	me.knocked = true
	_step(me, 1)
	_check(r.active() and r.now.kind == HitReact.STAGGER, "and staggers when the knockback arrives 0.1 s after the damage")
	me.puppet = false

	# What it does itself comes first.
	_fresh(me)
	me._windup_left = 0.5
	_lose(me, 0.3)
	_check(not r.active(), "nothing starts during a wind-up")
	_fresh(me)
	_lose(me, 0.3)
	me._windup_left = 0.5
	_step(me, 6)
	_check(not r.active(), "a wind-up ends one within 0.1 s")
	_fresh(me)
	_lose(me, 0.3)
	me.model.on_cast("skillshot")
	_step(me, 6)
	_check(not r.active() and me.model.cast_pulse > 0.0, "so does a cast")
	_fresh(me)
	me.charging_key = "R"
	_lose(me, 0.3)
	_check(not r.active(), "nothing starts while an ability charges")
	_fresh(me)
	me.recall_left = 3.0
	me._update_model(DT)
	me.hp -= me.max_hp * 0.3
	me._update_model(DT)
	_check(not r.active(), "nor during a recall")

	# Out of sight, and looks only.
	_fresh(me)
	me.visible = false
	me.hp -= me.max_hp * 0.3
	_step(me, 1)
	me.visible = true
	_step(me, 2)
	_check(not r.active(), "health lost in the fog shows nothing when it comes back")
	_fresh(me)
	var at := me.global_transform
	var model_at := me.model.transform
	_lose(me, 0.3)
	_check(r.active(), "it staggers")
	var held := false
	for i in 36:
		_step(me, 1)
		held = held or me.global_transform != at or me.model.transform != model_at or me.is_stunned() or me.is_winding_up()
	_check(not held, "a stagger never moves, turns or holds up the Voyager")
	_fresh(me)
	_lose(me, 0.3)
	_step(me, 3)
	me.model.on_death()
	_check(not r.active() and not me.model._death_from.is_empty(), "a death takes over from the stagger")


## Full health, nothing going on, ready to be hit.
func _fresh(u: Champion) -> void:
	u.stun_time = 0.0
	u.knocked = false
	u.shield = 0.0
	u.charging_key = ""
	u.recall_left = -1.0
	u._windup_left = -1.0
	u.hp = u.max_hp
	u.model.cast_pulse = 0.0
	if u.model.hits != null:
		u.model.hits.clear()
		u.model.hits._was_held = false
	_step(u, 2)


func _lose(u: Champion, share: float) -> void:
	u.hp -= u.max_hp * share
	_step(u, 1)


func _step(u: Champion, n: int) -> void:
	for i in n:
		u._update_model(DT)
