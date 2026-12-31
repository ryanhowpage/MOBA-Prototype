class_name Projectile
extends Node3D
## Homing auto-attack projectile. Damage is dealt when it reaches the target,
## so travel time matters for last-hitting.

const HIT_MARGIN := 0.1

var source = null
var target = null
var damage := 0.0
## Unit.DMG_KINETIC, DMG_ENERGY or DMG_TRUE (the shooter's attack type).
var damage_type := Unit.DMG_KINETIC
## The attack was a critical hit (rolled when it was fired; damage already
## includes the multiplier).
var crit := false
## Landing passive captured when this attack was released.
var pad_slow: PassiveData
## A second round deals damage without repeating attack callbacks.
var gemini_attack: Dictionary = {}
var follow_up := false
var speed := 20.0
var color := Color.WHITE
## Echoes of this attack ([share, delay, AbilityData]; Unit.attack_echoes)
## that hit the target again after it lands.
var echoes: Array = []
var strafe_gun := ""
var strafe_true_shot := false
## The empowered attack's ability this shot carries (Beepis E and the like).
## Handed to the source's on-landing queue only when the shot actually lands,
## so a shot that fizzles or hits a barrier takes its on-hit with it.
var empower_ability: AbilityData = null
var charged_bonus := 0.0
## Fired into a zone that throws attacks off (KitZone.throws_off): no damage.
var lost := false
## Online clients draw the shot but the server deals the damage.
var visual_only := false
## Online: the server says an enemy Oort's belt stopped this drawn attack.
var belt_stopped := false
## A tower's ramping shot at a Voyager (data/tower_rules.gd): its stage (-1
## for any other shot; higher draws a bigger, hotter bolt), and at the cap
## the splash it deals around the target (meters, share of its damage).
var ramp_stage := -1
var splash_radius := 0.0
var splash_share := 0.0


func setup(s, t, dmg: float, spd: float, c: Color) -> void:
	source = s
	target = t
	damage = dmg
	speed = spd
	color = c


func _exit_tree() -> void:
	if is_instance_valid(target) and target is Minion and not visual_only:
		target.incoming_attacks.erase(self)


func _ready() -> void:
	if not visual_only and target is Minion:
		target.incoming_attacks.append(self)
	# Presentation only: tells the HUD and audio an enemy tower is shooting
	# the local player (online too, where this is a visual_only copy).
	if source is Tower and target != null and target == Game.player:
		Game.emit_fx("tower_aim", target, null, {"source": source})
	# Online, puppet towers and fountain turrets send no attack event: the
	# bolt's visual copy kicks the model and plays the shot sound (heavier as
	# a tower's ramp builds).
	if visual_only and is_instance_valid(source) and (source is Tower or source is FountainTurret):
		Game.emit_fx("attack", source, null, {"target": target, "ranged": true, "rs": ramp_stage})
		if source.puppet:
			source.play_strike()
	# Minion shots have their own look (the source is a puppet online, so
	# this needs nothing from the server).
	if source is Minion and is_instance_valid(source) and source.kind in ["caster", "cannon"]:
		_look = source.kind
		if Game.presentation:
			_build_minion_shot()
		return
	# Epoch's basic attack is a small clock hand (visuals/epoch_fx.gd).
	if Game.presentation and EpochFx.is_epoch(source):
		_look = "epoch"
		_visual = EpochFx.attack_bolt(self)
		if AbilityFx.enabled():
			_rec = AttackFx.look(source)
			FxKit.for_rec(_rec).bolt(_visual, _rec, source)
			GunShots.from_muzzle(self, _visual, source)
		return
	# Every other Voyager's attack flies in its own look (visuals/attack_fx.gd).
	if Game.presentation and ramp_stage < 0 and strafe_gun == "" and source != null and is_instance_valid(source) \
			and (source.get("is_champion") == true or source is Decoy) and not StrafeKit.owns(source):
		_visual = AttackFx.build_bolt(self, source, source.team)
		if _visual != null:
			_look = "voyager"
			_rec = AttackFx.look(source)
			GunShots.from_muzzle(self, _visual, source)
			return
	if Game.presentation and source != null and is_instance_valid(source) and StrafeKit.owns(source) and GunShots.has_gun(source):
		# Strafe's two guns fire different shots (visuals/strafe_guns.gd).
		_look = "strafe"
		_visual = Node3D.new()
		add_child(_visual)
		StrafeGuns.dress(self, _visual, source)
		GunShots.from_muzzle(self, _visual, source)
		return
	if Game.presentation:
		_build_bolt()
		if source != null and is_instance_valid(source) and source.get("is_champion") == true:
			GunShots.from_muzzle(self, _visual, source)


## Every other shot (towers, fountain turrets, pets, dummies) in the Lit
## Hull look: a stretched slug with a white-hot core, flying nose first,
## with a spark trail, and hit sparks where it lands. A
## ramping tower bolt (ramp_stage) swells, heats toward white and trails
## thicker with each stage. Glow stays on the head only (the glow budget).
func _build_bolt() -> void:
	_look = "bolt"
	_visual = Node3D.new()
	add_child(_visual)
	var stage := maxi(ramp_stage, 0)
	var r := 0.12 + 0.05 * stage
	var hot := color.lerp(Color(1.0, 0.95, 0.85), 0.3 * stage)
	_add_part(_shot_mesh("bolt", func(): return _sphere(0.11)), _shot_mat("slug%d" % stage, hot, 2.4 + 0.6 * stage),
		Vector3.ZERO, Vector3(1, 1, 2.4) * (r / 0.11))
	_add_part(_shot_mesh("core", func(): return _sphere(0.06)), _shot_mat("core", Color(1, 1, 1), 3.0),
		Vector3(0, 0, -0.1 * r / 0.11), Vector3(1, 1, 1.6) * (r / 0.11))
	if AbilityFx.enabled():
		AbilityFx.particles(_visual, {"pos": Vector3(0, 0, 0.15), "col": Color(hot.lightened(0.2), 0.9), "amount": 8 + 6 * stage,
			"life": 0.22 + 0.04 * stage, "speed": 0.4, "spread": 30.0, "dir": Vector3(0, 0, 1), "size": minf(0.08 + 0.03 * stage, 0.2),
			"tex": "spark", "world": true})


## A Voyager attack's recipe (AttackFx.look), for its landing burst.
var _rec := {}
var _trailed := false
## "caster" or "cannon" for a minion's shot, "voyager" for a Voyager's own
## attack look, else "".
var _look := ""
## The drawn shot of a minion (lifted on an arc for the cannon's shell).
var _visual: Node3D = null
var _start_dist := -1.0
## Height of the cannon shell's lob at mid-flight, in meters.
const SHELL_ARC := 0.9
## Shared meshes and materials for minion shots, keyed by look and color.
static var _shot_cache := {}


## A caster's bolt (a stretched team-color dart with a white core) or a
## cannon's shell (a dark slug with a glowing team band and a hot tail).
## Built along -Z; the shot turns to face where it flies.
func _build_minion_shot() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	if _look == "caster":
		_add_part(_shot_mesh("bolt", func(): return _sphere(0.11)), _shot_mat("bolt", color, 3.5), Vector3.ZERO, Vector3(1, 1, 2.6))
		_add_part(_shot_mesh("core", func(): return _sphere(0.06)), _shot_mat("core", Color(1, 1, 1), 4.0), Vector3(0, 0, -0.08), Vector3(1, 1, 1.8))
	else:
		if not _shot_cache.has("shell"):
			# Lit Hull: the minions' fleet paint with an ink edge.
			var shell := ArtDirection.paint_mat(NpcLook.MINION[0])
			ArtDirection.add_ink(shell, 0.02)
			_shot_cache["shell"] = shell
		var shell_mesh := _shot_mesh("shell_mesh", func():
			var cap := CapsuleMesh.new()
			cap.radius = 0.13
			cap.height = 0.46
			cap.radial_segments = 10
			cap.rings = 2
			return cap)
		var band_mesh := _shot_mesh("band_mesh", func():
			var band := TorusMesh.new()
			band.inner_radius = 0.12
			band.outer_radius = 0.16
			band.rings = 12
			band.ring_segments = 6
			return band)
		_add_part(shell_mesh, _shot_cache["shell"], Vector3.ZERO, Vector3.ONE, Vector3(90, 0, 0))
		_add_part(band_mesh, _shot_mat("band", color, 3.0), Vector3(0, 0, -0.06), Vector3.ONE, Vector3(90, 0, 0))
		_add_part(_shot_mesh("tail", func(): return _sphere(0.12)), _shot_mat("tail", color.lightened(0.35), 4.0), Vector3(0, 0, 0.26), Vector3(0.8, 0.8, 1.8))


func _add_part(mesh: Mesh, mat: Material, pos: Vector3, scl := Vector3.ONE, rot_deg := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(mi)


static func _sphere(r: float) -> SphereMesh:
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0
	sp.radial_segments = 10
	sp.rings = 5
	return sp


static func _shot_mesh(key: String, make: Callable) -> Mesh:
	if not _shot_cache.has(key):
		_shot_cache[key] = make.call()
	return _shot_cache[key]


static func _shot_mat(key: String, c: Color, energy: float) -> Material:
	var k := "%s:%s" % [key, c.to_html()]
	if not _shot_cache.has(k):
		_shot_cache[k] = DarkRelay.glow_mat(c, energy)
	return _shot_cache[k]


## Turns the minion shot along its flight and lifts the cannon's shell on
## its arc. `d` is how far it still has to go.
func _pose_minion_shot(to: Vector3, d: float) -> void:
	if _start_dist < 0.0:
		_start_dist = maxf(d, 0.01)
	var lift := 0.0
	var slope := 0.0
	if _look == "cannon":
		var p := clampf(1.0 - d / _start_dist, 0.0, 1.0)
		lift = sin(PI * p) * SHELL_ARC
		slope = cos(PI * p) * PI * SHELL_ARC / _start_dist
	_visual.position = Vector3(0, lift, 0)
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length_squared() < 0.0001:
		return
	var dir := flat.normalized()
	if _look != "strafe":  # hers fly level out of the barrel
		dir.y = (to.y / maxf(flat.length(), 0.01)) + slope
	_visual.basis = Basis.looking_at(dir.normalized(), Vector3.UP)


func _process(delta: float) -> void:
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = global_position
	_advance_shot(delta)
	AirlockKit.effect_origin = previous


func _advance_shot(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive or (follow_up and not target.targetable):
		queue_free()
		return
	var aim: Vector3 = target.global_position + Vector3(0, 1.0, 0)
	var to := aim - global_position
	var d := to.length()
	var step := speed * delta
	var landing := d <= step + HIT_MARGIN
	var next := aim if landing else global_position.move_toward(aim, step)
	if not AirlockKit.clip(global_position, next).is_equal_approx(next):
		queue_free()
		return
	# An enemy Oort's orbiting shard stops a Voyager's attack (and breaks).
	if not OrbitBelt.belts.is_empty():
		if (belt_stopped and OrbitBelt.stops_drawn(target, global_position, next)) if visual_only \
				else OrbitBelt.blocks_attack(source, target, global_position, next):
			queue_free()
			return
	if landing and belt_stopped:
		queue_free()
		return
	if landing:
		if target is RelayBeast and not target.targetable:
			queue_free()
			return
		if splash_radius > 0.0:
			_splash_fx()
		if _look == "epoch":
			EpochFx.attack_hit(target, source if is_instance_valid(source) else null)
			AttackFx.hit(target, _rec, source if is_instance_valid(source) else null, to)
		elif _look == "voyager":
			AttackFx.hit(target, _rec, source if is_instance_valid(source) else null, to)
			Audio.play_attack_hit(target, _rec)
		elif _look == "strafe":
			if AbilityFx.enabled() and AbilityFx.viewer_sees(target):
				StrafeGuns.hit(_visual, GunShots.landing(_visual.global_position, target), to)
		elif _look == "bolt" and AbilityFx.enabled() and Game.world != null and AbilityFx.viewer_sees(target):
			NpcFx.hit(Game.world, target.global_position, color, 0.5 + 0.1 * maxi(ramp_stage, 0))
		if visual_only or lost:
			queue_free()
			return
		var src = source if (source != null and is_instance_valid(source)) else null
		var was_source = Unit.pending_source
		Unit.pending_source = "double_shot" if follow_up else "attack"
		Unit.pending_crit = Crits.ATTACK if crit else Crits.NONE
		var blocked_by_stasis: bool = target.in_stasis()
		var can_parry: bool = target.can_parry_hit(src)
		var dealt: float = target.take_damage(damage, src, damage_type) if follow_up else ItemPassivesA.attack_hit(src, target, damage, damage_type)
		Unit.pending_crit = Crits.NONE
		if follow_up and dealt > 0.0 and src is Champion and is_instance_valid(target):
			LoreBondsT.second_round(src, target)
		if src != null and not follow_up and not blocked_by_stasis and not (can_parry and target.parry_time <= 0.0):
			if empower_ability != null and "_empower_landing" in src:
				src._empower_landing.push_front(empower_ability)
			if charged_bonus > 0.0 and src is Champion:
				src._charged_bonus = charged_bonus
			src._on_attack_landed(target, dealt)
			if not gemini_attack.is_empty():
				GeminiKit.landed(src, target, gemini_attack)
			if pad_slow != null and dealt > 0.0:
				LaunchpadKit.passive_slow(src, target, pad_slow)
			if strafe_gun != "":
				StrafeKit.landed(src, target, strafe_gun, strafe_true_shot)
			if not echoes.is_empty():
				src.spawn_echoes(target, damage, echoes)
		Unit.pending_source = was_source
		if splash_radius > 0.0:
			_splash(src)
		queue_free()
	else:
		if not _trailed and not _rec.is_empty() and _visual.visible:  # hidden while still in the gun or the hand
			_trailed = true
			AttackFx.trail(_visual, _rec)
			AttackFx.loosed(_rec, source, to)
		if _look == "voyager":
			if Vector2(to.x, to.z).length_squared() > 0.0001:
				_visual.basis = Basis.looking_at(-to.normalized(), Vector3.UP)
		elif _visual != null:
			_pose_minion_shot(to, d)
		var before := global_position
		global_position += to / d * step
		# An enemy Scaffold Wall or Dry Dock ring stops the shot.
		if not Construct.barriers.is_empty() and source != null and is_instance_valid(source) and not source.is_structure \
				and Construct.blocks(source.team, before, global_position, visual_only, true):
			Construct.spark_at(global_position, color)
			queue_free()
		elif not KitZone.active.is_empty() and source != null and is_instance_valid(source) and not source.is_structure \
				and KitZone.shot_stopped(source.team, before, global_position, damage, visual_only, true):
			Construct.spark_at(global_position, color)
			queue_free()


## A tower bolt at the ramp cap: hits the other enemy Voyagers, pets and
## minions within splash_radius of the target for splash_share of its damage
## (structures, wards and monsters are left out).
func _splash(src) -> void:
	if src == null or splash_share <= 0.0:
		return
	var at: Vector3 = target.global_position
	var team: int = src.team
	for u in Game.enemies_of(team):
		if u == target or u.is_structure or u.is_ward or u.is_monster or u.team == Game.TEAM_NEUTRAL:
			continue
		if Game.flat_dist(at, u.global_position) > splash_radius + u.radius:
			continue
		u.take_damage(damage * splash_share, src, damage_type)


## The splash's look and sound, where the bolt lands (online too: the
## client's visual copy of the bolt lands at the same spot).
func _splash_fx() -> void:
	var at: Vector3 = target.global_position
	Game.emit_fx("tower_splash", target, Vector3(at.x, 0.0, at.z), {"radius": splash_radius, "source": source})
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 0.8)
	if root == null:
		return
	var hot := color.lerp(Color(1.0, 0.95, 0.85), 0.5)
	AbilityFx.shock_ring(root, Vector3.ZERO, hot, splash_radius, 0.45, 0.16)
	AbilityFx.shock_ring(root, Vector3.ZERO, color, splash_radius * 0.7, 0.35, 0.08)
	AbilityFx.flash(root, Vector3(0, 1.0, 0), hot, 2.2, 0.3)
	AbilityFx.nova(root, Vector3(0, 0.4, 0), color, splash_radius * 0.6, 0.35)
