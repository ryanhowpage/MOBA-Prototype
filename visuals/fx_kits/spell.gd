extends FxKit
## The ten utility spells (data/spells/). One kit serves them all: every hook
## goes by the spell's id, the part of its recipe key after "spell:". A buff
## (help) or a hit reaches here just before the cast that sent it (acted).
## Relay Transit's far gate is in visuals/teleport_marker.gd.

const STEEL := Color("5A6072")
const CASE := Color("E9EEF2")
const HAZARD := Color("E8B21E")

## [ragged edge, body, heart], for FlameFx and the ribbons.
const JET := ["0E56C8", "35C8FF", "EFFFFF"]
const THERMITE := ["E0560A", "FFC02E", "FFFBEA"]


func _init() -> void:
	motes = false
	plain = false


static func id_of(rec: Dictionary) -> String:
	return str(rec.key).get_slice(":", 1)


## The spells that go off at their caster. The rest draw in acted(), help()
## and hit(), where they know who they reached.
func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match id_of(rec):
		"barrier_pulse":
			_pulse(root, rec)
		"field_medkit":
			_case(root, rec, sc)
		"jammer", "salvage_claw", "thermite_tag":
			# The throw: a kick of light at the caster's hands.
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), [[_ring(0.5 * sc, 1.0 * sc), 0.0, 0.14]], 0.3, {"swell": Vector2(0.4, 1.3), "taper": 0.0})
			PuffFx.burst(root, STEEL, Color(rec.color).lerp(Color.WHITE, 0.4), PuffFx.ring(5, 0.35 * sc, 0.5 * sc, 1.0, 0.4), 0.4, 0.35)
		"revive":
			_revive(root, rec, sc)
		"sprint_jets":
			_ignite(root, rec, sc)
		"system_purge":
			_purge(root, rec, sc)
		"jump_drive", "relay_transit":
			# Light winds up the body and closes over the head.
			StrandFx.up(root, StrandFx.helix(1.25, 0.25), StrandFx.tint(rec.color), [[Transform3D(Basis.from_scale(Vector3(0.95, 2.1, 0.95) * sc), Vector3.ZERO), 0.0, 0.2],
				[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.95, 2.1, 0.95) * sc), Vector3.ZERO), 0.0, 0.2]], 0.45, {"draw_time": 0.12, "spin": 6.0})


func warm_extra(target: Node3D, rec: Dictionary) -> void:
	match id_of(rec):
		"jammer":
			_jam(target, rec, 1.0, target, null)
		"salvage_claw":
			# The claw starts above the camera and the charge starts hidden.
			_claw(target, rec, 1.0, null).custom_step(0.2)
		"thermite_tag":
			_stick(target, rec, 1.0, Vector3.RIGHT, 0.0).custom_step(0.1)
		"barrier_pulse", "field_medkit":
			help(target, rec, 1.0, target, null)
		"jump_drive":
			# _jump places both ends on the live map.
			_fold(target, rec, 1.0, Vector3.RIGHT, true)
			_fold(target, rec, 1.0, Vector3.RIGHT, false)
			_streak(target, rec, 1.0, Vector3.RIGHT, 2.0)
		"relay_transit":
			var gate := TransitGate.raise(target, target, 4.0, rec.color, rec.accent)
			gate._process(0.4)  # Raise the hidden horns before the single draw.
		"sprint_jets":
			_jets(target, rec, 1.0, 3.0)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	if _unseen(u):
		# Nothing where a hidden caster stands (stealth, a cloud, fog). A jump
		# has two ends, and _jump() looks at each.
		root.visible = false
		if id_of(rec) != "jump_drive" or u.get("stealthed") == true:
			return
	match id_of(rec):
		"jump_drive":
			_jump(ev, u, rec, sc)
		"relay_transit":
			var gate := TransitGate.raise(root.get_parent(), u, float(ev.get("dl", 4.0)), rec.color, rec.accent, sc)
			gate.position = root.position
			gate.with_champ = true
		"sprint_jets":
			var on := AbilityFx.attach_root(u, clampf(float(ev.get("dur", 3.0)), 0.5, 4.0))
			if on != null:
				_jets(on, rec, sc, clampf(float(ev.get("dur", 3.0)), 0.5, 4.0))


## Whether `u` is an enemy the viewer's team can't see now.
static func _unseen(u) -> bool:
	var vt := Game.viewer_team()
	return vt >= 0 and not Game.can_see(vt, u)


static func _landing(ev: Dictionary, u) -> Vector3:
	return Vector3(float(ev.get("x", u.global_position.x)), 0, float(ev.get("z", u.global_position.z)))


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match id_of(rec):
		"barrier_pulse":
			_barrier(root, rec, sc)
			if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src) and AbilityFx.viewer_sees(u):
				StrandFx.cord(src, u, 0.45, StrandFx.tint(rec.color), [], 0.22)
		"field_medkit":
			_heal(root, rec, sc)
			if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src) and AbilityFx.viewer_sees(u):
				StrandFx.cord(src, u, 0.7, StrandFx.tint(rec.color), [], 0.26)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	# Everything here stands on the deck; `root` hangs at the target's chest.
	var foot := Node3D.new()
	foot.position.y = -1.0 * sc
	root.add_child(foot)
	match id_of(rec):
		"jammer":
			_jam(foot, rec, sc, u, src)
		"salvage_claw":
			_claw(foot, rec, sc, src)
		"thermite_tag":
			_tag(rec, sc, u, src)


# ------------------------------------------------------------ Barrier Pulse

## A wall of hard light rolls out over the deck, ring after ring, as far as the
## shield reaches (8 m).
func _pulse(root: Node3D, rec: Dictionary) -> void:
	var colors := _glass(rec.color)
	for i in 4:
		var r := 1.6 + 2.0 * i
		var n := 8 + 5 * i
		PaneFx.up(root, PaneFx.panel(), colors, PaneFx.ring(n, r, Vector2(TAU * r / n * 0.9, 1.25 - 0.24 * i), 0.18, 0.07 * i, 0.0, 0.4 * i), 0.42,
			{"tiles": 3.0, "glass": 0.16, "snap": 0.12, "leave": 0.7, "edge": 0.8})
	PaneFx.pool(root, rec.color, 3.0, 0.5, 0.18)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), [[_ring(7.7, 0.12), 0.0, 0.3]], 0.55, {"swell": Vector2(0.12, 1.0), "taper": 0.0})


## The barrier closing around one ally, tile by tile.
func _barrier(root: Node3D, rec: Dictionary, sc: float) -> void:
	var colors := _glass(rec.color)
	PaneFx.up(root, PaneFx.hex(), colors, PaneFx.dome(1.12 * sc, 0.62 * sc, Vector3(0, 0.12, 0), 0.22, 0.05, 1.5), 1.45,
		{"unfold": 1.0, "gather": 0.7, "glass": 0.10, "edge": 0.75, "leave": 0.4})
	PaneFx.pool(root, rec.color, 1.3 * sc, 0.8, 0.4)
	AbilityFx.particles(root, {"tex": "hex", "col": rec.color, "amount": 10, "once": true, "life": 0.7, "speed": 1.4, "size": 0.12,
		"ring": [0.9 * sc, 1.1 * sc], "dir": Vector3.UP, "spread": 12.0})


# ------------------------------------------------------------- Field Medkit

## A field case thumps down beside the caster, its lid swings up and repair
## light pours out.
func _case(root: Node3D, rec: Dictionary, sc: float) -> void:
	var box := Node3D.new()
	root.add_child(box)
	box.position = Vector3(0.95 * sc, 0.0, 0.75 * sc)
	box.rotation.y = -0.45
	var wide := 0.85 * sc
	GearFx.prop(box, _case_body(), CASE, _sized(wide))
	GearFx.prop(box, _case_trim(), STEEL, _sized(wide))
	var lid := Node3D.new()
	box.add_child(lid)
	lid.position = Vector3(0, 0.34, -0.30) * wide
	GearFx.prop(lid, _case_lid(), CASE, _sized(wide))
	GearFx.prop(lid, _cross(), rec.color, Transform3D(Basis.from_scale(Vector3.ONE * wide), Vector3(0, 0.085, 0.30) * wide), 1.4, rec.color)
	var tw := box.create_tween()
	tw.tween_property(box, "scale", Vector3.ONE, 0.12).from(Vector3(0.3, 0.3, 0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lid, "rotation:x", -1.9, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.75)
	tw.tween_property(box, "scale", Vector3.ONE * 0.01, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_callback(box.queue_free)
	RayFx.light(box, StrandFx.tint(rec.color), [RayFx.column(Vector3(0, 0.3 * wide, 0), 0.75 * wide, 1.9 * sc, 0.2)], 0.8, {"tip": 0.9, "flow": -5.0, "foot": 0.02})
	AbilityFx.particles(box, {"tex": "plus", "col": rec.color, "amount": 8, "once": true, "life": 0.8, "speed": 2.2, "size": 0.16,
		"dir": Vector3.UP, "spread": 24.0, "pos": Vector3(0, 0.4 * wide, 0)})
	PuffFx.burst(box, STEEL, CASE, PuffFx.ring(7, 0.45 * wide, 0.4 * sc, 1.3, 0.2), 0.45, 0.4)


## Repair light winding up a healed ally, with crosses rising through it.
func _heal(root: Node3D, rec: Dictionary, sc: float) -> void:
	var glow := StrandFx.tint(rec.color)
	var turns := []
	for i in 2:
		turns.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.8, 2.0, 0.8) * sc), Vector3(0, 0.08, 0)), 0.05 * i, 0.2])
	StrandFx.up(root, StrandFx.helix(1.5, 0.75), glow, turns, 1.15, {"draw_time": 0.45, "spin": 1.6, "beads": 3.0, "bead_speed": 1.4})
	var signs := []
	for i in 4:
		var a := TAU * i / 4.0 + 0.6
		signs.append([StrandFx.facing(Vector3(sin(a) * 0.95 * sc, (0.35 + 0.35 * RiseFx.odd(i)) * sc, cos(a) * 0.95 * sc), (0.34 + 0.12 * RiseFx.odd(i + 5)) * sc), 0.12 + 0.13 * i, 0.10])
	StrandFx.up(root, StrandFx.sign_of("medkit_cross", _cross_corners()), glow, signs, 0.75, {"climb": 1.5, "taper": 0.0})
	PaneFx.pool(root, rec.color, 1.2 * sc, 0.9, 0.4)
	AbilityFx.particles(root, {"tex": "dot", "col": rec.color, "amount": 16, "once": true, "life": 0.9, "speed": 1.8, "size": 0.09,
		"ring": [0.4 * sc, 0.9 * sc], "dir": Vector3.UP, "spread": 8.0})


# ------------------------------------------------------------------ Jammer

## Three jamming masts slam down around the target and lightning cages it.
## The slow and the jam are StatusFx's for as long as they last.
func _jam(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var r := 1.15 * sc
	var tips := []
	var masts := Node3D.new()
	root.add_child(masts)
	for i in 3:
		var a := PI + TAU * i / 3.0
		var side := Vector3(sin(a), 0, cos(a))
		var tall := 1.45 * sc * (1.0 - 0.3 * maxf(side.z, 0.0))
		var m := Node3D.new()
		masts.add_child(m)
		m.position = side * r
		m.basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.16)
		GearFx.prop(m, _mast(), STEEL, _sized(tall))
		GearFx.prop(m, _mast_coils(), rec.color, _sized(tall), 1.8, rec.color)
		tips.append(side * r * 1.18 + Vector3(0, tall, 0))
		var late := 0.04 * i
		var tw := m.create_tween()
		m.position.y = 2.4
		tw.tween_interval(late)
		tw.tween_property(m, "position:y", 0.0, 0.1).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.78)
		tw.tween_property(m, "position:y", -tall * 1.1, 0.18).set_ease(Tween.EASE_IN)
	var mid := Vector3(0, 1.0 * sc, 0)
	var bolts := []
	for i in 3:
		bolts.append([tips[i], tips[(i + 1) % 3], 0.4 * sc, 0.14])
		bolts.append([tips[i], mid + Vector3(0, 0.25 * (i - 1), 0), 0.45 * sc, 0.16 + 0.05 * i])
	ArcFx.strike(root, StrandFx.tint(rec.color), bolts, 0.75, 0.25)
	ArcFx.strike(root, StrandFx.tint(rec.accent), ArcFx.crawl(4, 1.5 * sc, 0.32, 0.3, 0.14), 0.5, 0.4)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.accent), [[_ring(1.35 * sc, 0.5 * sc), 0.16, 0.16], [_ring(1.35 * sc, 1.05 * sc), 0.3, 0.14], [_ring(1.35 * sc, 1.6 * sc), 0.44, 0.12]], 0.4,
		{"swell": Vector2(1.0, 0.35), "taper": 0.0, "wriggle": 0.12, "wriggle_size": 3.0})
	PuffFx.burst(root, Color("4A4452"), Color(rec.color).lerp(Color.WHITE, 0.5), PuffFx.ring(7, r, 0.5 * sc, 0.9, 0.2, 0.1), 0.5, 0.4)
	PaneFx.pool(root, rec.color, 1.5 * sc, 0.9, 0.45)
	if AbilityFx._ok(src) and AbilityFx.viewer_sees(src) and AbilityFx.viewer_sees(u):
		ArcFx.link(src, u, StrandFx.tint(rec.color), 0.22, 0.4)


# -------------------------------------------------------------- Jump Drive

## Folds shut where the Voyager left, throws a streak across, and snaps open
## around them where they land.
func _jump(ev: Dictionary, u, rec: Dictionary, sc: float) -> void:
	var to := _landing(ev, u)
	var from: Vector3 = ev.get("left", JumpTrail.left_from(u, to))
	var way := to - from
	var far := way.length()
	# Each end shows only where the viewer sees the ground, and neither points
	# at the other when that one is in the fog.
	var sees_to: bool = Game.viewer_sees_landing(u.team, to)
	var reach := float(ev.get("rng", preload("res://data/spells/jump_drive.tres").cast_range))
	var sees_from: bool = far > 0.6 and far <= reach + 0.75 and Game.viewer_sees_landing(u.team, from)
	if sees_to and sees_from and _unseen(u):
		return  # both ends in plain sight and still unseen: it is stealthed
	way = way / far if far > 0.3 and sees_to and sees_from else Vector3.RIGHT
	if sees_to:
		var here := AbilityFx.spawn_root(to, 1.1)
		if here != null:
			_fold(here, rec, sc, way, true)
	var there := AbilityFx.spawn_root(from, 1.1) if sees_from else null
	if there == null:
		return
	_fold(there, rec, sc, way, false)
	if sees_to:
		_streak(there, rec, sc, way, far)


func _streak(there: Node3D, rec: Dictionary, sc: float, way: Vector3, far: float) -> void:
	var up := Vector3(0, 1.0 * sc, 0)
	RayFx.light(there, StrandFx.tint(rec.color), [[up, way * far, 0.75 * sc, 0.0]], 0.34, {"flow": -14.0, "tip": 0.1, "foot": 0.1})
	var lines := []
	for i in 5:
		var off := way.cross(Vector3.UP) * (0.55 * (RiseFx.odd(i * 3) - 0.5)) + Vector3(0, 0.5 + 0.28 * i, 0) * sc
		lines.append([Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1, far * (0.55 + 0.4 * RiseFx.odd(i)), 1)), off + way * far * 0.15 * RiseFx.odd(i + 7)), 0.02 * i, 0.10])
	StrandFx.up(there, StrandFx.line(), StrandFx.tint(rec.accent), lines, 0.45, {"draw_time": 0.1})


## One end of the jump: a gate of light standing across the way, that opens
## (or collapses), with splinters of folded space around it.
static func departure(at: Vector3) -> void:
	var root := AbilityFx.spawn_root(at, 1.1)
	if root != null:
		_fold(root, FxCatalog.recipe("spell:jump_drive"), 1.0, Vector3.RIGHT, false)


static func _fold(root: Node3D, rec: Dictionary, sc: float, way: Vector3, opens: bool) -> void:
	var tilt := Basis(Quaternion(Vector3.UP, way))
	var mid := Vector3(0, 1.0 * sc, 0)
	var glow := StrandFx.tint(rec.color)
	var swell := Vector2(0.25, 1.0) if opens else Vector2(1.0, 0.12)
	StrandFx.up(root, StrandFx.hoop(), glow, [[Transform3D(tilt * Basis.from_scale(Vector3.ONE * 1.25 * sc), mid), 0.0, 0.30],
		[Transform3D(tilt * Basis.from_scale(Vector3.ONE * 0.95 * sc), mid + way * 0.25), 0.04, 0.16],
		[Transform3D(tilt * Basis.from_scale(Vector3.ONE * 0.95 * sc), mid - way * 0.25), 0.04, 0.16]], 0.75, {"swell": swell, "taper": 0.0, "spin": 0.0, "wriggle": 0.05})
	# Lightning crosses the open gate, from rim to rim.
	var bolts := []
	for i in 6:
		var a := TAU * i / 6.0
		var b := a + 1.7 + 1.2 * RiseFx.odd(i)
		bolts.append([mid + tilt * Vector3(cos(a), 0, sin(a)) * 1.2 * sc, mid + tilt * Vector3(cos(b), 0, sin(b)) * 1.2 * sc, 0.35 * sc, 0.03 * i])
	ArcFx.strike(root, StrandFx.tint(rec.accent), bolts, 0.5, 0.3)
	PaneFx.up(root, PaneFx.shard(), [Color(glow[0]).darkened(0.3), rec.color, rec.accent], PaneFx.splinters(12 if opens else 8, mid, 0.55 * sc, 0.02), 0.75,
		{"unfold": 1.0, "fly": 5.0 if opens else 2.2, "glass": 0.5, "mirror": 0.6})
	PaneFx.pool(root, rec.color, 1.5 * sc, 0.6, 0.5)
	if opens:
		AbilityFx.flash(root, mid, rec.color, 1.3 * sc, 0.16)
		PuffFx.burst(root, Color("453E66"), Color(rec.color).lerp(Color.WHITE, 0.45), PuffFx.ring(8, 0.6 * sc, 0.55 * sc, 1.9, 0.2), 0.5, 0.35)


# ------------------------------------------------------------------ Revive

## Golden petals of light unfold off the Voyager as they stand up again.
func _revive(root: Node3D, rec: Dictionary, sc: float) -> void:
	var colors := [Color("B4741A"), Color("FFD36A"), Color("FFFBEA")]
	RayFx.light(root, colors, [RayFx.column(Vector3.ZERO, 1.7 * sc, 9.0)], 0.95, {"floor": 1.6 * sc, "flow": 5.0})
	PaneFx.up(root, PaneFx.sail(), colors, PaneFx.ring(6, 0.75 * sc, Vector2(0.95, 2.1) * sc, 0.38, 0.12, 0.03), 1.25, {"glass": 0.24, "snap": 0.3, "leave": 0.45})
	PaneFx.up(root, PaneFx.sail(), colors, PaneFx.ring(7, 1.15 * sc, Vector2(0.8, 1.25) * sc, 0.75, 0.24, 0.03, 0.45), 1.05, {"glass": 0.2, "snap": 0.3, "leave": 0.45})
	var glow := StrandFx.tint(rec.accent)
	StrandFx.up(root, StrandFx.helix(1.25, 0.6), [colors[0], colors[1], colors[2]], [[Transform3D(Basis.from_scale(Vector3(0.95, 2.6, 0.95) * sc), Vector3.ZERO), 0.1, 0.2],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.95, 2.6, 0.95) * sc), Vector3.ZERO), 0.1, 0.2]], 1.1, {"draw_time": 0.5, "spin": 1.2})
	StrandFx.up(root, StrandFx.hoop(), glow, [[_ring(1.9 * sc, 0.12), 0.0, 0.24], [_ring(1.3 * sc, 0.4), 0.18, 0.16]], 0.7, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "climb": 0.5})
	AbilityFx.particles(root, {"tex": "star", "col": colors[1], "amount": 18, "once": true, "life": 1.1, "speed": 2.6, "size": 0.16,
		"ring": [0.3 * sc, 1.1 * sc], "dir": Vector3.UP, "spread": 14.0, "spin": true})


# ------------------------------------------------------------ Salvage Claw

## A yard claw drops on its cable, bites shut on the target and tears a load
## of scrap out of it on the way back up.
func _claw(root: Node3D, rec: Dictionary, sc: float, src) -> Tween:
	var claw := Node3D.new()
	root.add_child(claw)
	var size := 1.0 * sc
	var low := 0.75 * sc
	GearFx.prop(claw, _carriage(), STEEL, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, 1.15 * size, 0)))
	GearFx.prop(claw, _carriage_bands(), HAZARD, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, 1.15 * size, 0)))
	StrandFx.up(claw, StrandFx.line(), [Color("22242C"), Color("6C7282"), Color("D6DCE8")], [[Transform3D(Basis.from_scale(Vector3(1, 9, 1)), Vector3(0, 1.6 * size, 0)), 0.0, 0.16]], 2.0, {"braid": 40.0})
	var jaws: Array[Node3D] = []
	for i in 4:
		var hang := Node3D.new()
		claw.add_child(hang)
		hang.basis = Basis(Vector3.UP, PI / 4.0 + TAU * i / 4.0)
		var jaw := Node3D.new()
		hang.add_child(jaw)
		jaw.position = Vector3(0, 1.15 * size, 0.2 * size)
		# A jaw stands on its hinge: hang it upside down, biting inward.
		GearFx.prop(jaw, GearFx.jaw(), HAZARD if i % 2 == 0 else STEEL, Transform3D(Basis(Vector3.BACK, PI) * Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
		jaw.rotation.x = -0.75
		jaws.append(jaw)
	claw.position.y = 6.0
	var tw := claw.create_tween()
	tw.tween_property(claw, "position:y", low, 0.13).set_ease(Tween.EASE_IN)
	for j in jaws:
		tw.parallel().tween_property(j, "rotation:x", 0.06, 0.07).set_delay(0.11).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.28)
	tw.tween_property(claw, "position:y", low + 0.25, 0.1)
	tw.tween_property(claw, "position:y", 9.0, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var at := Vector3(0, 1.0 * sc, 0)
	var opts := {"out": 3.6, "up": 4.2, "size": 0.26 * sc, "life": 0.9, "delay": 0.17, "heat": 0.5}
	TossFx.fling(root, TossFx.shard(), STEEL, rec.color, 9, at, opts)
	TossFx.fling(root, GearFx.nut(), Color("8C93A4"), rec.accent, 6, at, {"out": 2.8, "up": 5.0, "size": 0.2 * sc, "life": 0.9, "delay": 0.17, "heat": 0.35})
	AbilityFx.particles(root, {"tex": "spark", "col": rec.color, "amount": 18, "once": true, "life": 0.4, "speed": 6.0, "size": 0.09,
		"pos": at, "sphere": 0.35 * sc, "spread": 180.0, "gravity": Vector3(0, -9, 0)})
	PuffFx.burst(root, Color("4B4538"), Color("B9AE94"), PuffFx.ring(9, 0.8 * sc, 0.65 * sc, 2.0, 0.2, 0.13), 0.6, 0.5)
	PaneFx.pool(root, rec.color, 1.4 * sc, 0.5, 0.35)
	# The best of the load goes to whoever called the claw.
	if AbilityFx._ok(src) and AbilityFx.viewer_sees(src):
		var home: Vector3 = src.global_position - root.global_position
		home.y = 0.0
		if home.length() > 0.5:
			TossFx.fling(root, GearFx.cog(), HAZARD, rec.accent, 4, at + Vector3(0, 0.6, 0), {"out": home.length() * 1.5, "up": 4.0, "size": 0.16 * sc, "life": 0.75, "delay": 0.3, "aim": home.normalized(), "heat": 0.6, "deck": 0.2})
	return tw


# ------------------------------------------------------------- Sprint Jets

## The jets light: a ring of blue fire and dust kicked off the deck.
func _ignite(root: Node3D, rec: Dictionary, sc: float) -> void:
	FlameFx.light(root, JET, FlameFx.ring(7, 0.55 * sc, 0.5 * sc, 0.95 * sc), 0.32)
	PuffFx.burst(root, Color("4A5262"), Color("C9E4EC"), PuffFx.ring(9, 0.5 * sc, 0.7 * sc, 2.6, 0.25), 0.6, 0.5)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), [[_ring(1.4 * sc, 0.15), 0.0, 0.2]], 0.35, {"swell": Vector2(0.3, 1.0), "taper": 0.0})


## Two thrusters burning at the Voyager's heels until the speed runs out.
func _jets(on: Node3D, rec: Dictionary, sc: float, secs: float) -> void:
	GearFx.tie(on)
	var tongues := []
	for side in [-1.0, 1.0]:
		var back := Vector3(side * 0.10, -0.10, -1.0).normalized()
		var at := Vector3(side * 0.24, 0.34, -0.22) * sc
		tongues.append([at, 0.62 * sc, 1.85 * sc, 0.0, back])
		tongues.append([at, 0.40 * sc, 1.15 * sc, 0.0, back])
	var fire := FlameFx.light(on, JET, tongues, 60.0, Vector2.ZERO, false)
	fire.mat.set_shader_parameter("speed", 1.8)
	# Streaks and hot air left hanging where they ran.
	var trail := AbilityFx.particles(on, {"tex": "spark", "col": rec.color, "amount": 26, "life": 0.5, "speed": 1.2, "size": 0.08,
		"pos": Vector3(0, 0.35, -0.5) * sc, "sphere": 0.25 * sc, "world": true, "spread": 40.0, "dir": Vector3.UP})
	var haze := AbilityFx.particles(on, {"tex": "smoke", "col": Color("7FC9E6", 0.18), "add": false, "amount": 22, "life": 0.6, "speed": 0.5, "size": 0.6 * sc,
		"grow": 1.8, "pos": Vector3(0, 0.3, -0.7) * sc, "sphere": 0.12, "world": true, "spread": 60.0})
	# Burns lower as the speed fades out.
	var tw := fire.create_tween()
	tw.tween_method(func(v: float) -> void: fire.mat.set_shader_parameter("power", v), 1.0, 0.75, secs * 0.6)
	tw.tween_method(func(v: float) -> void: fire.mat.set_shader_parameter("power", v), 0.75, 0.0, secs * 0.35)
	tw.tween_callback(func() -> void:
		trail.emitting = false
		haze.emitting = false)


# ------------------------------------------------------------ System Purge

## A white scan runs up the body and everything bad breaks off it like a shell.
func _purge(root: Node3D, rec: Dictionary, sc: float) -> void:
	var white := StrandFx.tint(rec.accent)
	var mid := Vector3(0, 1.0 * sc, 0)
	StrandFx.up(root, StrandFx.hoop(), white, [[_ring(0.95 * sc, 0.1), 0.0, 0.30], [_ring(0.95 * sc, 0.1), 0.10, 0.18], [_ring(0.95 * sc, 0.1), 0.20, 0.12]], 0.5, {"climb": 4.4 * sc, "taper": 0.0, "swell": Vector2(1.0, 0.8)})
	RayFx.light(root, white, [RayFx.column(Vector3.ZERO, 1.5 * sc, 3.4 * sc)], 0.6, {"floor": 1.2 * sc, "flow": -8.0, "tip": 0.6})
	# The clean shell flashes shut...
	PaneFx.up(root, PaneFx.hex(), [Color("7FB8C8"), Color(rec.accent), Color.WHITE], PaneFx.dome(1.0 * sc, 0.55 * sc, Vector3(0, 0.1, 0), 0.14, 0.0, 1.7), 0.42, {"unfold": 1.0, "glass": 0.10, "leave": 0.6, "edge": 0.8})
	# ...and the corruption flies off in dark, dying shards.
	PaneFx.up(root, PaneFx.shard(), [Color("1A0A1E"), Color("5A1038"), Color("FF4F8A")], PaneFx.splinters(18, mid, 0.72 * sc, 0.14, 0.45), 0.9, {"unfold": 1.0, "fly": 5.5, "glass": 0.8, "edge": 0.8})
	PuffFx.burst(root, Color("1E1626"), Color("5C4A66"), PuffFx.ring(8, 0.5 * sc, 0.6 * sc, 2.2, 0.8, 0.14), 0.6, 0.5)
	AbilityFx.particles(root, {"tex": "square", "col": Color.WHITE, "amount": 16, "once": true, "life": 0.7, "speed": 3.0, "size": 0.09,
		"ring": [0.3 * sc, 0.8 * sc], "dir": Vector3.UP, "spread": 10.0})


# ------------------------------------------------------------ Thermite Tag

## A thermite charge sails over, sticks to the target and burns white-hot. The
## slow burn after it is StatusFx's.
func _tag(rec: Dictionary, sc: float, u, src) -> void:
	var on := AbilityFx.attach_root(u, 1.6)
	if on == null:
		return
	GearFx.tie(on)
	var fly := 0.0
	var side := Vector3(-0.3, 0, 0.2)
	if AbilityFx._ok(src) and AbilityFx.viewer_sees(src):
		fly = 0.13
		var from: Vector3 = src.global_position + Vector3(0, 1.2, 0)
		var to: Vector3 = u.global_position + Vector3(0, 1.1 * sc, 0)
		side = from - to
		_throw(rec, from, to, fly)
	_stick(on, rec, sc, side, fly)


func _stick(on: Node3D, rec: Dictionary, sc: float, side: Vector3, fly: float) -> Tween:
	side.y = 0.0
	# `on` turns with the target; keep the charge on the side it came from.
	var at: Vector3 = on.global_basis.inverse() * (side.normalized() * 0.42 * sc) + Vector3(0, 1.1 * sc, 0)
	var puck := Node3D.new()
	on.add_child(puck)
	puck.position = at
	puck.basis = Basis(Quaternion(Vector3.UP, Vector3(at.x, 0.15, at.z).normalized()))
	GearFx.prop(puck, _charge(), STEEL, _sized(0.34 * sc))
	GearFx.prop(puck, _charge_core(), rec.color, _sized(0.34 * sc), 3.0, rec.accent)
	puck.visible = false
	var tw := puck.create_tween()
	tw.tween_interval(fly)
	tw.tween_callback(func() -> void: puck.visible = true)
	tw.tween_interval(1.1)
	tw.tween_property(puck, "scale", Vector3.ONE * 0.01, 0.2)
	var tongues := [[at, 1.05 * sc, 1.95 * sc, fly], [at + Vector3(0.12, 0, 0), 0.6 * sc, 1.25 * sc, fly + 0.05], [at - Vector3(0.14, 0.05, 0), 0.6 * sc, 1.05 * sc, fly + 0.08]]
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		tongues.append([Vector3(sin(a) * 0.55, 0.0, cos(a) * 0.55) * sc, 0.62 * sc, (0.85 if cos(a) > 0.2 else 1.45) * sc, fly + 0.12 + 0.03 * i])
	FlameFx.light(on, THERMITE, tongues, 1.0)
	SprayFx.burst(on, MoltenFx.drop(), 18, at, 0.1, 3.0, 4.6, 0.10 * sc, 0.8,
		{"cold": Color("3A2620"), "hot": Color("FFE9A0"), "splat": 1.0, "glow": 3.2, "cool": 0.6}, Vector3.ZERO, fly)
	AbilityFx.particles(on, {"tex": "spark", "col": Color("FFF0B8"), "amount": 34, "life": 0.45, "speed": 5.5, "size": 0.07,
		"pos": at, "sphere": 0.06, "dir": Vector3.UP, "spread": 50.0, "gravity": Vector3(0, -7, 0)})
	PuffFx.burst(on, Color("5A4E46"), Color("F2E6D4"), [[at, Vector3(0.3, 1.6, 0), 0.7 * sc, fly + 0.05], [at, Vector3(-0.4, 1.9, 0.1), 0.8 * sc, fly + 0.2], [at, Vector3(0.1, 2.2, -0.3), 0.9 * sc, fly + 0.35]], 1.0, 0.35)
	return tw


## The charge in the air, spitting sparks.
func _throw(rec: Dictionary, from: Vector3, to: Vector3, secs: float) -> void:
	var shot := AbilityFx.spawn_root(from, secs + 0.25)
	if shot == null:
		return
	GearFx.prop(shot, _charge(), STEEL, Transform3D(Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 0.36), Vector3.ZERO))
	shot.add_child(AbilityFx.sprite(rec.color, 0.9, "dot", Vector3.ZERO))
	AbilityFx.particles(shot, {"tex": "spark", "col": rec.accent, "amount": 20, "life": 0.25, "speed": 1.5, "size": 0.08, "world": true, "sphere": 0.05, "spread": 180.0})
	var tw := shot.create_tween()
	tw.tween_property(shot, "global_position", to, secs)
	tw.tween_callback(shot.hide)


# ------------------------------------------------------------------ pieces

## A flat ring `r` wide at height `y`.
static func _ring(r: float, y: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0))


static func _sized(s: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)


## Hard light in one hue: [shade, body, edge].
static func _glass(c: Color) -> Array:
	return [Color.from_hsv(c.h, minf(c.s * 1.7, 0.9), c.v * 0.55), Color.from_hsv(c.h, minf(c.s * 1.3, 0.8), c.v), c.lerp(Color.WHITE, 0.7)]


static func _cross_corners() -> Array:
	var a := 0.17
	var b := 0.5
	return [Vector2(-a, b), Vector2(a, b), Vector2(a, a), Vector2(b, a), Vector2(b, -a), Vector2(a, -a),
		Vector2(a, -b), Vector2(-a, -b), Vector2(-a, -a), Vector2(-b, -a), Vector2(-b, a), Vector2(-a, a)]


## The medkit: a case one unit wide on the deck, open at the top.
static func _case_body() -> ArrayMesh:
	return GearFx._made("med_body", func() -> Array:
		return [[GearFx._box(1.0, 0.06, 0.62), Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0))],
			[GearFx._box(1.0, 0.30, 0.07), Transform3D(Basis.IDENTITY, Vector3(0, 0.18, 0.28))],
			[GearFx._box(1.0, 0.30, 0.07), Transform3D(Basis.IDENTITY, Vector3(0, 0.18, -0.28))],
			[GearFx._box(0.07, 0.30, 0.62), Transform3D(Basis.IDENTITY, Vector3(0.465, 0.18, 0))],
			[GearFx._box(0.07, 0.30, 0.62), Transform3D(Basis.IDENTITY, Vector3(-0.465, 0.18, 0))]])


static func _case_trim() -> ArrayMesh:
	return GearFx._made("med_trim", func() -> Array:
		var parts := [[GearFx._box(0.34, 0.07, 0.07), Transform3D(Basis.IDENTITY, Vector3(0, 0.24, 0.36))]]
		for x in [-0.47, 0.47]:
			for z in [-0.28, 0.28]:
				parts.append([GearFx._box(0.12, 0.36, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, 0.18, z))])
		return parts)


## Its lid, hinged along the back edge.
static func _case_lid() -> ArrayMesh:
	return GearFx._made("med_lid", func() -> Array:
		return [[GearFx._box(1.0, 0.09, 0.64), Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0.30))]])


static func _cross() -> ArrayMesh:
	return GearFx._made("med_cross", func() -> Array:
		return [[GearFx._box(0.40, 0.05, 0.13), Transform3D.IDENTITY], [GearFx._box(0.13, 0.05, 0.40), Transform3D.IDENTITY]])


## A jamming mast one unit tall, spiked into the deck.
static func _mast() -> ArrayMesh:
	return GearFx._made("jam_mast", func() -> Array:
		return [[GearFx._cyl(0.17, 0.23, 0.14, 8), Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0))],
			[GearFx._cyl(0.045, 0.085, 0.8, 8), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))],
			[GearFx._box(0.42, 0.05, 0.07), Transform3D(Basis.IDENTITY, Vector3(0, 0.74, 0))],
			[GearFx._box(0.28, 0.05, 0.07), Transform3D(Basis.IDENTITY, Vector3(0, 0.88, 0))]])


static func _mast_coils() -> ArrayMesh:
	return GearFx._made("jam_coils", func() -> Array:
		var parts := [[GearFx._ball(0.10, 10, 6), Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0))]]
		for i in 3:
			parts.append([GearFx._ring(0.075, 0.135, 14, 6), Transform3D(Basis.IDENTITY, Vector3(0, 0.24 + 0.15 * i, 0))])
		return parts)


## What the claw's jaws hang from.
static func _carriage() -> ArrayMesh:
	return GearFx._made("claw_carriage", func() -> Array:
		return [[GearFx._cyl(0.20, 0.34, 0.26, 10), Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0))],
			[GearFx._cyl(0.10, 0.10, 0.34, 8), Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0))]])


static func _carriage_bands() -> ArrayMesh:
	return GearFx._made("claw_bands", func() -> Array:
		return [[GearFx._cyl(0.36, 0.37, 0.07, 10), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))],
			[GearFx._cyl(0.15, 0.15, 0.06, 8), Transform3D(Basis.IDENTITY, Vector3(0, 0.44, 0))]])


## The thermite charge: a clamp plate with a hot core on top (+Y).
static func _charge() -> ArrayMesh:
	return GearFx._made("tag_body", func() -> Array:
		var parts := [[GearFx._cyl(0.40, 0.50, 0.22, 10), Transform3D.IDENTITY]]
		for i in 4:
			parts.append([GearFx._box(0.16, 0.16, 0.34), Transform3D(Basis(Vector3.UP, TAU * i / 4.0) * Basis(Vector3.RIGHT, 0.5), Basis(Vector3.UP, TAU * i / 4.0) * Vector3(0, -0.02, 0.5))])
		return parts)


static func _charge_core() -> ArrayMesh:
	return GearFx._made("tag_core", func() -> Array:
		return [[GearFx._cyl(0.22, 0.28, 0.16, 10), Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0))]])
