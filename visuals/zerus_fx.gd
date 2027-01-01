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
## Events give immediate feedback. ZerusKit.present pins the count to the
## visible marks with an infinite hold. Standalone effects still fade.

const RESIDUE_HOLD := 4.0
## How long an event's count beats an older snapshot's.
const TOLD_MSEC := 300
const RESIDUE_FADE := 1.0
const RESIDUE_MAX := 6
## Residue count at which the motes glow (Crystallize can take them).
const RESIDUE_GLOW_AT := 2
## Crystallize's delay from shell to shatter.
const SHELL_DELAY := 0.5


## His dust and black glass (visuals/fx_kits/zerus.gd), or what his skin has
## instead of them. Colors come out in the skin's until _done().
static func _kit(rec: Dictionary) -> FxKit:
	return FxKit.script_for(rec)


static func _done() -> void:
	SkinKit.painting = null


# ------------------------------------------------------------- passive events

## Draws Zerus's passive effect `pe` from fx event `ev`. True when it was one
## of his (the caller then skips the generic passive look).
## One-shot cues at a fallen target's last visible position. Persistent marks
## and shells have no living target to follow.
static func ground_passive(ev: Dictionary, pos: Vector3, sc: float) -> void:
	var rec := FxCatalog.recipe(FxCatalog.passive_key(ev.st, ev.pe), "", ev.get("unit"))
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
	var slot := residue_slot(t, ev.get("unit"))
	if _ok(t) and pe in ["residue", "crystallize", "execute"]:
		# Online an event lands a few frames before the snapshot that agrees
		# with it: present() waits for that one instead of the older count.
		var told := int(ev.get("n", ev.get("stacks", 1))) if pe == "residue" else 0
		t.set_meta("zerus_told" + slot, [told, Time.get_ticks_msec() + TOLD_MSEC])
	match pe:
		"residue":
			root.queue_free()
			if _ok(t):
				var n := int(ev.get("n", ev.get("stacks", 1)))
				set_residue(t, n, rec, float(ev.get("hold", RESIDUE_HOLD)), float(ev.get("fade", RESIDUE_FADE)), slot)
			return true
		"residue_full":
			# The sixth stack: all motes lit and a bright ring around them.
			root.queue_free()
			if _ok(t):
				set_residue(t, int(ev.get("n", RESIDUE_MAX)), rec, float(ev.get("hold", RESIDUE_HOLD)), float(ev.get("fade", RESIDUE_FADE)), slot)
				var tsc := _scale(t)
				var hit := AbilityFx.attach_root(t, 0.8)
				if hit != null:
					AbilityFx.shock_ring(hit, Vector3(0, 1.15 * tsc, 0), rec.color, 1.0 * tsc, 0.35, 0.06)
					AbilityFx.flash(hit, Vector3(0, 1.15 * tsc, 0), rec.accent, 0.8 * tsc, 0.2)
			return true
		"crystallize":
			root.queue_free()
			if _ok(t):
				crystal_shell(t, rec, int(ev.get("n", RESIDUE_GLOW_AT)), float(ev.get("dur", SHELL_DELAY)), slot)
			return true
		"execute":
			root.queue_free()
			if _ok(t):
				clear_residue(t, slot)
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

## Keep the original node name for the first caster on each target.
static func residue_slot(t, caster) -> String:
	if not _ok(t) or not is_instance_valid(caster):
		return ""
	var id: int = caster.get_instance_id()
	if not t.has_meta("zerus_first"):
		t.set_meta("zerus_first", id)
	return "" if t.get_meta("zerus_first") == id else "_" + str(id)


static func clear_residue(t, slot: String) -> void:
	set_residue(t, 0, {}, RESIDUE_HOLD, RESIDUE_FADE, slot)


## Each caster owns its own motes and snapshot grace period.
static func set_residue(t, n: int, rec := {}, hold := RESIDUE_HOLD, fade := RESIDUE_FADE, slot := "") -> void:
	if not _ok(t):
		return
	var m: ResidueMotes = t.get_node_or_null("ZerusResidue" + slot)
	# A clear or an expired timer can precede another mark in the same frame.
	if m != null and (n <= 0 or m.is_queued_for_deletion()):
		t.remove_child(m)
		m.queue_free()
		m = null
	if n <= 0:
		return
	if m == null:
		if not AbilityFx.enabled():
			return
		if rec.is_empty():
			rec = FxCatalog.recipe("passive:zerus/residue")
		m = ResidueMotes.new()
		m.name = "ZerusResidue" + slot
		m.height = 0.0 if slot.is_empty() else 0.32
		m.rec = rec
		m.sc = _scale(t)
		m.add_to_group("ability_fx")
		t.add_child(m)
	m.set_count(n, hold, fade)


## Shows the marks the simulation or the latest snapshot holds, unless an event
## that is newer than that snapshot has just said otherwise.
static func pin_residue(t, n: int, slot := "") -> void:
	if not _ok(t):
		return
	var told: Array = t.get_meta("zerus_told" + slot, [n, 0])
	if n == told[0] or Time.get_ticks_msec() >= told[1]:
		set_residue(t, n, {}, INF, RESIDUE_FADE, slot)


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
	var rec := FxCatalog.recipe("passive:zerus/execute", "", Game.player)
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

## Crystallize on enemy `t`: spears of black glass with violet light in their
## edges close over it, then after `delay` shatter into dust and splinters.
## More Residue (`n`) means more and bigger splinters.
static func crystal_shell(t, rec: Dictionary, n: int, delay := SHELL_DELAY, slot := "") -> void:
	var sc := _scale(t)
	var root := AbilityFx.attach_root(t, delay + 1.2)
	if root == null:
		return
	clear_residue(t, slot)
	var shell := Node3D.new()
	shell.name = "CrystalShell"
	root.add_child(shell)
	var kit := _kit(rec)
	var k := clampf(float(n) / float(RESIDUE_MAX), 0.2, 1.0)
	kit.glass(shell, RiseFx.ring(5 + n / 2, 0.72 * sc, Vector3(0.42, 1.7 + 0.5 * k, 0.42) * sc, -0.26), delay * 2.0 + 1.0)
	kit.glass(shell, RiseFx.ring(6, 1.05 * sc, Vector3(0.28, 0.75, 0.28) * sc, -0.45, 0.06), delay * 2.0 + 1.0)
	kit.wind(shell, 1.15 * sc, [0.3, 0.9, 1.5], delay + 0.1, {"swell": Vector2(1.3, 0.5), "spin": -8.0}, 0.26 * sc, 0.04)
	# Light crawling up the cracks while it holds.
	var crawl := AbilityFx.motif_spec(rec, "aura", 0.8 * sc, false)
	crawl["pos"] = Vector3(0, 0.2 * sc, 0)
	crawl["amount"] = 8 + 2 * n
	var cp := AbilityFx.particles(root, crawl)
	_done()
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
				shatter(root_now, Vector3(0, 1.0 * sc, 0), rec, n, sc)
			shell_now.queue_free())


## The shell bursting: a violet flash, a glass ring on the ground, dust and
## black shards flung out (count and size grow with `n`).
static func shatter(root: Node3D, pos: Vector3, rec: Dictionary, n: int, sc := 1.0) -> void:
	if root == null or not is_instance_valid(root):
		return
	var k := clampf(float(n) / float(RESIDUE_MAX), 0.2, 1.0)
	var kit := _kit(rec)
	AbilityFx.flash(root, pos, rec.color, (0.9 + 0.8 * k) * sc, 0.22)
	var foot := pos - Vector3(0, 1.0 * sc, 0)
	kit.splinters(root, 8 + 3 * n, pos, (0.3 + 0.16 * k) * sc, 3.0 + 1.8 * k, 3.6, {"heat": 0.8, "ring": 0.35, "deck": foot.y + 0.05})
	FlameFx.light(root, ["3A1270", "9A4DF0", "EEE0FF"], [[foot, 1.1 * sc, (1.3 + 0.9 * k) * sc, 0.0], [foot + Vector3(-0.4, 0, -0.1) * sc, 0.8 * sc, (0.8 + 0.6 * k) * sc, 0.03],
		[foot + Vector3(0.42, 0, -0.1) * sc, 0.8 * sc, (0.9 + 0.6 * k) * sc, 0.05]], 0.5)
	var puffs := PuffFx.ring(8, 0.4 * sc, (0.7 + 0.4 * k) * sc, 2.6, 0.9)
	for p: Array in puffs:
		p[0] += foot
	kit.dust(root, puffs, 0.8, 0.45)
	var dust := AbilityFx.motif_spec(rec, "burst", (0.8 + 0.5 * k) * sc, true)
	dust["pos"] = pos
	AbilityFx.particles(root, dust)
	AbilityFx.shock_ring(root, Vector3(0, 0.05 - pos.y, 0), rec.color, (1.0 + 0.8 * k) * sc, 0.4, 0.08)
	_done()


## Crystallize executed `t`: a bright violet flash, a column of light and a
## heavier shatter than a normal hit.
static func execute_at(pos: Vector3, rec: Dictionary, sc: float) -> void:
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), 1.4)
	if root == null:
		return
	var kit := _kit(rec)
	RayFx.light(root, ["3A1270", "9A4DF0", "EEE0FF"], [[Vector3.ZERO, Vector3(0, 7.0, 0) * sc, 1.5 * sc, 0.0]], 0.6, {"flow": -9.0, "tip": 0.6, "floor": 1.0 * sc})
	kit.glass(root, RiseFx.ring(9, 1.0 * sc, Vector3(0.36, 1.25, 0.36) * sc, 0.55), 0.95)
	AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), rec.color, 2.4 * sc, 0.3)
	AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, 2.6 * sc, 0.55, 0.14)
	_done()
	shatter(root, Vector3(0, 1.0 * sc, 0), rec, RESIDUE_MAX + 2, sc)


# ------------------------------------------------------------------- Shroud

## Inversion: every field of Zerus's within 15 m swirls in and collapses, a
## ring closing on each center, and dust shackles flash on the way.
static func inversion(u, rec: Dictionary, reach := 15.0) -> void:
	for f in owned_fields(u, reach):
		var r := float(f.get_meta("field_radius", 2.5))
		if f.get("ability") != null and f.ability.radius > 0.0:
			r = f.ability.radius
		var g := AbilityFx.spawn_root(Vector3(f.global_position.x, 0.0, f.global_position.z), 1.4)
		if g == null:
			continue
		var kit := _kit(rec)
		kit.wind(g, r * 0.95, [0.15, 0.55, 0.95, 1.3], 0.5, {"swell": Vector2(1.0, 0.06), "spin": -9.0}, 0.42, 0.03)
		kit.dust(g, PuffFx.ring(12, r * 0.9, r * 0.36, -r * 2.6, 0.5), 0.6, 0.55)
		# The glass sets leaning in: shackles around whoever was dragged there.
		kit.glass(g, RiseFx.ring(11, r * 0.72, Vector3(0.34, 0.95, 0.34), -0.7), 0.85)
		kit.glass(g, RiseFx.ring(6, r * 0.36, Vector3(0.36, 1.25, 0.36), -0.45, 0.14), 0.8)
		kit.drained(g, r)
		_done()
		var g_ref: WeakRef = weakref(g)
		g.get_tree().create_timer(0.36, false).timeout.connect(func() -> void:
			var g_now = g_ref.get_ref()
			if g_now != null:
				_kit(rec).splinters(g_now, 12, Vector3(0, 0.6, 0), 0.3, 3.0, 3.8)
				FlameFx.light(g_now, ["3A1270", "9A4DF0", "EEE0FF"], FlameFx.ring(5, r * 0.16, 0.9, 1.6), 0.45)
				_done())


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
## down it to Zerus on each 0.5 s tick. Snaps with a puff when the tether breaks.
static func wick(u, t) -> WickThread:
	if not AbilityFx.enabled():
		return null
	var th := WickThread.new()
	th.caster = u
	th.target = t
	th.rec = FxCatalog.recipe("zerus:CQ", "", u)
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
	var kit := _kit(rec)
	var viewer := Game.viewer_team()
	if viewer < 0 or viewer == u.team or Game.vision == null:
		_seep_streak(from, dest, rec, kit, hop)
	elif not hop or Game.viewer_sees_landing(u.team, dest):
		var line := {"sx":from.x, "sz":from.z, "x":dest.x, "z":dest.z}
		for part in GeyserFx.visible_lines(line, viewer, u):
			_seep_streak(Vector3(part.sx, 0, part.sz), Vector3(part.x, 0, part.z), rec, kit, hop)
	var arrive := AbilityFx.spawn_root(dest, 1.0) if Game.viewer_sees_landing(u.team, dest) else null
	if arrive != null:
		kit.glass(arrive, RiseFx.ring(8, 0.95, Vector3(0.3, 0.9, 0.3), 0.4), 0.6)
		kit.dust(arrive, PuffFx.ring(9, 0.5, 0.9, 2.6, 0.7), 0.8)
	var leave := AbilityFx.spawn_root(from, 1.0) if AbilityFx.viewer_sees(u) and Game.viewer_sees_landing(u.team, from) else null
	if leave != null:
		AbilityFx.burst(leave, Vector3(0, 0.9, 0), rec, 0.8)
	_done()


static func _seep_streak(from: Vector3, dest: Vector3, rec: Dictionary, kit: FxKit, hop: bool) -> void:
	var d := dest - from
	var len := d.length()
	if len < 0.1:
		return
	var root := AbilityFx.spawn_root((from + dest) * 0.5, 1.4)
	if root == null:
		return
	var dir := d / len
	# The streak: rolling dust with violet light inside, laid down as he goes.
	var start := from - root.global_position
	RayFx.light(root, ["3A1270", "9A4DF0", "EEE0FF"], [[start + Vector3(0, 0.8, 0), d, 1.1, 0.0]], 0.5, {"flow": -8.0, "foot": 0.25, "tip": 0.15})
	var puffs := []
	var steps := clampi(int(len / 0.45), 4, 32)
	for i in steps + 1:
		var way := float(i) / steps
		var side := dir.cross(Vector3.UP) * (0.5 - RiseFx.odd(i))
		puffs.append([start + d * way + side * 0.6 + Vector3(0, 0.35 + 0.5 * RiseFx.odd(i * 3), 0), -dir * 0.8 + side + Vector3(0, 0.4, 0), 0.95, 0.12 * way])
	kit.dust(root, puffs, 0.85, 0.5)
	if hop:
		# Field to field: a dotted line between the two fields' centers.
		var dots := clampi(int(len / 0.6), 4, 30)
		for i in dots:
			var q := from.lerp(dest, (float(i) + 0.5) / float(dots)) - root.global_position
			var dot := AbilityFx.sprite(rec.accent, 0.22, "dot", q + Vector3(0, 0.1, 0))
			root.add_child(dot)


# ------------------------------------------------------------- Phase Change

## To Condensed: the haze snaps inward into black plates (a ring collapsing
## onto him, dust drawn in, a dark crystal flash).
static func form_condensed(u, rec: Dictionary, sc: float, root: Node3D) -> void:
	var kit := _kit(rec)
	var g := AbilityFx.attach_root(u, 1.1)
	if g != null:
		# The haze is sucked in and slams shut as plates of glass.
		kit.wind(g, 1.9 * sc, [0.2, 0.7, 1.2, 1.7], 0.35, {"swell": Vector2(1.2, 0.3), "spin": -10.0}, 0.36 * sc, 0.02)
		kit.dust(g, PuffFx.ring(10, 1.8 * sc, 0.9 * sc, -6.0, 0.4), 0.45, 0.55)
		kit.glass(g, RiseFx.ring(8, 0.95 * sc, Vector3(0.52, 1.6, 0.42) * sc, -0.16, 0.12), 0.75)
		kit.glass(g, RiseFx.ring(7, 1.3 * sc, Vector3(0.3, 0.7, 0.3) * sc, 0.5, 0.18), 0.6)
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
	kit.changed(u, root, sc, "condensed")
	_done()


## To Shroud: the plates burst back out into haze (a ring rolling out, dust
## thrown wide, a soft lilac shield shell for the dust shield).
static func form_shroud(u, rec: Dictionary, sc: float, root: Node3D) -> void:
	var kit := _kit(rec)
	var g := AbilityFx.spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 1.3)
	if g != null:
		# The plates burst and the dust rolls out of them.
		kit.splinters(g, 16, Vector3(0, 1.0, 0) * sc, 0.4 * sc, 4.0, 3.6, {"ring": 0.5, "heat": 0.7})
		kit.dust(g, PuffFx.ring(16, 0.6 * sc, 1.2 * sc, 4.2, 1.0), 1.1, 0.55)
		kit.wind(g, 1.7 * sc, [0.2, 0.7, 1.2], 0.6, {"swell": Vector2(0.3, 1.3), "spin": 6.0}, 0.4 * sc, 0.05)
	var s := AbilityFx.motif_spec(rec, "burst", 1.3 * sc)
	s["pos"] = Vector3(0, 1.0 * sc, 0)
	s["amount"] = 30
	AbilityFx.particles(root, s)
	var s2 := AbilityFx.motif_spec(rec, "burst", 1.1 * sc, true)
	s2["pos"] = Vector3(0, 0.6 * sc, 0)
	AbilityFx.particles(root, s2)
	AbilityFx.nova(root, Vector3(0, 1.0 * sc, 0), rec.accent, 1.2 * sc, 0.6, 1.0)
	kit.changed(u, root, sc, "shroud")
	_done()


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
	var height := 0.0
	var _spin := 0.0

	func ensure_motes(n: int) -> void:
		position = Vector3(0, (1.15 + height) * sc, 0)
		while _motes.size() < n:
			var m := AbilityFx.sprite(rec.color, 0.26 * sc, "dot", Vector3.ZERO)
			m.visible = false
			add_child(m)
			_motes.append(m)

	func set_count(n: int, hold: float, fade: float) -> void:
		# Presentation runs every frame. Leave unchanged, snapshot-driven motes alone.
		if n == count and hold == INF and _hold == INF:
			return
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


## Wick's thread: a dark twist of dust from Zerus's hand to the target with
## violet light burning along it and a flame at the far end, re-laid every
## frame; a bead runs down it every 0.5 s. Gone after `life` or past the break.
class WickThread extends Node3D:
	var caster
	var target
	var rec: Dictionary
	var _t := 0.0
	var _lines: Node3D
	var _flame: Node3D
	var _beads: Array = []
	var _next_bead := 0.0

	func build() -> void:
		top_level = true
		ZerusFx._kit(rec)
		_lines = Node3D.new()
		add_child(_lines)
		var one := [[Transform3D.IDENTITY, 0.0, 0.11]]
		StrandFx.up(_lines, StrandFx.line(), ["120A1C", "4A2A70", "C9A6FF"], one, 600.0, {"braid": 18.0})
		StrandFx.up(_lines, StrandFx.line(), ["3A1270", "9A4DF0", "EEE0FF"], [[Transform3D.IDENTITY, 0.0, 0.42]], 600.0,
			{"taper": 0.0, "wriggle": 0.07, "beads": 4.0, "bead_speed": -1.6, "wisp": 0.4})
		for l in _lines.get_children():
			l.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 3, 4))
		_flame = Node3D.new()
		add_child(_flame)
		FlameFx.light(_flame, ["3A1270", "9A4DF0", "EEE0FF"], [[Vector3.ZERO, 0.7, 1.1, 0.0], [Vector3(0.15, 0, -0.1), 0.5, 0.75, 0.0]], 60.0)
		ZerusFx._done()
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
		global_position = a
		_lines.basis = (Basis(Quaternion(Vector3.UP, (b - a) / len)) if a.distance_to(b) > 0.05 else Basis.IDENTITY) * Basis.from_scale(Vector3(1.0, len, 1.0))
		_flame.position = b - a + Vector3(0, -0.35, 0)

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


## One of his fields standing in the world: its floor with the team band and
## the slow rim, and the dust and glass over it. The kit (abilities/
## zerus_kit.gd present()) places it and frees it.
class DustField extends Node3D:
	var end := 0.0
	var _mat: ShaderMaterial

	func build(c, a: AbilityData, ends: float) -> void:
		end = ends
		set_meta("field_radius", a.radius)
		if not AbilityFx.enabled():
			return
		var veil := a.kind == "veil_ring"
		var rec := FxCatalog.recipe("zerus:W" if veil else "zerus:Q", "", c)
		var left := maxf(end - Game.match_time, 0.2)
		# Veil Ring hits on a band around its radius, so its floor ends there.
		var edge: float = a.radius + (a.width * 0.5 if veil else 0.0)
		_mat = AbilityFx.ground_decal(self, Vector3.ZERO, rec, edge, AbilityFx.SLOW_EDGE, rec.ground)
		AbilityFx.mark_zone(_mat, c.team, a)
		_mat.set_shader_parameter("intensity", 0.8)
		ZerusFx._kit(rec).field(self, a, left, left > a.duration - 0.3)
		ZerusFx._done()

	func _process(_delta: float) -> void:
		if _mat != null:
			_mat.set_shader_parameter("fade", clampf((end - Game.match_time) / 0.4, 0.0, 1.0))
