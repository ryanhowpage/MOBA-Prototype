extends Node3D
## Ice and fire on a Voyager's body (StatusBody): only slows and stuns from
## something cold count as ice, the server tells clients (a decoy's too), the
## crust fits every Voyager and skin, and nothing stays behind afterward.

var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1


func _voyager(id: String, team: int, skin := "") -> Champion:
	var c := Champion.new()
	if skin != "":
		c.set_meta("skin", skin)
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.set_process(false)
	return c


func _run() -> void:
	AbilityFx.force = true
	Game.reset()
	Game.world = self
	Game.match_time = 10.0
	var keel := _voyager("keel", Game.TEAM_BLUE)
	var rime := _voyager("rime", Game.TEAM_RED)
	var vesper := _voyager("vesper", Game.TEAM_RED)
	var C := StatusBody.Cold

	keel.apply_slow(0.3, 1.0)
	keel.mark_cc(vesper, 1.0, false)
	_check(StatusBody.cold_of(keel) == C.NONE, "a slow from someone who isn't cold shows no ice")
	keel.mark_cc(rime, 1.0, false)
	_check(StatusBody.cold_of(keel) == C.CHILLED, "Rime's slow frosts the legs")
	keel.apply_stun(1.0)
	_check(StatusBody.cold_of(keel) == C.CHILLED, "someone else's stun on top doesn't freeze")
	ChampionCast.freeze(rime, keel)
	_check(StatusBody.cold_of(keel) == C.FROZEN, "Rime's Deep Freeze freezes")
	_check(DedicatedServer._cold_bits(keel) == StatusFx.SX_FROZEN, "the server says so")
	keel.stun_time = 0.0
	keel.slow_time = 0.0
	_check(StatusBody.cold_of(keel) == C.NONE, "a cleanse takes the ice off at once")
	keel.chill_until = 0.0
	keel.freeze_until = 0.0

	var decoy := Decoy.spawn(keel, keel.team, 5.0)
	decoy.set_process(false)
	_check(decoy.is_in_group(Decoy.GROUP), "the server finds decoys")
	decoy.apply_slow(0.3, 1.0)
	decoy.mark_cc(rime, 1.0, false)
	_check(DedicatedServer._cold_bits(decoy) == StatusFx.SX_CHILLED, "a decoy frosts like the Voyager it copies")

	# A client's Voyager, from the flags and buff bits it gets.
	var puppet := _voyager("rivet", Game.TEAM_RED)
	puppet.puppet = true
	var fx := StatusFx.for_unit(puppet)
	puppet.add_child(fx)
	fx.set_process(false)
	var before := puppet.model.sculpted.skeleton.get_child_count()
	fx._process(0.02)
	_check(puppet.model.sculpted.skeleton.get_child_count() == before, "nothing is built for a Voyager that is fine")
	puppet.stun_time = 1.0
	puppet.set_meta("sx", StatusFx.SX_FROZEN)
	puppet.burn_time = 1.0
	fx._process(0.02)
	var body := fx._body
	_check(body != null and body.cold == C.FROZEN and body.burning, "a client sees the ice and the fire")
	for i in 20:
		body._process(0.05)
	_check(body._crystals != null and body._ice == 1.0 and body._flame == 0.0, "ice closes over the body and puts the flames out")
	puppet.stun_time = 0.0
	puppet.set_meta("sx", 0)
	fx._process(0.02)
	for i in 10:
		body._process(0.05)
	_check(body._crystals == null and body._ice == 0.0 and body._flame == 1.0, "the ice goes and the fire is back")
	puppet.burn_time = 0.0
	fx._process(0.02)
	for i in 10:
		body._process(0.05)
	_check(body._flame == 0.0 and body._soot > 0.5 and body._smoke.emitting, "the soot smolders once the fire is out")
	for i in 40:
		body._process(0.05)
	_check(not body._skin.visible and not body.is_processing() and not body._smoke.emitting, "then it all stops")

	# A body that is put away leaves nothing burning in the air.
	puppet.burn_time = 1.0
	fx._process(0.02)
	body._process(0.3)
	puppet.model.sculpted.body.visible = false
	body._process(0.02)
	_check(not body._skin.is_visible_in_tree() and body._flame > 0.0, "nothing shows while the body is hidden")
	puppet.model.sculpted.body.visible = true
	body._process(0.02)
	_check(body._skin.is_visible_in_tree(), "and it is back with the body")

	# The crust of every Voyager and skin.
	var bad := []
	var unwarmed := []
	var n := 0
	for job in _wardrobe():
		var c := _voyager(job[0], Game.TEAM_BLUE, job[1])
		var b := StatusBody.for_unit(c)
		if b == null or b._spots.size() < StatusBody.SPOTS or not _covered(b):
			bad.append("%s %s" % job)
		if b != null:
			for s in b._skin.mesh.get_surface_count():
				if not ShaderWarm.covers(StatusBody.SHADER.resource_path, b._skin.mesh.surface_get_format(s)):
					unwarmed.append("%s %s" % job)
			b.set_state(C.FROZEN, true)
			b._process(0.1)
		n += 1
		c.free()
	_check(n > 78 and bad.is_empty(), "ice and flames find their place on %d Voyagers and skins %s" % [n, bad])
	_check(unwarmed.is_empty(), "the loading screen prepares the crust for all of them %s" % [unwarmed])

	AbilityFx.force = false
	print("STATUS BODY: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	get_tree().quit(_failed)


## At least one painted surface wears the crust.
func _covered(b: StatusBody) -> bool:
	for s in b._skin.mesh.get_surface_count():
		if b._skin.get_surface_override_material(s) == b._mats[0]:
			return true
	return false


## Every Voyager with a sculpted body, and one skin of each that has any.
func _wardrobe() -> Array:
	var out := []
	var skinned := {}
	var skins := VoyagerSkins.catalog()
	for skin in skins:
		skinned[skins[skin].voyager] = skin
	for file in ResourceLoader.list_directory("res://data/"):
		var id := file.get_basename()
		if file.get_extension() == "tres" and SculptedBody.has_mesh(id) and load("res://data/" + file) is ChampionData:
			out.append([id, ""])
			if skinned.has(id):
				out.append([id, skinned[id]])
	return out


## Rime's ultimate landing on `target`.
class ChampionCast:
	static func freeze(rime: Champion, target: Champion) -> void:
		AbilityRunner.hit(rime, target, 10.0, rime.data.abilities.filter(func(a): return a.key == "R")[0])
