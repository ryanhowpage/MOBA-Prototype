extends "res://visuals/fx_kits/flyby.gd"
## What the skins' own effects for Flyby share: it takes each of her casts and
## events (listed at the top of visuals/flyby_fx.gd), works out where they are,
## which way they go and what the viewer may see, and asks the skin for the
## picture. Paths, times and who is shown are FlybyFx's.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Midnight := preload("res://visuals/fx_kits/skins/midnight.gd")
const SHIELD := "flyby_shield"

## The form of the skin that is being drawn, 1 to 3.
var form := 1


# ---------------------------------------------------- what a skin draws

## `f` stands where she left and faces the way she goes.
func off(_f: Node3D, _heavy: bool) -> void: pass
## Three stages: `f` stands where stage `i` lit and faces forward.
func stage(_f: Node3D, _i: int) -> void: pass
## What she wears from stage `i` on, for `secs`.
func wears(_on: Node3D, _i: int, _secs: float) -> void: pass
## Retroburn, in front of her (+Z).
func burn(_f: Node3D) -> void: pass
## Every step of a dash: `f` faces the way she goes, `far` is half a step.
func step_(_f: Node3D, _n: int, _far: float, _key: String) -> void: pass
## What rides with her in a dash.
func ride(_f: Node3D, _key: String) -> void: pass
func shield(_on: Node3D, _sc: float, _secs: float) -> void: pass
func shield_off(_at: Node3D, _sc: float) -> void: pass
## Somebody she passed: `f` stands at them, facing her way.
func passed(_f: Node3D, _sc: float) -> void: pass
func assist(_f: Node3D) -> void: pass
## What circles her until she spends it, about 0.82 m out along +Z of `spin`.
func carries(_spin: Node3D) -> void: pass
func spends(_f: Node3D) -> void: pass
## Her way round somebody: `ring` is the whole orbit and `path` the half she flies.
func loop(_up: Node3D, _r: float, _ring: Array, _path: Array, _secs: float) -> void: pass
func kick(_f: Node3D, _far: float, _secs: float) -> void: pass
## Where the kicked one will come down.
func mark(_at: Node3D, _secs: float) -> void: pass
func flung(_ride: Node3D, _secs: float) -> void: pass
func flung_step(_root: Node3D, _n: int) -> void: pass
func crash(_f: Node3D, _wall: bool) -> void: pass
func bowled(_root: Node3D) -> void: pass


# ------------------------------------------------------------- the calls

## Her plain kick: `f` stands a meter up and faces who she kicks, `reach` away.
func blow(_f: Node3D, _reach: float) -> void: pass
## Where it lands, on their chest.
func blown(_root: Node3D) -> void: pass


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	form = rec.get("skin_form", 1)
	blow(pivot, clampf(gap, 0.9, 1.9))
	return true


func shot_landed(root: Node3D, rec: Dictionary, _u) -> bool:
	form = rec.get("skin_form", 1)
	blown(root)
	return true


func own(ev: Dictionary, u, rec: Dictionary) -> bool:
	form = rec.get("skin_form", 1)
	match str(ev.get("st", "")):
		"flyby:Q", "flyby:R":
			if not AbilityFx._ok(u):
				return false
			var f := _at(u.global_position, AbilityFx.aim_dir(ev, u), 1.4)
			if f != null:
				off(f, ev.st == "flyby:R")
			AbilityFx.dash_trail(u, rec)
			return true
		"flyby:W":
			if not AbilityFx._ok(u):
				return false
			var f := _at(u.global_position, AbilityFx.aim_dir(ev, u), 1.4)
			if f != null:
				off(f, false)
			return true
		"flyby:E":
			if not AbilityFx._ok(u):
				return false
			var f := _at(u.global_position, AbilityFx.aim_dir(ev, u), 1.4)
			if f != null:
				burn(f)
			AbilityFx.dash_trail(u, rec)
			return true
		"passive:flyby":
			return _event(ev, u)
	return false


## Delta-V: the swing round `target`, then the flight out of it on three burns.
func moment(what: String, ev: Dictionary, u, target, _root: Node3D, rec: Dictionary) -> void:
	form = rec.get("skin_form", 1)
	match what:
		"swing":
			if AbilityFx._ok(target):
				_loop(u, target, float(ev.get("dur", 0.6)))
				FlybyFx.hold(u, target, float(ev.get("dur", 0.6)), StrandFx.tint(rec.accent))
		"fling":
			if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(u):
				return
			var f := _at(u.global_position, Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 1.0))), 1.4)
			if f != null:
				off(f, false)
			_burns(u, maxf(float(ev.get("dur", 3.0)), 0.8))
			AbilityFx.dash_trail(u, rec)


func _at(where: Vector3, way: Vector3, life: float) -> Node3D:
	var root := AbilityFx.spawn_root(Vector3(where.x, 0.0, where.z), life)
	return PilotFx.aimed(root, way if way.length() > 0.05 else Vector3.BACK) if root != null else null


func _burns(u, secs: float) -> void:
	var on := PilotFx.held(u, secs)
	if on == null:
		return
	var f_ := form
	for i in 3:
		var wait := 0.24 * i
		var go := func() -> void:
			if not is_instance_valid(on) or not AbilityFx._ok(u) or not AbilityFx.viewer_sees(u):
				return
			form = f_
			wears(on, i, secs - wait)
			var f := _at(u.global_position, u.global_basis.z, 1.2)
			if f != null:
				stage(f, i)
		if i == 0:
			go.call()
		else:
			# The tween belongs to `on`, so it ends with it.
			on.create_tween().tween_callback(go).set_delay(wait)


func _event(ev: Dictionary, u) -> bool:
	var t = ev.get("tgt")
	if t != null and AbilityFx._ok(t) and not AbilityFx.viewer_sees(t):
		t = null
	var here: bool = AbilityFx._ok(t)
	var hers: Vector3 = u.global_basis.z if AbilityFx._ok(u) else Vector3.BACK
	match str(ev.get("pe", "")):
		"assist":
			if here and t != u:
				assist(_at(t.global_position, hers, 1.2))
			if AbilityFx._ok(u):
				var passive = u.data.passive if u.get("data") != null else null
				var worn := OrbitFx.wear(u, FlybyFx.MOON, passive.flyby_attack_window if passive != null and passive.flyby_attack_window > 0.0 else 4.0)
				if worn != null:
					var tilt := Node3D.new()
					tilt.position = Vector3(0, 0.95, 0)
					tilt.rotation = Vector3(0.3, 0, 0.22)
					worn.add_child(tilt)
					var spin := AbilityFx.Spin.new()
					spin.rate = 5.0
					tilt.add_child(spin)
					carries(spin)
		"assist_hit":
			if AbilityFx._ok(u):
				OrbitFx.take_off(u, FlybyFx.MOON)
			if here:
				spends(_at(t.global_position, hers, 1.2))
		"orbit_loop":
			if here:
				_loop(u, t, float(ev.get("dur", FlybyFx.LOOP_SECS)))
		"kick":
			if here:
				_kick(t, ev, float(ev.get("dur", FlybyFx.KICK_SECS)))
		"kick_land":
			if here:
				var way: Vector3 = t.get_meta(FlybyFx.KICK_WAY, Vector3.ZERO)
				t.remove_meta(FlybyFx.KICK_WAY)
				crash(_at(t.global_position, way, 1.8), bool(ev.get("wall", false)))
			elif ev.get("tgt") == null and ev.has("x"):
				crash(_at(Vector3(float(ev.x), 0.0, float(ev.z)), Vector3.ZERO, 1.8), bool(ev.get("wall", false)))
		"kick_hit":
			if here:
				bowled(_at(t.global_position, Vector3.BACK, 1.0))
		_:
			return false
	return true


func _loop(u, t, secs: float) -> void:
	var on := AbilityFx.attach_root(t, secs + 0.5)
	if on == null:
		return
	var up := Node3D.new()
	on.add_child(up)
	up.global_rotation = Vector3.ZERO
	var r := 1.5 * AbilityFx._scale(t)
	var from := Vector3(-r, 0, 0)
	if AbilityFx._ok(u):
		var way: Vector3 = u.global_position - t.global_position
		way.y = 0.0
		from = way.normalized() * r if way.length() > 0.05 else from
	var ring := []
	for i in 41:
		var k := i / 40.0
		ring.append(from.rotated(Vector3.UP, TAU * k) + Vector3(0, 0.8 + 0.45 * sin(TAU * k), 0))
	ring[40] = ring[0]
	loop(up, r, ring, ring.slice(0, 21), secs)


func _kick(t, ev: Dictionary, secs: float) -> void:
	var from := Vector3(t.global_position.x, 0.0, t.global_position.z)
	var to := Vector3(float(ev.get("px", from.x)), 0.0, float(ev.get("pz", from.z)))
	var way := to - from
	var far := way.length()
	way = way / far if far > 0.05 else Vector3.BACK
	t.set_meta(FlybyFx.KICK_WAY, way)
	var f := _at(from, way, 1.4)
	if f != null:
		kick(f, far, secs)
	var spot := AbilityFx.spawn_root(to, secs + 0.5)
	if spot != null:
		mark(spot, secs)
	var fly := AbilityFx.Follow.new()
	fly.target = t
	fly.offset = Vector3(0, 0.95, 0)
	fly.max_time = maxf(secs, 0.1)
	fly.linger = 0.8
	if not AbilityFx.spawn_into_world(fly, t.global_position + fly.offset):
		return
	fly.basis = Basis(Vector3.UP, atan2(way.x, way.z))
	flung(fly, maxf(secs, 0.1))
	PilotFx.path(fly, 0.7, func(root: Node3D, _way: Vector3, n: int) -> void: flung_step(root, n), 1.0)


# ------------------------------------------------- what comes from the kit

func dash(u, rec: Dictionary) -> bool:
	form = rec.get("skin_form", 1)
	var key: String = rec.key
	var f := PilotFx.dash(u, 1.0, 0.7)
	if f == null:
		return true
	ride(f, key)
	PathFx.dash(u, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
		step_(PilotFx.aimed(root, way), n, way.length() * 0.6, key), 1.15)
	return true


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.key != "flyby:E":
		return super(root, rec, sc, u, src)
	form = rec.get("skin_form", 1)
	var secs := maxf(float(rec.get("dur", 2.0)), 0.6)
	var on := OrbitFx.wear(u, SHIELD, secs, true)
	if on != null:
		shield(on, sc, secs)
		on.on_break = func(at: Node3D) -> void: shield_off(at, sc)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	form = rec.get("skin_form", 1)
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u) and AbilityFx.viewer_sees(src):
		way = src.global_basis.z
		way.y = 0.0
	if rec.key in ["flyby:Q", "flyby:R"]:
		passed(PilotFx.aimed(root, way), sc)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	form = rec.get("skin_form", 1)
	var f := Node3D.new()
	f.scale = Vector3.ONE * sc
	root.add_child(f)
	assist(f)
