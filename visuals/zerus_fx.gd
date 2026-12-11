class_name ZerusFx
extends RefCounted
## Looks for Zerus, the Shroud skimmer: Residue motes circling marked enemies,
## Crystallize's glass shell and shatter, the execute flash, the Seep dust
## streak, Wick's thread, Inversion collapsing his fields and Phase Change's
## two form bursts. Presentation only: built from AbilityFx's primitives in
## the recipes FxCatalog lists under "zerus:*" and "passive:zerus/*".
##
## Contract with the kit code (data/zerus.tres and the champion script):
##   champion var zerus_form  "shroud" or "condensed" (FxCatalog.key_for reads
##                            it to pick the CQ/CW/CE recipe when a Condensed
##                            ability sits in the Q/W/E slot).
##   cast fx keys             zerus:Q/W/E (Shroud), zerus:CQ/CW/CE (Condensed),
##                            zerus:R.
##   passive fx effects       info "effect" on a "passive" fx event:
##     "residue"        target = the enemy, n = its Residue now (1..6).
##     "residue_full"   target = the enemy, at its sixth stack.
##     "crystallize"    target = an encased enemy, n = Residue used up,
##                      dur = delay before the shatter (0.5 s default).
##     "execute"        target = the enemy Crystallize executed.
##     "form_shroud"    Zerus bursts out into Shroud Form.
##     "form_condensed" Zerus snaps in to Condensed Form.
## Residue motes need no snapshot bit: each "residue" event sets the count on
## the enemy, and the motes fade the way the simulation does (4 s, then one
## stack a second), so puppets online show the same count. The kit can also
## call set_residue() directly, and show_lethal() for Zerus's own cracked-glass
## kill icon.

## How long Residue holds before it starts to fade, and how fast it fades (the
## simulation's numbers from the v2 design; the kit's own values win when it
## sends them as "hold" / "fade" on the event).
const RESIDUE_HOLD := 4.0
const RESIDUE_FADE := 1.0
const RESIDUE_MAX := 6
## Residue count at which the motes glow (Crystallize can take them).
const RESIDUE_GLOW_AT := 2
## Crystallize's delay from shell to shatter.
const SHELL_DELAY := 0.5
## Seconds Wick's thread holds, and the range it snaps at.
const WICK_TIME := 2.0
const WICK_BREAK := 7.0


# ------------------------------------------------------------- passive events

## Draws Zerus's passive effect `pe` from fx event `ev`. True when it was one
## of his (the caller then skips the generic passive look).
## One-shot cues at a fallen target's last visible position. Persistent marks
## and shells have no living target to follow.
static func ground_passive(ev: Dictionary, pos: Vector3, sc: float) -> void:
	var rec := FxCatalog.recipe(FxCatalog.passive_key(ev.st, ev.pe))
	if ev.pe == "execute":
		execute_at(pos, rec, sc)
		return
	var root := AbilityFx.spawn_root(pos, 1.2)
	if root == null:
		return
	if ev.pe == "crystallize":
		shatter(root, Vector3.UP * sc, rec, int(ev.get("n", RESIDUE_GLOW_AT)), sc)
	else:
		AbilityFx.flash(root, Vector3.UP * sc, rec.accent, sc, 0.2)
		if ev.pe == "residue_full":
			AbilityFx.shock_ring(root, Vector3.UP * sc, rec.color, sc, 0.35, 0.06)


static func is_target_passive(ev: Dictionary) -> bool:
	return ev.get("st") == "passive:zerus" and ev.get("pe") in ["residue", "residue_full", "crystallize", "execute"]


static func passive(ev: Dictionary, u, pe: String, rec: Dictionary, sc: float, root: Node3D) -> bool:
	var t = ev.get("tgt")
	match pe:
		"residue":
			root.queue_free()
			if _ok(t):
				var n := int(ev.get("n", ev.get("stacks", 1)))
				set_residue(t, n, rec, float(ev.get("hold", RESIDUE_HOLD)), float(ev.get("fade", RESIDUE_FADE)))
			return true
		"residue_full":
			# The sixth stack: all motes lit and a bright ring around them.
			root.queue_free()
			if _ok(t):
				set_residue(t, int(ev.get("n", RESIDUE_MAX)), rec, float(ev.get("hold", RESIDUE_HOLD)), float(ev.get("fade", RESIDUE_FADE)))
				var tsc := _scale(t)
				var hit := AbilityFx.attach_root(t, 0.8)
				if hit != null:
					AbilityFx.shock_ring(hit, Vector3(0, 1.15 * tsc, 0), rec.color, 1.0 * tsc, 0.35, 0.06)
					AbilityFx.flash(hit, Vector3(0, 1.15 * tsc, 0), rec.accent, 0.8 * tsc, 0.2)
			return true
		"crystallize":
			root.queue_free()
			if _ok(t):
				crystal_shell(t, rec, int(ev.get("n", RESIDUE_GLOW_AT)), float(ev.get("dur", SHELL_DELAY)))
			return true
		"execute":
			root.queue_free()
			if _ok(t):
				set_residue(t, 0)
				show_lethal(t, false)
				execute_at(t.global_position, rec, _scale(t))
			return true
		"form_condensed":
			form_condensed(u, rec, sc, root)
			return true
		"form_shroud":
			form_shroud(u, rec, sc, root)
			return true
	return false


## Casts with a look of their own on top of the recipe's flash (from
## AbilityFx.cast): Wick's thread, the Seep streak, Inversion's collapse.
static func cast(ev: Dictionary, u, rec: Dictionary, root: Node3D) -> void:
	var origin: Vector3 = u.global_position
	var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
	match ev.get("st", ""):
		"zerus:CW":
			seep(u, Vector3(origin.x, 0.0, origin.z), aim, rec, float(ev.get("rng", 6.0)), float(ev.get("field_reach", 0.0)))
		"zerus:E":
			inversion(u, rec)
		"zerus:R":
			# The form burst itself comes with the form_* passive event; the
			# cast adds a thin half-cloud, half-glass ring at his feet.
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, 1.4 * _scale(u), 0.3, 0.06)


# ------------------------------------------------------------------- Residue

## Shows `n` Residue motes on enemy `t` (0 clears them). Each call resets the
## fade timer, so the motes hold `hold` seconds, then lose one every `fade`.
static func set_residue(t, n: int, rec := {}, hold := RESIDUE_HOLD, fade := RESIDUE_FADE) -> void:
	if not _ok(t):
		return
	var m: ResidueMotes = t.get_node_or_null("ZerusResidue")
	if n <= 0:
		if m != null:
			m.queue_free()
		return
	if m == null:
		if not AbilityFx.enabled():
			return
		if rec.is_empty():
			rec = FxCatalog.recipe("passive:zerus/residue")
		m = ResidueMotes.new()
		m.name = "ZerusResidue"
		m.rec = rec
		m.sc = _scale(t)
		m.add_to_group("ability_fx")
		t.add_child(m)
	m.set_count(n, hold, fade)


## The Residue motes show on `t` right now (0 with none).
static func residue_on(t) -> int:
	if not _ok(t):
		return 0
	var m = t.get_node_or_null("ZerusResidue")
	return m.count if m != null else 0


## Zerus's cracked-glass kill icon over enemy `t`: Crystallize would kill it
## now. Only for Zerus's own screen, so the kit calls it from his client.
static func show_lethal(t, on: bool) -> void:
	if not _ok(t):
		return
	var icon = t.get_node_or_null("ZerusLethal")
	if not on:
		if icon != null:
			icon.queue_free()
		return
	if icon != null or not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe("passive:zerus/execute")
	var sc := _scale(t)
	var n := Node3D.new()
	n.name = "ZerusLethal"
	n.add_to_group("ability_fx")
	t.add_child(n)
	n.position = Vector3(0, 2.7 * sc, 0)
	n.add_child(AbilityFx.sprite(rec.color, 0.7 * sc, "hex", Vector3.ZERO))
	n.add_child(AbilityFx.sprite(rec.accent, 0.62 * sc, "slash", Vector3(0, 0, 0.01)))
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "scale", Vector3.ONE * 1.15, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_SINE)


# --------------------------------------------------------------- Crystallize

## Crystallize on enemy `t`: a faceted black-glass shell with violet light in
## its cracks closes over it, then after `delay` shatters into dust and
## shards. More Residue (`n`) means more and bigger shards.
static func crystal_shell(t, rec: Dictionary, n: int, delay := SHELL_DELAY) -> void:
	var sc := _scale(t)
	var root := AbilityFx.attach_root(t, delay + 1.2)
	if root == null:
		return
	set_residue(t, 0)
	var shell := MeshInstance3D.new()
	shell.name = "CrystalShell"
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.2
	sph.radial_segments = 6
	sph.rings = 3
	shell.mesh = sph
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(rec.accent, 0.55)
	m.rim_enabled = false
	shell.material_override = m
	var glow := MeshInstance3D.new()
	glow.mesh = sph
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.cull_mode = BaseMaterial3D.CULL_FRONT
	gm.albedo_color = Color(rec.color, 0.5)
	glow.material_override = gm
	glow.scale = Vector3.ONE * 1.08
	shell.add_child(glow)
	shell.position = Vector3(0, 1.0 * sc, 0)
	shell.scale = Vector3.ONE * 0.2 * sc
	root.add_child(shell)
	var full := Vector3(0.75, 0.95, 0.75) * sc
	var tw := shell.create_tween()
	tw.tween_property(shell, "scale", full, minf(0.18, delay * 0.5)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(shell, "rotation:y", PI / 3.0, maxf(delay - 0.18, 0.05))
	# Light crawling up the cracks while it holds.
	var crawl := AbilityFx.motif_spec(rec, "aura", 0.8 * sc, false)
	crawl["pos"] = Vector3(0, 0.2 * sc, 0)
	crawl["amount"] = 8 + 2 * n
	var cp := AbilityFx.particles(root, crawl)
	# Weak refs: a captured node freed before the timer fires logs an error.
	var cp_ref: WeakRef = weakref(cp)
	var shell_ref: WeakRef = weakref(shell)
	var root_ref: WeakRef = weakref(root)
	root.get_tree().create_timer(delay, false).timeout.connect(func() -> void:
		var crawl_now = cp_ref.get_ref()
		if crawl_now != null:
			crawl_now.emitting = false
		var shell_now = shell_ref.get_ref()
		var root_now = root_ref.get_ref()
		if shell_now != null:
			if root_now != null:
				shatter(root_now, shell_now.position, rec, n, sc)
			shell_now.queue_free())


## The shell bursting: a violet flash, a glass ring on the ground, dust and
## black shards flung out (count and size grow with `n`).
static func shatter(root: Node3D, pos: Vector3, rec: Dictionary, n: int, sc := 1.0) -> void:
	if root == null or not is_instance_valid(root):
		return
	var k := clampf(float(n) / float(RESIDUE_MAX), 0.2, 1.0)
	AbilityFx.flash(root, pos, rec.color, (0.9 + 0.8 * k) * sc, 0.22)
	AbilityFx.nova(root, pos, rec.color, (0.9 + 0.7 * k) * sc, 0.35, 1.0)
	var shards := AbilityFx.motif_spec({"motif": "crystal", "color": rec.accent.lightened(0.15), "accent": rec.color}, "burst", (0.8 + 0.7 * k) * sc)
	shards["pos"] = pos
	shards["amount"] = 8 + 4 * n
	shards["tex"] = "shard"
	AbilityFx.particles(root, shards)
	var dust := AbilityFx.motif_spec(rec, "burst", (0.8 + 0.5 * k) * sc, true)
	dust["pos"] = pos
	AbilityFx.particles(root, dust)
	AbilityFx.shock_ring(root, Vector3(0, 0.05 - pos.y, 0), rec.color, (1.0 + 0.8 * k) * sc, 0.4, 0.08)


## Crystallize executed `t`: a bright violet flash, a column of light and a
## heavier shatter than a normal hit.
static func execute_at(pos: Vector3, rec: Dictionary, sc: float) -> void:
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), 1.4)
	if root == null:
		return
	AbilityFx.pillar(root, Vector3.ZERO, rec.color, 5.0 * sc, 0.55 * sc, 0.5)
	AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), rec.color, 2.4 * sc, 0.3)
	shatter(root, Vector3(0, 1.0 * sc, 0), rec, RESIDUE_MAX + 2, sc)
	AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, 2.6 * sc, 0.55, 0.14)


# ------------------------------------------------------------------- Shroud

## Inversion: every field of Zerus's within 15 m swirls in and collapses, a
## ring closing on each center, and dust shackles flash on the way.
static func inversion(u, rec: Dictionary, reach := 15.0) -> void:
	for f in owned_fields(u, reach):
		var r := float(f.get_meta("field_radius", 2.5))
		if f.get("ability") != null and f.ability.radius > 0.0:
			r = f.ability.radius
		var g := AbilityFx.spawn_root(Vector3(f.global_position.x, 0.0, f.global_position.z), 0.9)
		if g == null:
			continue
		AbilityFx.collapse_ring(g, Vector3(0, 0.06, 0), rec.color, r, 0.4, 0.14)
		AbilityFx.collapse_ring(g, Vector3(0, 0.08, 0), rec.accent, r * 0.7, 0.32, 0.06)
		var swirl := AbilityFx.motif_spec(rec, "burst", 1.0)
		swirl["ring"] = [r * 0.6, r * 0.95]
		swirl["radial"] = -6.0
		swirl["speed"] = 0.4
		swirl["pos"] = Vector3(0, 0.3, 0)
		swirl.erase("sphere")
		var p := AbilityFx.particles(g, swirl)
		p.tangential_accel_min = 6.0
		p.tangential_accel_max = 8.0
		var g_ref: WeakRef = weakref(g)
		g.get_tree().create_timer(0.36, false).timeout.connect(func() -> void:
			var g_now = g_ref.get_ref()
			if g_now != null:
				AbilityFx.pillar(g_now, Vector3.ZERO, rec.accent, 2.2, 0.35, 0.3))


## Zerus's live fields (FieldEffect / AreaEffect nodes he cast) within
## `reach` of him.
static func owned_fields(u, reach := 15.0) -> Array:
	var out := []
	var w = Game.world
	if w == null or not is_instance_valid(w) or not _ok(u):
		return out
	if u.get("zerus") != null:
		for ring in u.zerus._rings.values():
			if is_instance_valid(ring) and Game.flat_dist(u.global_position, ring.global_position) <= reach:
				out.append(ring)
	for n in w.get_children():
		if not (n is FieldEffect or n is AreaEffect) or n.get("caster") != u:
			continue
		if Game.flat_dist(n.global_position, u.global_position) <= reach:
			out.append(n)
	return out


# ---------------------------------------------------------------- Condensed

## Wick: a thin glowing dust thread from Zerus to `t` for `secs`; a bead runs
## down it to Zerus on each 0.5 s tick. Snaps (with a puff) past WICK_BREAK.
static func wick(u, t) -> WickThread:
	if not AbilityFx.enabled():
		return null
	var th := WickThread.new()
	th.caster = u
	th.target = t
	th.rec = FxCatalog.recipe("zerus:CQ")
	if not AbilityFx.spawn_into_world(th, u.global_position):
		return null
	th.build()
	return th


## Seep: Zerus as a fast dust streak from `from` to `to` (clamped to `rng`
## unless he hops field to field, when the line runs between the fields).
static func seep(u, from: Vector3, to: Vector3, rec: Dictionary, rng := 6.0, field_reach := 0.0) -> void:
	var dest := from.move_toward(to, rng)
	if u.get("zerus") != null:
		dest = u.zerus.seep_destination(from, to, rng, field_reach, u.radius)
	var d := dest - from
	var hop := d.length() > rng
	var len := d.length()
	if len < 0.1:
		return
	var root := AbilityFx.spawn_root((from + dest) * 0.5, 1.4)
	if root == null:
		return
	var dir := d / len
	# The streak: a dark dust ribbon with a violet core.
	AbilityFx.beam(from + Vector3(0, 0.9, 0), dest + Vector3(0, 0.9, 0), rec.color, 0.45, 0.16)
	AbilityFx.beam(from + Vector3(0, 0.9, 0), dest + Vector3(0, 0.9, 0), rec.accent, 0.3, 0.05)
	var steps := clampi(int(len / 0.8), 3, 18)
	for i in steps + 1:
		var p := from.lerp(dest, float(i) / float(steps)) - root.global_position
		var s := AbilityFx.motif_spec(rec, "burst", 0.55, i % 2 == 1)
		s["pos"] = p + Vector3(0, 0.8, 0)
		s["amount"] = 6
		s["dir"] = -dir
		s["spread"] = 35.0
		AbilityFx.particles(root, s)
	if hop:
		# Field to field: a dotted line between the two fields' centers.
		var dots := clampi(int(len / 0.6), 4, 30)
		for i in dots:
			var q := from.lerp(dest, (float(i) + 0.5) / float(dots)) - root.global_position
			var dot := AbilityFx.sprite(rec.accent, 0.22, "dot", q + Vector3(0, 0.1, 0))
			root.add_child(dot)
	var arrive := AbilityFx.spawn_root(dest, 1.0)
	if arrive != null:
		AbilityFx.nova(arrive, Vector3(0, 1.0, 0), rec.color, 1.1, 0.35)
		AbilityFx.shock_ring(arrive, Vector3.ZERO, rec.accent, 1.4, 0.35, 0.07)
	var leave := AbilityFx.spawn_root(from, 1.0)
	if leave != null:
		AbilityFx.burst(leave, Vector3(0, 0.9, 0), rec, 0.8)


# ------------------------------------------------------------- Phase Change

## To Condensed: the haze snaps inward into black plates (a ring collapsing
## onto him, dust drawn in, a dark crystal flash).
static func form_condensed(u, rec: Dictionary, sc: float, root: Node3D) -> void:
	var g := AbilityFx.spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 0.9)
	if g != null:
		AbilityFx.collapse_ring(g, Vector3(0, 0.05, 0), rec.accent, 2.4 * sc, 0.25, 0.14)
	var s := AbilityFx.motif_spec(rec, "burst", 1.0 * sc, true)
	s["sphere"] = 1.4 * sc
	s["radial"] = -9.0
	s["speed"] = 0.2
	s["pos"] = Vector3(0, 1.0 * sc, 0)
	AbilityFx.particles(root, s)
	var shards := AbilityFx.motif_spec({"motif": "crystal", "color": rec.color, "accent": rec.accent}, "burst", 0.6 * sc)
	shards["pos"] = Vector3(0, 1.0 * sc, 0)
	shards["amount"] = 10
	AbilityFx.particles(root, shards)
	AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), rec.accent, 1.2 * sc, 0.25)


## To Shroud: the plates burst back out into haze (a ring rolling out, dust
## thrown wide, a soft lilac shield shell for the dust shield).
static func form_shroud(u, rec: Dictionary, sc: float, root: Node3D) -> void:
	var g := AbilityFx.spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 1.0)
	if g != null:
		AbilityFx.shock_ring(g, Vector3(0, 0.05, 0), rec.color, 2.6 * sc, 0.4, 0.16)
	var s := AbilityFx.motif_spec(rec, "burst", 1.3 * sc)
	s["pos"] = Vector3(0, 1.0 * sc, 0)
	s["amount"] = 30
	AbilityFx.particles(root, s)
	var s2 := AbilityFx.motif_spec(rec, "burst", 1.1 * sc, true)
	s2["pos"] = Vector3(0, 0.6 * sc, 0)
	AbilityFx.particles(root, s2)
	AbilityFx.nova(root, Vector3(0, 1.0 * sc, 0), rec.accent, 1.2 * sc, 0.6, 1.0)


static func _ok(u) -> bool:
	return u != null and is_instance_valid(u) and u is Node3D and u.is_inside_tree()


static func _scale(u) -> float:
	return AbilityFx._scale(u)


## Residue on one enemy: up to six violet motes circling its chest, dim at 1,
## glowing (and bobbing faster) from RESIDUE_GLOW_AT, all lit at 6. Holds
## `hold` seconds after the last new stack, then loses one every `fade`.
class ResidueMotes extends Node3D:
	var rec: Dictionary
	var sc := 1.0
	var count := 0
	var _motes: Array[MeshInstance3D] = []
	var _hold := 4.0
	var _fade := 1.0
	var _quiet := 0.0
	var _spin := 0.0

	func ensure_motes(n: int) -> void:
		position = Vector3(0, 1.15 * sc, 0)
		while _motes.size() < n:
			var m := AbilityFx.sprite(rec.color, 0.26 * sc, "dot", Vector3.ZERO)
			m.visible = false
			add_child(m)
			_motes.append(m)

	func set_count(n: int, hold: float, fade: float) -> void:
		ensure_motes(n)
		var grew := n > count
		count = n
		_hold = hold
		_fade = maxf(fade, 0.05)
		_quiet = 0.0
		_refresh()
		if grew and n > 0:
			# A small tick on the new mote.
			var m := _motes[n - 1]
			m.scale = Vector3.ONE * 1.8
			m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.2)

	func _refresh() -> void:
		var lit := count >= ZerusFx.RESIDUE_GLOW_AT
		var full := count >= ZerusFx.RESIDUE_MAX
		for i in _motes.size():
			var m := _motes[i]
			m.visible = i < count
			var mat := m.material_override as StandardMaterial3D
			var c: Color = rec.accent if full else rec.color
			var k := 1.6 if lit else 0.7
			mat.albedo_color = Color(c.r * k, c.g * k, c.b * k, 0.95 if lit else 0.55)

	func _process(delta: float) -> void:
		_quiet += delta
		if _quiet >= _hold:
			var lost := int((_quiet - _hold) / _fade) + 1
			var left := maxi(count - lost, 0)
			if left != count:
				count = left
				_hold += float(lost) * _fade
				_refresh()
			if count <= 0:
				queue_free()
				return
		_spin += delta * (2.6 if count >= ZerusFx.RESIDUE_GLOW_AT else 1.4)
		var r := 0.55 * sc
		for i in count:
			var a := _spin + TAU * float(i) / float(maxi(count, 1))
			_motes[i].position = Vector3(cos(a) * r, sin(_spin * 1.7 + float(i)) * 0.08 * sc, sin(a) * r)


## Wick's thread: a thin beam from Zerus's hand to the target, re-laid every
## frame; a bead runs down it every 0.5 s. Gone after `life` or past the break.
class WickThread extends Node3D:
	var caster
	var target
	var rec: Dictionary
	var _t := 0.0
	var _beam: MeshInstance3D
	var _mat: ShaderMaterial
	var _beads: Array = []
	var _next_bead := 0.0

	func build() -> void:
		top_level = true
		_beam = MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.035
		cyl.bottom_radius = 0.035
		cyl.height = 1.0
		cyl.radial_segments = 6
		cyl.cap_top = false
		cyl.cap_bottom = false
		_beam.mesh = cyl
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mat = ShaderMaterial.new()
		_mat.shader = AbilityFx.BEAM_SHADER
		_mat.set_shader_parameter("color", rec.color)
		_mat.set_shader_parameter("scroll", -3.0)
		_mat.set_shader_parameter("alpha", 1.0)
		_beam.material_override = _mat
		add_child(_beam)
		_lay()

	func _ends() -> Array:
		var a: Vector3 = caster.global_position + Vector3(0, 1.1, 0)
		var b: Vector3 = target.global_position + Vector3(0, 1.0, 0)
		return [a, b]

	func _lay() -> void:
		var e := _ends()
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var len := maxf(a.distance_to(b), 0.05)
		global_position = (a + b) * 0.5
		_beam.global_basis = AbilityFx._basis_along(b - a) * Basis.from_scale(Vector3(1.0, len, 1.0))

	func _process(delta: float) -> void:
		if not ZerusFx._ok(caster) or not ZerusFx._ok(target) or not caster.alive or not target.alive:
			queue_free()
			return
		_t += delta
		_lay()
		if _t >= _next_bead:
			_next_bead += 0.5
			var bead := AbilityFx.sprite(rec.accent, 0.3, "dot", Vector3.ZERO)
			bead.top_level = true
			add_child(bead)
			_beads.append([bead, 0.0])
		var e := _ends()
		for bd in _beads.duplicate():
			bd[1] += delta / 0.4
			if bd[1] >= 1.0 or not is_instance_valid(bd[0]):
				if is_instance_valid(bd[0]):
					bd[0].queue_free()
				_beads.erase(bd)
				continue
			bd[0].global_position = (e[1] as Vector3).lerp(e[0], bd[1])
