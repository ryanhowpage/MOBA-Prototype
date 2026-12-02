extends "res://tests/stat_points_server.gd"
## The client casts R itself. Apply one hostile hit after its spawn is visible.
var last_shell: ShelterDome
var spawns := 0
var hit := false

func _process(_delta: float) -> void:
	if ShelterDome.active.is_empty():
		return
	var shell: ShelterDome = ShelterDome.active[0]
	if not is_instance_valid(last_shell) or last_shell != shell:
		last_shell = shell
		spawns += 1
		hit = false
		shell.maker.cooldowns.R = 0.0
		shell.maker.mana = shell.maker.max_mana
	if not hit and shell.remaining < shell.ability.duration - 0.5:
		hit = true
		shell.take_damage(123.0 if spawns == 1 else shell.max_hp, null, Unit.DMG_TRUE)
