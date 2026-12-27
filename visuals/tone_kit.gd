class_name ToneKit
extends FxKit
## A kit drawn in a skin's own two colors (SkinKit.tones): every call goes on to
## the kit it wraps, and while that draws, the effect tools ask SkinKit.toned()
## for each color they are given. So a skin can recolor all of a Voyager's
## effects without a kit of its own.

var kit: FxKit
var skin: SkinKit


func _init(inner: FxKit, worn: SkinKit) -> void:
	kit = inner
	skin = worn
	for key in ["shader", "grounds", "shapes", "fronts", "motes", "plain", "hop_size", "hop_trail"]:
		set(key, inner.get(key))


func pollinate(root: Node3D, radius: float) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = skin
	kit.pollinate(root, radius)
	SkinKit.painting = previous


func warm_extra(target: Node3D, rec: Dictionary) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.warm_extra(target, rec)
	SkinKit.painting = was


func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	return kit.model(thing, team_col, rec)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.cast(root, rec, sc)
	SkinKit.painting = was


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.warn(area, tel, rec)
	SkinKit.painting = was


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.land(area, root, rec, mat)
	SkinKit.painting = was


func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.aura(root, rec, life, sc)
	SkinKit.painting = was


func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.fill(field, zone, rec)
	SkinKit.painting = was


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.help(root, rec, sc, u, src)
	SkinKit.painting = was
	return whole


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.head(node, rec, w)
	SkinKit.painting = was


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.hit(root, rec, sc, u, src)
	SkinKit.painting = was


func tether(shot, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.tether(shot, rec)
	SkinKit.painting = was
	return whole


func caught(rec: Dictionary, u, src) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.caught(rec, u, src)
	SkinKit.painting = was


func dash(u, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.dash(u, rec)
	SkinKit.painting = was
	return whole


func idle(root: Node3D, rec: Dictionary, champ) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.idle(root, rec, champ)
	SkinKit.painting = was


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.dress(thing, root, rec)
	SkinKit.painting = was
	return whole


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.acted(ev, u, root, rec)
	SkinKit.painting = was


func bolt(node: Node3D, rec: Dictionary, u) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.bolt(node, rec, u)
	SkinKit.painting = was


func loose(f: Node3D, rec: Dictionary, u) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.loose(f, rec, u)
	SkinKit.painting = was


func landed(root: Node3D, rec: Dictionary, u) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.landed(root, rec, u)
	SkinKit.painting = was


func shot_landed(root: Node3D, rec: Dictionary, u) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.shot_landed(root, rec, u)
	SkinKit.painting = was
	return whole


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.swung(pivot, rec, gap)
	SkinKit.painting = was
	return whole


func cone(cone, root: Node3D, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.cone(cone, root, rec)
	SkinKit.painting = was
	return whole


func trail(zone, root: Node3D, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.trail(zone, root, rec)
	SkinKit.painting = was
	return whole


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.struck(ev, u, target, root, rec)
	SkinKit.painting = was
	return whole


func own(ev: Dictionary, u, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.own(ev, u, rec)
	SkinKit.painting = was
	return whole


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.moment(what, ev, u, target, root, rec)
	SkinKit.painting = was


func moment_life(what: String) -> float:
	return kit.moment_life(what)


func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.leaves(root, rec, sc)
	SkinKit.painting = was
	return whole


func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.dies(root, rec, sc)
	SkinKit.painting = was
	return whole


func lit(beam, a: Vector3, b: Vector3, w: float, rec: Dictionary) -> bool:
	var was := SkinKit.painting
	SkinKit.painting = skin
	var whole := kit.lit(beam, a, b, w, rec)
	SkinKit.painting = was
	return whole


func charging(charge: ChargeFx, root: Node3D, rec: Dictionary) -> void:
	var was := SkinKit.painting
	SkinKit.painting = skin
	kit.charging(charge, root, rec)
	SkinKit.painting = was
