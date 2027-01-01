extends Node
## Headless test for ability, item, spell and status effects. Run from the
## project folder:
##   godot --headless --path . res://tests/ability_fx_smoke.tscn
## 1. Every champion ability (Q/W/E/R) and passive, every item active and
##    every utility spell has its own recipe in FxCatalog, all different,
##    using motifs, grounds, forms and shapes that exist; every sprite draws.
## 2. A headless server builds no effects (no FxDirector).
## 3. For every champion: casting each ability names the right recipe and
##    builds its effect (shot heads, telegraphs, zones, cast flashes); the
##    passive's effect plays.
## 4. Every item active and every spell builds its effect with its recipe.
##    Summit's (DEV) zone, crack, beacon and Second Wind hooks draw from
##    their recipes even before its data lands.
## 5. Every status (stun, slow, silence, stasis, shield, burn, wounds,
##    jammed, haste, revealed, empowered, amplified, guarded, immune, regen,
##    blinded) shows its own effect while it lasts and hides after.
## 6. Online: statuses survive the trip through the snapshot flags, and an
##    effect event survives encode() / decode() unchanged.
## 7. Every effect shader seen on the way is one the loading screen prepares,
##    on the same kind of mesh (ShaderWarm).
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

const Held := preload("res://tests/held.gd")

## Statuses only a pet carries: checked on a pet instead of a champion.
var _status_koi: PrismKoiCamp

const PET_STATUSES := ["frenzied", "enlarged"]
## Minion-only statuses (Drone Druid's brood buffs) show on a minion.
const MINION_STATUSES := ["brood"]

var _failures := 0
## Effect events seen this test, from FxDirector.describe().
var _events: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind in FxDirector.KINDS:
		_events.append(FxDirector.describe(kind, unit, pos, info))


func _run() -> void:
	_test_catalog()
	_test_flag_bits()
	_test_headless_off()
	AbilityFx.force = true
	Game.fx.connect(_on_fx)
	get_tree().node_added.connect(_on_node_added)
	# FX_ONLY=items skips the champion pass (handy while working on actives), and
	# FX_ONLY=<id> tests only that Voyager.
	var only := OS.get_environment("FX_ONLY")
	if only != "items":
		for d in ChampionSelect.find_champions():
			if only in ["", d.resource_path.get_file().get_basename()]:
				await _test_champion(d)
	await _test_monolith_rework()
	await _test_summit_fx()
	await _test_items_and_spells()
	await _test_statuses()
	await _test_online()
	if OS.get_environment("FX_ONLY") != "items":
		_test_prepared()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## Snapshot status bits: DedicatedServer's FLAG_* and StatusFx's FLAG_* share
## one u32 field, so no two may use the same bit (a main-to-BETA sync once
## brought Coil's 1 << 22 over BETA's sight cap), and none may pass bit 31.
func _test_flag_bits() -> void:
	var seen := {}
	var clash := []
	for script in [DedicatedServer, StatusFx]:
		var consts: Dictionary = script.get_script_constant_map()
		for k in consts:
			if not String(k).begins_with("FLAG_") or typeof(consts[k]) != TYPE_INT:
				continue
			var v: int = consts[k]
			if seen.has(v) and seen[v] != k:
				clash.append("%s = %s" % [k, seen[v]])
			seen[v] = k
			if v <= 0 or v > (1 << 31) or (v & (v - 1)) != 0:
				clash.append("%s is not one bit of the u32 field" % k)
	_check(clash.is_empty() and seen.size() >= 20, "snapshot status bits are unique single bits (%d)%s" % [seen.size(), (" " + str(clash)) if not clash.is_empty() else ""])


# ----------------------------------------------------------------- catalog

func _test_catalog() -> void:
	print("\n== Catalog")
	var wanted := []
	for d in ChampionSelect.find_champions():
		var id: String = d.resource_path.get_file().get_basename()
		for a in d.abilities:
			wanted.append("%s:%s" % [id, a.key])
		if d.passive != null:
			wanted.append("passive:" + id)
	for it in Shop.all_items():
		if it.active != null:
			wanted.append("item:" + it.id)
	for s in Spells.all():
		wanted.append("spell:" + s.id)
	var missing := []
	for k in wanted:
		if not FxCatalog.RECIPES.has(k):
			missing.append(k)
	_check(missing.is_empty(), "every ability, passive, item active and spell has a recipe (%d; missing %s)" % [wanted.size(), missing])
	var seen := {}
	var dupes := []
	var bad := []
	var gone: Array = Held.ids().filter(Held.out)
	for k: String in FxCatalog.RECIPES:
		if k.trim_prefix("passive:").get_slice("/", 0).get_slice(":", 0) in gone:
			continue
		var r: Array = FxCatalog.RECIPES[k]
		var sig := str(r)
		if seen.has(sig):
			dupes.append("%s = %s" % [k, seen[sig]])
		seen[sig] = k
		var kit := FxKit.of(k)
		var own_ground: bool = kit != null and r[3] in kit.grounds
		var own_shape: bool = kit != null and r[5] in kit.shapes
		if not AbilityFx.MOTIFS.has(r[2]) or (r[3] != "" and not own_ground and not AbilityFx.GROUNDS.has(r[3])) \
				or not r[4] in AbilityFx.FORMS or (r[5] != "" and not own_shape and not r[5] in AbilityFx.SHAPES) \
				or (r[4] == "kit" and not own_ground and (kit == null or kit.plain)):
			bad.append(k)
	_check(dupes.is_empty(), "all %d recipes are different %s" % [FxCatalog.RECIPES.size(), dupes])
	_check(bad.is_empty(), "every recipe uses a known motif, ground, form and shape %s" % [bad])
	_test_kits()
	_test_kit_safety()
	var used := {}
	for k in FxCatalog.RECIPES:
		used[FxCatalog.RECIPES[k][2]] = true
	_check(used.size() == AbilityFx.MOTIFS.size(), "every motif is used (%d of %d)" % [used.size(), AbilityFx.MOTIFS.size()])
	var blank := []
	for kind in AbilityFx.SPRITES:
		var img: Image = AbilityFx.tex(kind).get_image()
		var solid := 0
		for y in range(0, 64, 2):
			for x in range(0, 64, 2):
				if img.get_pixel(x, y).a > 0.9:
					solid += 1
		if solid < 20 or img.get_pixel(0, 0).a > 0.5:
			blank.append(kind)
	_check(blank.is_empty(), "every sprite draws a shape on a clear background %s" % [blank])
	var fb := FxCatalog.recipe("newchamp:Q", "skillshot")
	_check(fb.shape != "" and fb.motif != "" and fb == FxCatalog.recipe("newchamp:Q", "skillshot"), "an unknown ability gets a stable fallback recipe")


## Kits that are not one Voyager's (visuals/fx_kits/).
const SHARED_KITS := ["spell", "item"]


## Every Voyager kit (visuals/fx_kits/): a real Voyager, its own shader, names
## no other kit or the shared tables use, and casts that stand up off the floor.
## The spell and item kits serve all their keys from one file, draw the whole
## cast themselves and need no floor pattern.
func _test_kits() -> void:
	var ids := []
	for d in ChampionSelect.find_champions():
		ids.append(d.resource_path.get_file().get_basename())
	var names := {}
	for n in AbilityFx.GROUNDS.keys() + AbilityFx.SHAPES:
		names[n] = "the shared tables"
	var bad := []
	var kits := 0
	for file in DirAccess.get_files_at("res://visuals/fx_kits"):
		if file.get_extension() != "gd" or file == "fx_kit.gd":
			continue
		kits += 1
		var id := file.get_basename()
		var kit := FxKit.of(id)
		var shared := id in SHARED_KITS and not kit.plain
		if not (id in ids or shared) or kit != FxKit.of(id + ":Q") or kit != FxKit.of("passive:" + id + "/x"):
			bad.append(id + " is not a Voyager's kit")
			continue
		if shared and kit.grounds.is_empty():
			pass
		elif kit.shader == null or kit.shader.resource_path != "res://visuals/fx_kits/%s.gdshader" % id \
				or not kit.shader.code.contains("fx_ground_frame.gdshaderinc"):
			bad.append(id + " needs its own ground shader with the shared rim")
		for n in kit.grounds + kit.shapes:
			if names.has(n):
				bad.append("%s's %s is also in %s" % [id, n, names[n]])
			names[n] = id
		for k in FxCatalog.RECIPES:
			if FxCatalog.RECIPES[k][4] != "kit" or FxKit.of(k) != kit:
				continue
			var here := Node3D.new()
			add_child(here)
			AbilityFx.cast_form(here, FxCatalog.recipe(k))
			if not _stands(here):
				bad.append("%s's cast stays flat on the floor" % k)
			here.free()
		for sh in kit.shapes:
			var node := Node3D.new()
			kit.head(node, {"key": id + ":Q", "color": Color.CYAN, "accent": Color.WHITE, "shape": sh}, 0.6)
			if node.get_child_count() == 0:
				bad.append("%s's %s head is empty" % [id, sh])
			node.free()
	_check(kits >= 3 and bad.is_empty(), "%d Voyager effect kits are complete %s" % [kits, bad])
	_check(FxKit.of("newchamp:Q") == null and FxKit.of("") == null, "unknown keys have no kit")


## A shot, and a fog where nothing can be seen, for _test_kit_safety.
class FakeRunner extends Node3D:
	var team := 0
	var dashing := true


class FakeShot extends Node3D:
	var team := 0


class AllFog:
	func point_seen(_team: int, _at: Vector2) -> bool:
		return false

	func is_visible_to(_team: int, _u) -> bool:
		return false


## Every place is seen, but no unit on it: a stealthed enemy.
class AllStealth extends AllFog:
	func point_seen(_team: int, _at: Vector2) -> bool:
		return true


## Only one side of x = 2.5 is seen, with the units that stand on it.
class HalfFog extends AllFog:
	var side := 1.0

	func _init(s: float) -> void:
		side = s

	func point_seen(_team: int, at: Vector2) -> bool:
		return (at.x - 2.5) * side > 0.0

	func is_visible_to(_team: int, u) -> bool:
		return point_seen(_team, Vector2(u.global_position.x, u.global_position.z))


## Stands in for a Voyager that Jump Drive just moved.
class FakeJumper extends FakeShot:
	var radius := 0.6
	var stealthed := false


## Counts the passives it is asked to draw on a target, for _test_kit_safety.
class CountingKit extends FxKit:
	var drawn := 0

	func struck(_ev: Dictionary, _u, _target, _root: Node3D, _rec: Dictionary) -> bool:
		drawn += 1
		return true


## What a kit must survive: hooks it doesn't fill in, units that leave, zones
## without a duration. And it must never show what the fog hides.
func _test_kit_safety() -> void:
	var plain := FxKit.new()
	var missing := []
	for hook in ["cast", "warn", "land", "fill", "aura", "help", "head", "acted", "cone", "trail",
			"hit", "tether", "caught", "dash", "idle", "dress", "struck", "charging", "lit"]:
		if not plain.has_method(hook):
			missing.append(hook)
	_check(missing.is_empty(), "a kit can leave out any hook (missing %s)" % [missing])
	_check(not FxKit.of("flashpoint").help(null, {}, 1.0, null, null), "a kit without its own help() leaves the plain link")

	var here := Node3D.new()
	add_child(here)
	var short := false
	for i in 4:
		short = short or RiseFx.piece_life(0.0, i) <= 0.0
	_check(not short, "a zone with no duration still has a life above zero")

	var world = Game.world
	var vision = Game.vision
	Game.world = here
	Game.spectating = true
	Game.spectate_team = Game.TEAM_BLUE
	var made := {}
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		Game.vision = AllFog.new()
		var shot := FakeShot.new()
		shot.team = team
		here.add_child(shot)
		var head := Node3D.new()
		shot.add_child(head)
		FxKit.of("rime").head(head, FxCatalog.recipe("rime:Q"), 0.6)
		var path = head.get_child(head.get_child_count() - 1)
		var before := here.get_child_count()
		path._process(0.0)
		shot.position.x += 1.0
		path._process(0.0)
		made[team] = here.get_child_count() - before
	_check(made[Game.TEAM_BLUE] == 1 and made[Game.TEAM_RED] == 0, "Ice Lance leaves no spikes in the fog for an enemy to see (%s)" % [made])

	# WakeFx: the same rule for what any dash or shot drops, for both viewers.
	var dropped := {}
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		Game.vision = AllFog.new()
		var shot := FakeShot.new()
		shot.team = team
		here.add_child(shot)
		var count := [0]
		var wake := WakeFx.after(shot, 0.5, func(_root: Node3D, _way: Vector3, _n: int) -> void: count[0] += 1)
		wake._process(0.01)
		shot.position.x += 1.1
		wake._process(0.01)
		dropped[team] = count[0]
	_check(dropped[Game.TEAM_BLUE] == 2 and dropped[Game.TEAM_RED] == 0, "a wake drops its pieces, but none in the fog for an enemy to see (%s)" % [dropped])
	var steam := VentFx.open(here, Color.GRAY, Color.WHITE, [[Vector3.ZERO, Vector3.UP, 0.5, 0.0]], 2.0)
	var blow: Node = steam.get_child(0)
	steam.age = 1.0
	blow._process(0.0)
	var again: float = blow.data[0].r
	for i in 9:
		steam.age = 1.0 + i
		blow._process(0.0)
	_check(again > 0.0 and blow.data.all(func(d: Color) -> bool: return d.a == 0.0), "a vent keeps blowing, then stops when its time is up")
	for secs in [0.2, 0.5, 0.75, 1.5]:
		var hiss := VentFx.open(here, Color.GRAY, Color.WHITE, [[Vector3.ZERO, Vector3.UP, 0.5, 0.1]], secs, 0.6, 5)
		var over := 0.0
		var puffs := 0
		for d: Color in hiss.get_child(0).data:
			if d.a > 0.0:
				puffs += 1
				over = maxf(over, d.r + d.g)
		_check(puffs > 0 and over <= 0.1 + secs + 0.13, "a %.2f s hiss is over in time (%d puffs, last gone at %.2f s)" % [secs, puffs, over])

	# What leads a dash hides with the unit, and leaves no sparks on the hidden part.
	Game.vision = null
	var runner := FakeRunner.new()
	runner.visible = false
	here.add_child(runner)
	var bow := WakeFx.lead(runner, 1.0)
	var sparks := CPUParticles3D.new()
	bow.add_child(sparks)
	_check(not bow.visible, "a hidden unit's dash shows nothing, not even for one frame")
	bow._process(0.01)
	var quiet := not sparks.emitting
	runner.visible = true
	bow._process(0.01)
	_check(quiet and bow.visible and sparks.emitting, "its sparks start only once the unit is seen")
	runner.visible = false
	bow._process(0.01)
	_check(not bow.visible and not sparks.emitting, "and stop when it goes out of sight again")

	# A wall that was already up when a player joined is not welded together again.
	var welds := {}
	for wait in [0.4, 0.0]:
		var wall := Construct.new()
		wall.kind = "wall"
		wall.visual_only = true
		wall.delay = wait
		wall.duration = 5.0
		wall.a = Vector3(-2, 0, 0)
		wall.b = Vector3(2, 0, 0)
		var crew = FxKit.of("drydock").get_script().Crew.new()
		crew.kit = FxKit.of("drydock")
		crew.job = wall
		here.add_child(wall)
		wall.set_process(false)
		wall.add_child(crew)
		var had := here.get_child_count()
		wall._time = 0.5
		crew._process(0.01)
		welds[wait] = here.get_child_count() - had
	_check(welds[0.4] > 1 and welds[0.0] == 0, "a wall already standing is not built again for someone who joins (%s)" % [welds])

	Game.vision = null
	var from := Node3D.new()
	var to := Node3D.new()
	here.add_child(from)
	here.add_child(to)
	to.position.x = 3.0
	var chain = FxKit.of("keel").get_script().Chain.new()
	chain.from = from
	chain.to = to
	chain.link = BoxMesh.new()
	here.add_child(chain)
	chain._process(0.2)
	var shown: bool = chain.visible
	to.visible = false
	chain._process(0.01)
	_check(shown and not chain.visible, "Keel's chain hides when either end can't be seen")
	to.visible = true
	var cord := StrandFx.cord(from, to, 1.0, ["1060C0", "60C0FF", "FFFFFF"], ["403020", "C0A060", "FFFFFF"])
	cord._process(0.5)
	var tied: bool = cord.visible and is_equal_approx(cord.global_basis.y.length(), Vector3(3.0, -0.1, 0).length())
	to.visible = false
	cord._process(0.01)
	_check(tied and not cord.visible, "a cord reaches from one unit to the other and hides when either can't be seen")
	var counting := CountingKit.new()
	var kept = FxKit.of("passive:ballast")
	FxKit._kits["passive:ballast"] = counting
	var passive := FxCatalog.recipe("passive:ballast")
	var hidden := AbilityFx._struck({}, from, to, passive)
	to.visible = true
	var seen := AbilityFx._struck({}, from, to, passive)
	_check(seen and not hidden and counting.drawn == 1, "a passive is drawn on its target only while the viewer sees it")
	var caster := Unit.new()
	var foe := Unit.new()
	for unit in [caster, foe]:
		unit.set_process(false)
		here.add_child(unit)
	foe.visible = false
	var roots := get_tree().get_node_count_in_group("ability_fx")
	AbilityFx.passive({"unit": caster, "tgt": foe, "st": "passive:ballast", "pe": "repel"})
	# One root rides on the caster; nothing is drawn at or toward the target.
	var drawn := get_tree().get_node_count_in_group("ability_fx") - roots
	_check(drawn <= 1, "a passive draws nothing at a target the viewer can't see (%d roots)" % drawn)
	FxKit._kits["passive:ballast"] = kept
	here.remove_child(to)
	chain._process(0.01)
	cord._process(0.01)
	_check(chain.is_queued_for_deletion() and cord.is_queued_for_deletion(), "a chain or cord goes when either end leaves the match")
	_check(StrandFx.cord(from, to, 1.0, ["1060C0", "60C0FF", "FFFFFF"]) == null, "no cord is tied to someone who has left the match")
	here.add_child(to)
	var holder := Node3D.new()
	cord = StrandFx.cord(from, to, 60.0, ["1060C0", "60C0FF", "FFFFFF"])
	cord.held = holder.is_inside_tree
	holder.free()
	cord._process(0.01)
	_check(cord.is_queued_for_deletion(), "a cord lets go when whatever held it is gone")
	var before := here.get_child_count()
	var double := FxCatalog.recipe("mirage:W")
	var riding := Node3D.new()
	from.add_child(riding)
	FxKit.of("mirage").help(riding, double, 1.0, from, to)
	_check(double.get("quiet", false) and riding.get_child_count() == 0 and here.get_child_count() == before + 1
			and here.get_child(before).name != "Cord", "Mirage's Double draws one haze in the world and nothing on the real one")
	# Her shield is told as "buffed", like every plain ally shield.
	var orbit := FxCatalog.recipe("orrery:Q")
	orbit["cue"] = "buffed"
	var worn := from.get_child_count()
	FxKit.of("orrery").help(riding, orbit, 1.0, from, from)
	_check(from.get_child_count() == worn + 1, "Set Orbit's rings swing shut around the ally it shields")
	var dying := Unit.new()
	dying.set_process(false)
	here.add_child(dying)
	cord = StrandFx.cord(from, dying, 60.0, ["1060C0", "60C0FF", "FFFFFF"])
	dying.alive = false
	cord._process(0.01)
	_check(cord.is_queued_for_deletion(), "a cord lets go of a unit that dies")
	var fallen := Unit.new()
	fallen.set_process(false)
	here.add_child(fallen)
	var gears := AbilityFx.attach_root(fallen, 60.0)
	GearFx.tie(gears)
	gears.get_child(0)._process(0.01)
	var rode: bool = not gears.is_queued_for_deletion()
	fallen.alive = false
	gears.get_child(0)._process(0.01)
	_check(rode and gears.is_queued_for_deletion(), "gears, plates and beacons leave a unit that goes down")
	var far := [0.2]
	var winch := GearFx.reel(here, 4, 5.0, Color.GRAY, ["403020", "C0A060", "FFFFFF"], 0.45, 1.0, func() -> float: return far[0])
	var wound: bool = is_zero_approx(winch.reach)
	far[0] = 7.0
	winch._process(0.01)
	_check(wound and is_equal_approx(winch.reach, 7.0), "a winch starts wound up and follows a reach that grew")
	# Jump Drive draws each of its two ends only on ground the viewer sees.
	for way in [["everything in fog", AllFog.new(), 0], ["the landing in sight", HalfFog.new(1.0), 1], ["the start in sight", HalfFog.new(-1.0), 1]]:
		for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
			Game.vision = way[1]
			var jumper := FakeJumper.new()
			jumper.team = team
			here.add_child(jumper)
			var trail := JumpTrail.new()
			trail.name = "JumpTrail"
			jumper.add_child(trail)
			trail._process(0.01)
			jumper.position.x = 5.0
			var was := here.get_child_count()
			var at := Node3D.new()
			FxKit.of("spell:jump_drive").acted({"x": 5.0, "z": 0.0}, jumper, at, FxCatalog.recipe("spell:jump_drive"))
			at.free()
			var ends := here.get_child_count() - was
			var due: int = 2 if team == Game.TEAM_BLUE else way[2]
			_check(ends == due, "Jump Drive with %s draws %d of its ends to %s" % [way[0], due, "its own team" if team == Game.TEAM_BLUE else "an enemy"])
	Game.vision = AllStealth.new()
	var sneak := FakeJumper.new()
	sneak.team = Game.TEAM_RED
	sneak.stealthed = true
	here.add_child(sneak)
	var given := here.get_child_count()
	for id in ["jump_drive", "sprint_jets", "relay_transit"]:
		var at := Node3D.new()
		here.add_child(at)
		given += 1
		FxKit.of("spell:" + id).acted({"x": 5.0, "z": 0.0}, sneak, at, FxCatalog.recipe("spell:" + id))
		_check(not at.visible and here.get_child_count() == given, "%s from a stealthed enemy draws nothing" % id)
	var traveler := FakeJumper.new()
	here.add_child(traveler)
	var gate := TransitGate.raise(here, traveler, 4.0, Color.PURPLE, Color.CYAN)
	gate._process(0.2)
	var stood := _stands(gate)
	traveler.team = Game.TEAM_RED
	gate.with_champ = true
	gate._process(0.01)
	_check(not gate.visible, "a gate hides while its Voyager is out of sight")
	var far_gate := TransitGate.raise(here, traveler, 4.0, Color.PURPLE, Color.CYAN)
	traveler.free()
	far_gate._process(0.1)
	far_gate._process(1.0)
	_check(not far_gate.is_queued_for_deletion() and far_gate._over < 0.0, "the far gate stands for the channel's time when its Voyager isn't known here")
	gate._process(0.2)
	gate._process(0.5)
	_check(stood and gate.is_queued_for_deletion(), "a transit gate stands up, and goes when its Voyager does")
	dying.alive = true
	dying.shield = 50.0
	var shell := OrbitFx.wear(dying, "Shell", 3.0, true)
	shell._process(1.0)
	var held := not shell.is_queued_for_deletion()
	dying.shield = 0.0
	shell._process(0.1)
	var timed := OrbitFx.wear(dying, "Coat", 3.0)
	timed._process(2.9)
	held = held and not timed.is_queued_for_deletion()
	timed._process(0.2)
	_check(held and shell.is_queued_for_deletion() and timed.is_queued_for_deletion(), "worn pieces last as long as the shield or the buff does")
	to.free()
	Game.spectating = false
	Game.spectate_team = -1
	Game.vision = vision
	Game.world = world
	here.free()


## Whether anything under `root` stands well above the floor.
func _stands(root: Node3D) -> bool:
	for n in root.find_children("*", "Node3D", true, false):
		# The shared tools' pieces say how high they reach.
		var tall = n.get("tall")
		if tall != null and tall + n.global_position.y > 0.4:
			return true
		if n is MeshInstance3D and (n.global_transform * n.get_aabb()).size.y > 0.4:
			return true
	return false


func _test_headless_off() -> void:
	print("\n== Headless server")
	AbilityFx.force = false
	var holder := Node.new()
	add_child(holder)
	_check(FxDirector.attach(holder) == null, "no effects are built without a display")
	holder.free()


# --------------------------------------------------------------- champions

func _start_match(d: ChampionData) -> Node:
	Game.picked_champion = d
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	OpenDeck.clear()
	var main := get_tree().current_scene
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	return main


func _place(u, at: Vector3) -> void:
	if not u.alive and u.has_method("revive_now"):
		u.revive_now()
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position
	u.move_target = null
	u.attack_target = null


## Effect roots made so far (counted as they enter the tree; they free
## themselves, so counting the live ones would miss fast effects).
var _made := 0


func _on_node_added(n: Node) -> void:
	if n is GeometryInstance3D:
		_drawn.append(n)
	if n.is_in_group("ability_fx"):
		_made += 1


## Geometry added this frame, looked at on the next one (its mesh and material
## are set by then).
var _drawn: Array = []
## Effect shaders seen on a mesh the loading screen doesn't prepare them for.
var _unprepared := {}
var _looks := {}


func _process(_delta: float) -> void:
	var nodes := _drawn
	_drawn = []
	for n in nodes:
		if is_instance_valid(n):
			_note_look(n)


## Every effect shader is drawn once behind the loading screen, on the same
## kind of mesh, so its first use in a fight doesn't stall (ShaderWarm).
func _note_look(n: GeometryInstance3D) -> void:
	var mesh: Mesh = null
	if n is MultiMeshInstance3D:
		mesh = n.multimesh.mesh if n.multimesh != null else null
	elif n is MeshInstance3D or n is CPUParticles3D:
		mesh = n.mesh
	if mesh == null:
		return
	for i in mesh.get_surface_count():
		var mat: Material = n.material_override
		if mat == null and n is MeshInstance3D:
			mat = n.get_surface_override_material(i)
		if mat == null:
			mat = mesh.surface_get_material(i)
		if not (mat is ShaderMaterial) or mat.shader == null:
			continue
		var path: String = mat.shader.resource_path
		if not (path.begins_with(ShaderWarm.DIR + "fx_") or path.begins_with(ShaderWarm.DIR + "model_fx_") or path.begins_with(ShaderWarm.KITS)):
			continue
		var strip := false
		var format := 0
		if mesh is ArrayMesh:
			format = mesh.surface_get_format(i)
			strip = mesh.surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLE_STRIP
		else:
			var arrays := mesh.surface_get_arrays(i)
			for k in arrays.size():
				if arrays[k] != null:
					format |= 1 << k
		_looks[path] = true
		if not ShaderWarm.covers(path, format, strip):
			_unprepared["%s with vertex data %d%s" % [path.get_file(), ShaderWarm.vertex_data(format), " (strip)" if strip else ""]] = true


func _test_prepared() -> void:
	print("\n== Prepared while loading")
	var stage := Node3D.new()
	add_child(stage)
	ShaderWarm.shared(stage)
	for d in ChampionSelect.find_champions():
		ShaderWarm.voyager(stage, d.resource_path.get_file().get_basename())
	var skins := VoyagerSkins.catalog().keys()
	for id in skins:
		ShaderWarm.skin(stage, id)
	var drawn := {}
	var exact := true
	for mi: MeshInstance3D in stage.get_children():
		if mi.material_override is ShaderMaterial:
			drawn[mi.material_override.shader.resource_path] = true
			exact = exact and ShaderWarm.covers(mi.material_override.shader.resource_path, mi.mesh.surface_get_format(0),
				mi.mesh.surface_get_primitive_type(0) == Mesh.PRIMITIVE_TRIANGLE_STRIP)
	_check(exact, "a prepared shader's mesh has the vertex data its row names")
	var missing := _looks.keys().filter(func(path): return not drawn.has(path))
	var unused := Array(ResourceLoader.list_directory(ShaderWarm.SKINS)).filter(func(file):
		return file.get_extension() == "gdshader" and not drawn.has(ShaderWarm.SKINS + file))
	_check(unused.is_empty(), "every skin's own effect shader is prepared for a skin that draws it %s" % [unused])
	_check(_looks.size() > 80 and missing.is_empty(), "the loading screen prepares every effect shader seen (%d; missing %s)" % [_looks.size(), missing])
	_check(not ShaderWarm.covers(ShaderWarm.DIR + "fx_swing.gdshader", Mesh.ARRAY_FORMAT_VERTEX), "a shader on another kind of mesh is noticed")
	_check(_unprepared.is_empty(), "on the kind of mesh each was drawn on (a new one needs a row in ShaderWarm) %s" % [_unprepared.keys()])
	stage.free()


func _fx_count() -> int:
	return _made


func _test_champion(d: ChampionData) -> void:
	var id: String = d.resource_path.get_file().get_basename()
	print("\n== %s (%s)" % [d.display_name, id])
	var main: Node = await _start_match(d)
	_check(main.get_node_or_null("FxDirector") != null, "the match has an effect director")
	var p = Game.player
	var ally = null
	var enemy = null
	for u in Game.units:
		if u.is_champion and u != p:
			if u.team == p.team and ally == null:
				ally = u
			elif u.team != p.team and enemy == null:
				enemy = u
	while p.level < 18:
		p.gain_xp(p.xp_to_next())
	p.skill_points = 20
	for k in p.ability_order:
		while p.order_level_ability(k):
			pass
	for k in p.ability_order:
		var a: AbilityData = p.abilities[k]
		var me := Vector3(-6, 0, 0)
		for held in [ally, enemy]:
			if held.carry != null:
				held.carry.finish("test")  # still riding from the key before
		_place(p, me)
		_place(ally, me + Vector3(0, 0, 2.5))
		for held in [ally, enemy, p]:
			if held.carry != null:
				held.carry.finish("test")  # still riding from the key before
		var gap := 4.0
		if a.kind == "lug_wrench":
			gap = 1.5
		elif a.is_kit() and a.cast_range > 0.0:
			gap = minf(gap, a.cast_range * 0.7)
		_place(enemy, me + Vector3(gap, 0, 0))
		enemy.hp = enemy.max_hp
		ally.hp = ally.max_hp * 0.5
		p.mana = p.max_mana
		p.stun_time = 0.0
		p.cooldowns[k] = 0.0
		p.dashing = false
		p.scatter_time = 0.0
		p.targetable = true
		await _frames(2)
		if a.kind in ["reform", "flock_strike"]:
			# Reform needs Flock Mark on the target; both need fresh vision of it.
			enemy.flock_by = p
			enemy.flock_stacks = 1
			enemy.flock_time = 5.0
			await get_tree().create_timer(0.3).timeout
		if a.kind == "gather":
			# Gather pulls the caster's own debris: drop one near the enemy.
			p._debris_ready_at = 0.0
			p.drop_debris(enemy.global_position)
			await _frames(2)
		var stow_minion: Minion = null
		if a.kind in ["gut_hook", "jump_ship", "close_pass", "escape_velocity", "controlled_demolition", "outer_door"]:
			# Stowaway's melee reach: stand next to the enemy (fresh vision).
			enemy.knocked = false
			_place(enemy, me + Vector3(1.6, 0, 0))
			await get_tree().create_timer(0.3).timeout
		if a.kind == "stow":
			# Stow rides a lane minion: give her one to dive into.
			stow_minion = Minion.new()
			stow_minion.configure("melee", p.team)
			stow_minion.acquire_range = 0.0
			p.get_parent().add_child(stow_minion)
			stow_minion.global_position = me + Vector3(-1.5, 0, 0)
			stow_minion.set_process(false)
		# An ability may hold its own Voyager in stasis for a while.
		for i in 40:
			if not p.in_stasis():
				break
			await _wait(0.1)
		_events.clear()
		var before := _fx_count()
		var aim: Vector3 = ally.global_position if a.kind.begins_with("ally_") or a.kind in ["belt_lend", "storm", "homing_beacon"] or (a.kind == "haste" and a.zone_radius > 0.0) else enemy.global_position
		if stow_minion != null:
			aim = stow_minion.global_position
		if a.kind == "drawbar":
			preload("res://tests/coupler_fixture.gd").link_enemy(p, enemy)
		var ok: bool = p.cast(k, aim)
		if ok and a.is_charged():
			# Hold-to-charge (Reel In): pressing starts the charge; let go (a tap).
			p.release_charge(aim)
		if a.kind == "phase_change":
			await _wait(a.delay + 0.1)
		await _frames(3)
		if stow_minion != null:
			StowawayKit.leave(p, false)
			stow_minion.queue_free()
		var cast_ev := _event("cast", p)
		_check(ok and cast_ev.get("st", "") == "%s:%s%s" % [id, k, str(a.brood_slot) if a.brood_slot > 0 else ""], "%s %s (%s) casts with recipe %s" % [k, a.display_name, a.kind, cast_ev.get("st", "none")])
		if a.projectile_windup > 0.0:
			await _wait(a.projectile_windup)
		var what := _ability_fx(a)
		_check(_fx_count() > before and what != "", "%s draws its effect (%d effect nodes%s)" % [k, _fx_count() - before, what])
		await _wait(a.duration + 0.1 if a.kind == "blowhole" else 0.6)
		if not p.alive:
			p.revive_now()
		if p.kit is HooAhnKit and k == "W":
			await _test_cannon(p, enemy)
	if d.passive != null:
		# An ability may hold its own Voyager in stasis for a while.
		for i in 40:
			if not p.in_stasis():
				break
			await _wait(0.1)
		_events.clear()
		var before := _fx_count()
		if d.passive.effect == "heal_near_target":
			# It only shows when it heals someone: put Bloom by the enemy, hurt.
			p.global_position = enemy.global_position + Vector3(1.0, 0, 0)
			p.hp = p.max_hp * 0.5
			p._passive_heal_ready.clear()
		if d.passive.effect == "clock":
			if not enemy.alive:
				enemy.revive_now()
			AbilityRunner.hit(p, enemy, 1.0, p.abilities.Q)
		else:
			if d.passive.effect == "tip_weight":
				HawserKit.tip_effect(p, enemy, false)
			else:
				p._fire_passive(d.passive, enemy)
		if d.passive.effect == "double_shot":
			_place(enemy, p.global_position + Vector3.RIGHT * 4.0)
			enemy.hp = enemy.max_hp
			p._release_attack(enemy)
			await _wait(d.passive.second_shot_delay + 0.1)
		await _frames(2)
		var ev := _event("passive", p)
		if d.passive.effect == "double_shot":
			_check(ev.get("pe") == "double_shot" and _events.any(func(event): return event.get("pe") == "double_shot_fire"), "Courier's Rhythm shows both the charge and the second shot")
		var shown := EpochClock.find(enemy, p) != null if d.passive.effect == "clock" else _fx_count() > before
		_check(ev.get("st", "") == "passive:" + id and shown, "passive %s plays with recipe %s" % [d.passive.display_name, ev.get("st", "none")])


## Hoo-Ahn's three Cannon form abilities, once Unfold is done. Folds it again
## for the rest.
func _test_cannon(p: Champion, enemy: Champion) -> void:
	await _wait(0.4)
	for k in ["Q", "E", "R"]:
		enemy.hp = enemy.max_hp
		p.mana = p.max_mana
		_events.clear()
		var before := _fx_count()
		var ok: bool = p.cast(k, enemy.global_position)
		await _frames(3)
		var recipe: String = _event("cast", p).get("st", "none")
		_check(ok and recipe == "hoo_ahn:C" + k and _fx_count() > before, "Cannon form's %s draws with recipe %s" % [k, recipe])
		await _wait(0.8)
	p.kit.recast(p.abilities.R, Vector3.INF)
	p.kit.set_form(false)
	p.cooldowns.R = 0.0
	await _wait(0.2)


## What extra node `a`'s kind should have built, as text ("" if missing).
func _ability_fx(a: AbilityData) -> String:
	match a.kind:
		"skillshot", "hook", "grapple":
			for n in Game.world.get_children():
				if n is Skillshot and n.get_node_or_null("FxHead") != null:
					return ", shot head %s" % FxCatalog.recipe(n.fx_style).shape
			# A fast shot may already have hit: its hit burst counts.
			return ", hit burst" if _event("ability_hit", null).size() > 0 else ""
		"area":
			for n in Game.world.get_children():
				if n is AreaEffect and n.fx_style != "":
					return ", telegraph %s" % FxCatalog.recipe(n.fx_style).ground
			return ""
		"field":
			for n in Game.world.get_children():
				if n is FieldEffect and n.get_child_count() > 0:
					return ", zone %s" % FxCatalog.recipe(n.fx_style).ground
			return ""
		"ally_heal", "ally_shield", "haste":
			return ", buff" if not _event("buffed", null).is_empty() or not _event("shielded", null).is_empty() else ""
	return ", %s" % FxCatalog.recipe(_event("cast", null).get("st", "")).form


## The first effect event of `kind` (on unit `u`, or any unit with null).
func _event(kind: String, u) -> Dictionary:
	for ev in _events:
		if ev.e == kind and (u == null or ev.unit == u):
			return ev
	return {}


# ------------------------------------------------------ Monolith rework

## Monolith's DEV rework looks: the singularity hook head, the pull and
## lunge, Event Horizon's tiers, the 1.5 s Grav Well and the fading W trail.
func _test_monolith_rework() -> void:
	print("\n== Monolith rework effects")
	var d: ChampionData = load("res://data/monolith.tres")
	await _start_match(d)
	var p = Game.player
	var enemy = null
	for u in Game.units:
		if u.is_champion and u.team != p.team:
			enemy = u
			break
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_place(enemy, me + Vector3(12, 0, 0))
	await _frames(2)
	# The hook head: the black hole and the stones caught round it.
	var head := Node3D.new()
	add_child(head)
	AbilityFx._shape(head, FxCatalog.recipe("monolith:E", "hook"), 0.9)
	_check(FxCatalog.recipe("monolith:E").shape == "event" and head.get_child_count() >= 2, "Gravity Hook flies as a black hole (%d parts)" % head.get_child_count())
	head.free()
	# The pull and the lunge.
	var before := _fx_count()
	AbilityFx.gravity_hook_pull(p, enemy)
	await _frames(2)
	_check(_fx_count() - before >= 4, "Gravity Hook's catch draws the pull and the lunge (%d effect nodes)" % (_fx_count() - before))
	# Event Horizon: steps up with time inside, resets outside.
	var eh = p.find_child("EventHorizon", true, false)
	_check(eh != null, "Event Horizon's aura rides on Monolith")
	var tiers := [AbilityFx.event_horizon_tier(0.0), AbilityFx.event_horizon_tier(0.10), AbilityFx.event_horizon_tier(0.15),
		AbilityFx.event_horizon_tier(0.20), AbilityFx.event_horizon_tier(0.25), AbilityFx.event_horizon_tier(0.4)]
	_check(tiers == [0, 1, 2, 3, 4, 4], "Event Horizon's tiers are 10/15/20/25%% %s" % [tiers])
	if eh != null:
		_place(enemy, me + Vector3(1.5, 0, 0))
		await _wait(0.3)
		var t1: int = eh.level
		await _wait(2.1)
		var t3: int = eh.level
		_check(t1 == 1 and t3 == 3 and eh._marks.size() == 1, "Event Horizon grows on an enemy inside (tier %d, then %d after 2 s)" % [t1, t3])
		await _wait(1.2)
		_check(eh.level == 4, "Event Horizon caps at 25%% (tier %d)" % eh.level)
		_place(enemy, me + Vector3(8, 0, 0))
		await _wait(0.3)
		_check(eh.level == 0 and eh._marks.is_empty(), "Event Horizon resets when the enemy leaves (tier %d)" % eh.level)
		# A late observer can receive a higher tier before its own timer reaches it.
		p.puppet = true
		_place(enemy, me + Vector3(1.5, 0, 0))
		AbilityFx.passive({"unit": p, "st": "passive:monolith", "pe": "horizon_tick_4", "tgt": enemy})
		eh._process(0.3)
		_check(eh.level == 4, "replicated Event Horizon tier corrects the puppet immediately")
		p.puppet = false
	# Grav Well's lingering well, rimmed as a slow.
	var q: AbilityData = p.abilities["Q"]
	var field := FieldEffect.new()
	field.visual_only = true
	field.fx_style = "monolith:Q/well"
	field.caster = p
	field.team = p.team
	field.ability = q.duplicate()
	field.ability.duration = q.slow_field_duration
	field.ability.delay = 0.0
	Game.world.add_child(field)
	field.global_position = me + Vector3(3, 0, 0)
	await _frames(2)
	var well = null
	for child in Game.world.get_children():
		if child is AbilityFx.GravWell and child.global_position.is_equal_approx(field.global_position):
			well = child
			break
	_check(well != null and int(well.mat.get_shader_parameter("rim_style")) == 2, "Grav Well leaves a well with a slow rim")
	p.global_position += Vector3(2, 0, 0)
	await _frames(2)
	_check(well != null and Game.flat_dist(well.global_position, p.global_position) < 0.01, "visual-only Grav Well follows its caster")
	await _wait(1.7)
	_check(not is_instance_valid(field) and is_instance_valid(well), "Grav Well particles outlive the gameplay field")
	await _wait(0.7)
	_check(not is_instance_valid(well), "Grav Well's well is gone after its particle tail")
	# Mass Shell's slipstream fades over 2.5 s.
	var trail := AbilityFx.speed_trail(p, 2.5)
	await _wait(1.25)
	var mid: float = trail.parts[0].color.a if is_instance_valid(trail) else -1.0
	_check(mid > 0.3 and mid < 0.7, "Mass Shell's speed trail is half faded at 1.25 s (alpha %.2f)" % mid)
	await _wait(2.4)
	_check(not is_instance_valid(trail), "Mass Shell's speed trail is gone after 2.5 s")


# ---------------------------------------------------------- items, spells

## Summit's effects (DEV), drawn straight from their hooks so they are
## checked even before Summit's data lands: Rockfall's two rings and landing,
## Axe Drop's crack, Bound's marker and landing, Peak Drop's beacon and
## late warning circle, Second Wind's shell, streaks and mist.
func _test_summit_fx() -> void:
	print("\n== Summit effects")
	var tint := Color("ffd27a")
	var keys := ["summit:Q", "summit:W", "summit:E", "summit:R", "passive:summit", "passive:summit/second_wind"]
	var far := []
	for k in keys:
		var c: Color = FxCatalog.recipe(k).color
		var gap := absf(c.ok_hsl_h - tint.ok_hsl_h) * 360.0
		if not FxCatalog.RECIPES.has(k) or minf(gap, 360.0 - gap) > 40.0:
			far.append(k)
	_check(far.is_empty(), "Summit's recipes are all there, in its gold %s" % [far])
	var shared := []
	for k in FxCatalog.RECIPES:
		if FxCatalog.RECIPES[k][2] == "scree" and not str(k).contains("summit"):
			shared.append(k)
	_check(shared.is_empty(), "Summit's scree motif is its own %s" % [shared])
	_check(FxCatalog.passive_key("passive:summit", "second_wind") == "passive:summit/second_wind", "Second Wind has its own recipe")
	var d: ChampionData = load("res://data/astronaut.tres")
	await _start_match(d)
	var p = Game.player
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	await _frames(2)
	# Rockfall: outer and inner rings, the core read from the zone.
	var q := _summit_zone("summit:Q", p.team, me + Vector3(4, 0, 0), 3.5, 0.5)
	q.set_meta("inner_radius", 1.6)
	Game.world.add_child(q)
	q.global_position = me + Vector3(4, 0, 0)
	await _frames(2)
	var mark = _child_of_type(q, AbilityFx.SummitMark)
	_check(mark != null and mark.mats.size() == 2 and mark.rings.size() == 1 and is_equal_approx(mark.rings[0].scale.x, 1.6),
		"Rockfall shows its field and a %.1f m stun core" % (mark.rings[0].scale.x if mark != null and mark.rings.size() > 0 else -1.0))
	_check(mark != null and int(mark.mats[0].get_shader_parameter("rim_style")) == 2 and int(mark.mats[1].get_shader_parameter("rim_style")) == 1,
		"Rockfall's field has a slow rim and its core a hazard rim")
	var before := _fx_count()
	await _wait(0.6)
	_check(_fx_count() - before >= 2, "Rockfall drops boulders and lands (%d effect nodes)" % (_fx_count() - before))
	# Axe Drop: glint, then the crack.
	before = _fx_count()
	AbilityFx.cast({"unit": p, "st": "summit:W", "ak": "cone", "px": me.x + 4.0, "pz": me.z, "dl": 0.25, "rng": 4.0})
	FxDirector.play({"e": "axe_drop_strike", "unit": p, "x": me.x, "z": me.z, "px": me.x + 1, "pz": me.z, "rng": 4.0, "width": 3.0})
	await _wait(0.35)
	var segs := 0
	for n in get_tree().get_nodes_in_group("ability_fx"):
		for c in n.get_children():
			if c is MeshInstance3D and c.mesh is BoxMesh:
				segs += 1
	_check(_fx_count() - before >= 3 and segs >= 6, "Axe Drop glints, then cracks forward (%d effect nodes, %d crack segments)" % [_fx_count() - before, segs])
	# Bound: take-off and marker from the cast, landing from its zone.
	before = _fx_count()
	AbilityFx.cast({"unit": p, "st": "summit:E", "ak": "engage_dash", "px": me.x + 4.0, "pz": me.z, "dl": 0.0, "rng": 5.0})
	var e := _summit_zone("summit:E", p.team, me, 1.8, 0.0)
	Game.world.add_child(e)
	await _frames(3)
	_check(_fx_count() - before >= 4, "Bound draws take-off, landing marker and landing (%d effect nodes)" % (_fx_count() - before))
	# Peak Drop: the beacon stays behind; the landing circle shows late.
	AbilityFx.cast({"unit": p, "st": "summit:R", "ak": "long_jump", "px": me.x + 10.0, "pz": me.z, "dl": 1.5, "rng": 20.0})
	await _frames(2)
	_check(Game.world.find_child("SummitBeacon", true, false) != null, "Peak Drop leaves a beacon where Summit rose")
	AbilityFx.viewer_team = 1 - p.team
	var r := _summit_zone("summit:R", p.team, me + Vector3(10, 0, 0), 3.0, 1.5)
	Game.world.add_child(r)
	r.global_position = me + Vector3(10, 0, 0)
	await _wait(0.3)
	var rm = _child_of_type(r, AbilityFx.SummitMark)
	var hidden_early: bool = rm != null and float(rm.mats[0].get_shader_parameter("fade")) == 0.0 and not rm.shadow.visible and not rm.own_ring.visible
	await _wait(0.75)
	var shown_late: bool = rm != null and float(rm.mats[0].get_shader_parameter("fade")) == 1.0 and rm.shadow.visible
	_check(hidden_early and shown_late, "Peak Drop's circle and shadow show enemies only the last 0.75 s (early hidden %s, late shown %s)" % [hidden_early, shown_late])
	AbilityFx.viewer_team = -1
	before = _fx_count()
	await _wait(0.6)
	_check(_fx_count() - before >= 1, "Peak Drop lands in a snow-and-rock burst (%d effect nodes)" % (_fx_count() - before))
	# Second Wind.
	AbilityFx.passive({"unit": p, "st": "passive:summit", "pe": "second_wind"})
	await _frames(2)
	var sw = p.find_child("SummitSecondWind", true, false)
	_check(sw != null and sw.get_child_count() >= 3, "Second Wind shows its shell, regen mist and pack drop")
	await _wait(3.5)
	_check(is_instance_valid(sw), "Second Wind's regen mist is still up at 3.5 s")


func _summit_zone(style: String, team: int, at: Vector3, r: float, delay: float) -> AreaEffect:
	var z := AreaEffect.new()
	z.visual_only = true
	z.fx_style = style
	z.team = team
	z.radius = r
	z.delay = delay
	z.position = Vector3(at.x, 0.0, at.z)
	return z


func _child_of_type(n: Node, type) -> Node:
	for c in n.get_children():
		if is_instance_of(c, type):
			return c
	return null


func _test_items_and_spells() -> void:
	print("\n== Item actives and spells")
	await _start_match(ChampionSelect.find_champions()[0])
	var p = Game.player
	var ally = null
	var enemy = null
	for u in Game.units:
		if u.is_champion and u != p:
			if u.team == p.team and ally == null:
				ally = u
			elif u.team != p.team and enemy == null:
				enemy = u
	for it in Shop.all_items():
		if it.active == null:
			continue
		var me := Vector3(-6, 0, 0)
		_place(p, me)
		_place(ally, me + Vector3(0, 0, 2.5))
		_place(enemy, me + Vector3(4, 0, 0))
		p.stasis_time = 0.0
		p.targetable = true
		p.dashing = false
		for i in p.inventory.slots.size():
			p.inventory.slots[i] = null
		p.inventory.add(it)
		p.inventory.active_cooldowns = {}
		p.inventory.notify_changed()
		await _frames(2)
		# An ability may hold its own Voyager in stasis for a while.
		for i in 40:
			if not p.in_stasis():
				break
			await _wait(0.1)
		_events.clear()
		var before := _fx_count()
		var aim: Vector3 = ally.global_position if it.active.kind in ["ally_stasis", "ally_dash", "ally_amplify"] else enemy.global_position
		var ok: bool = p.use_active(0, aim)
		await _frames(3)
		var ev := _event("cast", p)
		_check(ok and ev.get("st", "") == "item:" + it.id and _fx_count() > before, "%s (%s) plays recipe %s" % [it.display_name, it.active.kind, ev.get("st", "none")])
		await _wait(0.5)
	for s in Spells.all():
		var me := Vector3(-6, 0, 0)
		if not p.alive:
			p.revive_now()
		_place(p, me)
		_place(enemy, me + Vector3(4, 0, 0))
		p.stasis_time = 0.0
		p.cc_immune_time = 0.0
		if p.has_method("cancel_channel"):
			p.cancel_channel()
		p.set_spells([s])
		p.hp = p.max_hp * 0.5
		var aim: Vector3 = enemy.global_position
		if s.kind == "salvage_claw":
			for u in Game.units:
				if u is Minion and u.team != p.team and u.alive:
					_place(u, me + Vector3(3, 0, 1))
					aim = u.global_position
					break
		if s.kind == "revive":
			p.die(null)
		if s.kind == "transit":
			aim = p.spawn_point
		Game.match_time = maxf(Game.match_time, s.usable_from + 1.0)
		await _frames(2)
		# An ability may hold its own Voyager in stasis for a while.
		for i in 40:
			if not p.in_stasis():
				break
			await _wait(0.1)
		_events.clear()
		var before := _fx_count()
		var ok: bool = p.use_spell(0, aim)
		await _frames(3)
		var ev := _event("cast", p)
		_check(ok and ev.get("st", "") == "spell:" + s.id and _fx_count() > before, "%s (%s) plays recipe %s (%d effect nodes)%s" % [s.display_name, s.kind, ev.get("st", "none"), _fx_count() - before, "" if ok else " (" + p.last_spell_error + ")"])
		if s.kind in ["burn", "jammer", "salvage_claw"]:
			_check(_event("spell_hit", null).get("st", "") == "spell:" + s.id, "%s draws its beam to the target" % s.display_name)
		await _wait(0.4)


# ---------------------------------------------------------------- statuses

func _test_statuses() -> void:
	print("\n== Statuses")
	await _start_match(ChampionSelect.find_champions()[1])
	var u = null
	for v in Game.units:
		if v.is_champion and v.team != Game.player.team:
			u = v
			break
	_place(u, Vector3(-4, 0, 0))
	await _wait(0.4)
	var sfx: StatusFx = u.get_node_or_null("StatusFx")
	_check(sfx != null, "units get their status effects")
	if sfx == null:
		return
	# Pet-only statuses (Solar Flare, Red Giant) show on a pet.
	var pet := Pet.new()
	var pd := PetData.new()
	pet.setup(u, pd)
	u.get_parent().add_child(pet)
	pet.global_position = Vector3(4, 0, 4)
	await _wait(0.6)
	var pet_sfx: StatusFx = pet.get_node_or_null("StatusFx")
	_check(pet_sfx != null, "pets get their status effects")
	_status_koi = PrismKoiCamp.new()
	_place(u, Vector3(-4, 0, -4))
	u.set_process(false)
	_status_koi.position = Vector3(-45, 0, -45)
	_status_koi.owner_team = u.team
	var had_koi := Game.map_info.has("koi")
	var original_koi: Array = Game.map_info.get("koi", [])
	Game.map_info["koi"] = original_koi + [_status_koi]
	var minion := Minion.new()
	minion.configure("melee", u.team)
	u.get_parent().add_child(minion)
	minion.global_position = Vector3(-4, 0, 4)
	Offstage.enabled = false  # the test camera may drift off it
	minion.set_process(false)
	await _wait(0.6)
	var minion_sfx: StatusFx = minion.get_node_or_null("StatusFx")
	_check(minion_sfx != null, "minions get their status effects")
	for id in StatusFx.IDS:
		var who = pet if id in PET_STATUSES else (minion if id in MINION_STATUSES else u)
		var fx: StatusFx = pet_sfx if id in PET_STATUSES else (minion_sfx if id in MINION_STATUSES else sfx)
		if fx == null:
			continue
		_clear(who)
		await _frames(2)
		_set_status(who, id, true)
		if who == minion:
			await _wait(0.3)
		else:
			await _frames(2)
		if id in StatusFx.MARKS:
			await _wait(0.1)
			# Marks stand on the unit with their count (MarkFx).
			var kind: String = {"nightmarked": "night", "flocked": "flock", "shredded": "shred"}[id]
			var marks: MarkFx = fx.get_node_or_null("MarkFx")
			_check(marks != null and marks._sets.has(kind) and marks._sets[kind].count > 0, "%s stands on the unit, one piece per stack" % id)
			_set_status(who, id, false)
			await _wait(0.1)
			_check(marks != null and (not marks._sets.has(kind) or marks._sets[kind].count == 0), "%s goes when it ends" % id)
			continue
		var n: Node = fx.get_node_or_null(id)
		var others := []
		for other in StatusFx.IDS:
			var on := fx.get_node_or_null(other)
			if other != id and on != null and on.get_meta("on", false):
				others.append(other)
		_check(n != null and n.get_meta("on", false) and n.get_child_count() > 0 and others.is_empty(),
			"%s shows its own effect%s" % [id, (" (also showing %s)" % [others]) if not others.is_empty() else ""])
		_set_status(who, id, false)
		if who == minion:
			await _wait(0.3)
		else:
			await _frames(2)
		_check(n != null and not n.get_meta("on", true), "%s hides when it ends" % id)
		if id == "brood" and n != null:
			# One icon per buff, side by side.
			_set_status(minion, "brood", true)
			minion.druid_focus_until = Game.match_time + 3.0
			minion.druid_trample = true
			await _wait(0.3)
			var shown := []
			for ic in n.find_children("*", "MeshInstance3D", true, false):
				if ic.get_parent() is StatusFx.BroodIcons and ic.is_visible_in_tree():
					shown.append(str(ic.name))
			_check(shown.size() == 2 and "rally" in shown and "trample" in shown, "brood buffs show one icon each (%s)" % [shown])
			_set_status(minion, "brood", false)
			minion.druid_focus_until = 0.0
			minion.druid_trample = false
	_clear(u)
	if had_koi:
		Game.map_info["koi"] = original_koi
	else:
		Game.map_info.erase("koi")
	_status_koi.free()
	_status_koi = null
	pet.queue_free()
	minion.queue_free()


func _clear(u) -> void:
	for id in StatusFx.IDS:
		if (u is Pet) == (id in PET_STATUSES) and (u is Minion) == (id in MINION_STATUSES):
			_set_status(u, id, false)


## Turns status `id` on or off on `u` the way the simulation would.
func _set_status(u, id: String, on: bool) -> void:
	var t := 3.0 if on else 0.0
	match id:
		"frightened":
			u.fright_time = t
		"asleep":
			u.sleep_time = t
		"steam_mantle":
			if on and u.geyser == null:
				u.geyser = GeyserKit.new()
			if u.geyser != null:
				u.geyser.mantle_left = t
		"river_current":
			if is_instance_valid(_status_koi):
				_status_koi.current_until = Game.match_time + t
		"linked":
			u.linked_time = t
		"harmony":
			u.harmony_time = t
		"broadcasting":
			u.broadcast_time = t
		"orbit_spin":
			u.orbit_spin_time = t
		"stun":
			u.stun_time = t
		"slow":
			u.slow_time = t
			u.slow_pct = 0.3
		"silence":
			u.silence_time = t
		"stasis":
			u.stasis_time = t
		"shield":
			u.shield = 100.0 if on else 0.0
			u.shield_time = t
		"burn":
			u.burn_time = t
		"wounds":
			u.wounded_time = t
		"eclipsed", "shield_locked":
			# Umbra's Full Eclipse blocks healing and shields; Kessler
			# Syndrome blocks shields only (Champion.add_heal_cut).
			u.heal_cuts.clear()
			u.heal_block_time = 0.0
			u.shield_lock_time = 0.0
			if on:
				u.add_heal_cut("test", 1.0, t, null, id == "eclipsed", true)
		"jammed":
			u.jam_time = t
		"haste":
			u.haste_time = t
		"revealed":
			u.revealed_until = Game.match_time + t
		"empowered":
			u.empower_time = t
		"amplified":
			u.amplify_time = t
		"guarded":
			u.guard_time = t
		"immune":
			u.cc_immune_time = t
		"regen":
			u.hot_time = t
		"blinded":
			u.blind_time = t
		"leashed":
			u.leash_time = t
		"sight_capped":
			u.sight_cap_time = t
			u.sight_cap = 4.0
		"grounded":
			u.grounded_time = t
		"shredded":
			u.shred_time = t
			u.shred_stacks = 2 if on else 0
			u.shred_pct_per = 0.05
		"marked":
			u.mark_time = t
		"fortified":
			u.damage_cut_time = t
		"reinforced":
			u.resist_bonus_time = t
		"surging":
			u.surge_time = t
		"brood":
			u.druid_buff_until = Game.match_time + t
		"brood_prey":
			u.set_meta("druid_focus_end", Game.match_time + t)
		"branded":
			u.brand_time = t
		"hunted":
			u.hunted_time = t
		"flocked":
			u.flock_stacks = 2 if on else 0
			u.flock_time = t
		"scattered":
			u.scatter_time = t
		"frenzied":
			u.frenzy_time = t
		"enlarged":
			u.grow_time = t
		"dissonant":
			u.passive_alternate = on
		"rooted":
			u.root_until = Game.match_time + t if on else 0.0
		"airborne":
			u.airborne_until = Game.match_time + t if on else 0.0
		"spellblade":
			u.spellblade_time = t
		"rhythm":
			u.double_shot_time = t
		"charged":
			if u is Champion:
				u.charged_until = Game.match_time + t if on else 0.0
		"frosted":
			if "coma_frost" in u:
				u.coma_frost = 1.0 if on else 0.0
		"frightened":
			u.fright_time = t
		"asleep":
			u.sleep_time = t
		"focused":
			u.mirror_focus_time = t
		"reflecting":
			u.reflect_time = t
		"ghosted":
			u.ghost_time = t
		"veiled":
			u.veil_time = t
		"taunted":
			# Taunt ends at once without a living taunter.
			u.taunt_time = t
			u.taunt_by = null
			for v in Game.units:
				if on and v != u and is_instance_valid(v) and v.alive:
					u.taunt_by = v
					break
		"nightmarked":
			u.remove_meta(StackMarks.META)
			u.marks_time = t
			if on:
				u.set_meta(StackMarks.META, {1: {"n": 2, "until": Game.match_time + t, "src": Game.player}})
		_:
			# Statuses in the second snapshot word are a timer field each.
			if StatusFx.FLAGS2.has(id) and StatusFx.FLAGS2[id][1] in u:
				u.set(StatusFx.FLAGS2[id][1], t)


# ------------------------------------------------------------------ online

func _test_online() -> void:
	print("\n== Online")
	var champs := []
	for v in Game.units:
		if v.is_champion:
			champs.append(v)
	var u = champs[0]
	var puppet = champs[1]
	var extra := ["haste", "jammed", "burn", "wounds", "revealed", "empowered", "amplified", "guarded", "immune", "regen", "leashed",
		"sight_capped", "grounded", "shredded", "marked", "branded", "hunted", "flocked", "scattered"]
	for id in extra:
		_clear(u)
		_set_status(u, id, true)
		var flags: int = DedicatedServer._flags_of(u)
		StatusFx.apply_extra_flags(puppet, flags)
		var got := StatusFx.active(puppet)
		var shown := []
		for e in extra:
			if got.has(e):
				shown.append(e)
		_check(shown == [id], "%s reaches online clients through the snapshot flags (client shows %s)" % [id, shown])
	# Statuses in the second word (flags2) reach clients the same way.
	for id in StatusFx.FLAGS2:
		if not (StatusFx.FLAGS2[id][1] in u and StatusFx.FLAGS2[id][1] in puppet):
			continue
		_clear(u)
		_set_status(u, id, true)
		StatusFx.apply_extra_flags2(puppet, StatusFx.extra_flags2(u))
		var got2 := StatusFx.active(puppet)
		var shown2 := []
		for e in StatusFx.FLAGS2:
			if got2.has(e):
				shown2.append(e)
		_check(shown2 == [id], "%s reaches online clients through the second status word (client shows %s)" % [id, shown2])
	StatusFx.apply_extra_flags2(puppet, 0)
	_clear(u)
	StatusFx.apply_extra_flags(puppet, 0)
	# Statuses in the second status word (StatusFx.FLAGS2).
	for id in StatusFx.FLAGS2:
		_clear(u)
		_set_status(u, id, true)
		StatusFx.apply_extra_flags2(puppet, StatusFx.extra_flags2(u))
		var got2 := StatusFx.active(puppet)
		var shown2 := []
		for e in StatusFx.FLAGS2:
			if got2.has(e):
				shown2.append(e)
		_check(shown2 == [id], "%s reaches online clients through flags2 (client shows %s)" % [id, shown2])
		_set_status(u, id, false)
	StatusFx.apply_extra_flags2(puppet, 0)
	# An effect event, as the server sends it and the client reads it.
	_events.clear()
	var p = Game.player
	p.mana = p.max_mana
	for k in p.ability_order:
		p.cooldowns[k] = 0.0
		if p.ranks.get(k, 0) <= 0:
			p.skill_points = maxi(p.skill_points, 1)
			p.order_level_ability(k)
	p.cast(p.ability_order[0], p.global_position + Vector3(3, 0, 0))
	var ev := _event("cast", p)
	var ids := {p: 7}
	var msg := FxDirector.encode(ev, func(x): return ids.get(x, 0))
	var back := FxDirector.decode(msg, func(i: int): return p if i == 7 else null)
	_check(msg.get("u") == 7 and not msg.values().any(func(v): return v is Object), "the server sends effect events with net ids only")
	_check(back == ev, "the client reads back the same event (%s)" % ev.get("st", ""))
