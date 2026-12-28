extends Node3D
## Salvor's Scrap Plating and Photon's Focal Length, straight from the data.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.position = at
	c.max_hp = 10000.0
	c.hp = c.max_hp
	Game.register(c)
	return c


func control(field: String, seconds: float) -> AbilityData:
	var a := AbilityData.new()
	a.set(field, seconds)
	if field == "slow_duration":
		a.slow_pct = 0.3
	return a


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	Game.match_time = 10.0
	plates()
	focal()
	print("Scrap Plating smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func plates() -> void:
	var salvor := voyager("salvor", 0, Vector3.ZERO)
	var ally := voyager("glass", 0, Vector3(0, 0, 3))
	var foes := []
	for i in 6:
		foes.append(voyager("glass", 1, Vector3(3, 0, i)))
	var p: PassiveData = salvor.data.passive
	var before: float = foes[0].damage_after_resist(100.0, salvor, Unit.DMG_KINETIC)
	AbilityRunner.hit(ally, foes[0], 1.0, control("slow_duration", 1.0))
	check(salvor.passive_stacks == 1 and is_equal_approx(salvor.bonus_resist(), 4.0), "an ally's slow bolts on a plate")
	check(foes[0].damage_after_resist(100.0, salvor, Unit.DMG_KINETIC) < before, "the plate cuts the damage Salvor takes")
	AbilityRunner.hit(salvor, foes[0], 1.0, control("stun_duration", 1.0))
	check(salvor.passive_stacks == 1, "the same enemy gives nothing again right away")
	Game.match_time += p.plate_gap + 0.01
	AbilityRunner.hit(salvor, foes[0], 1.0, control("stun_duration", 1.0))
	check(salvor.passive_stacks == 2, "and one more a second later")
	AbilityRunner.hit(salvor, foes[1], 1.0, control("root_duration", 1.0))
	check(salvor.passive_stacks == 3, "a root counts")
	AbilityRunner.hit(salvor, foes[2], 1.0, control("silence_duration", 1.0))
	check(salvor.passive_stacks == 3, "a silence doesn't")
	foes[3].position = Vector3(p.radius + 1.0, 0, 0)
	AbilityRunner.hit(ally, foes[3], 1.0, control("slow_duration", 1.0))
	check(salvor.passive_stacks == 3, "nor does an enemy out of reach")
	AbilityRunner.hit(foes[4], ally, 1.0, control("slow_duration", 1.0))
	check(salvor.passive_stacks == 3, "nor crowd control on Salvor's own side")
	for i in 3:
		foes[3].position = Vector3(3, 0, 0)
		AbilityRunner.hit(salvor, foes[3 + i], 1.0, control("slow_duration", 1.0))
	check(salvor.passive_stacks == p.count and is_equal_approx(salvor.bonus_resist(), 20.0), "five plates at most, 20 of each resist")
	salvor._process(p.stack_duration - 0.1)
	check(salvor.passive_stacks == p.count, "they hold for 6 s")
	salvor._process(0.2)
	check(salvor.passive_stacks == 0 and salvor.bonus_resist() == 0.0, "then they all fall off")
	var rows: Array = []
	salvor.passive_stacks = 2
	salvor.passive_stack_left = 3.0
	MarkFx._own_rows(salvor, rows)
	check(rows.size() == 1 and rows[0][0] == "salvor" and rows[0][1] == 2, "everyone sees the plates")


func focal() -> void:
	var photon := voyager("photon", 0, Vector3(0, 0, -20))
	var foe := voyager("glass", 1, Vector3.ZERO)
	var touch := photon.radius + foe.radius
	for row in [[1.0, 1.0], [2.0, 1.0], [3.9, 1.06], [5.8, 1.12], [9.0, 1.12]]:
		foe.position = photon.position + Vector3(touch + row[0], 0, 0)
		check(is_equal_approx(photon._attack_damage_against(foe), photon.attack_damage * row[1]), "at %.1f m an attack deals %d%%" % [row[0], roundi(row[1] * 100.0)])
	for r in 4:
		photon.ranks.Q = r + 1
		photon._refresh_ability("Q")
		check(is_equal_approx(photon.abilities.Q.mirror_share, 0.35 + 0.05 * r), "Place Mirror rank %d bounces for %d%%" % [r + 1, 35 + 5 * r])
