extends Node
## Writes tools/sfx_gen/looks.json for moments.py: every Voyager's basic
## attack look (visuals/attack_fx.gd: head shape, Energy or Kinetic shape
## language, melee or ranged), its passive recipe's colors and motif, and its
## recall/death style (visuals/voyager_moments.gd). moments.py builds the
## sounds from this file, so the sounds follow the visuals.
##
##   godot --headless --path . res://tools/sfx_gen/dump_looks.tscn


func _ready() -> void:
	var out := {}
	for id in VoyagerMoments.STYLES.keys():
		var path := "res://data/%s.tres" % id
		if not ResourceLoader.exists(path):
			continue
		var d = load(path)
		var nrg: bool = str(d.champion_class) in AttackFx.NRG_CLASSES or not d.brood_variants.is_empty()
		var pool: Array = AttackFx.NRG_SHAPES if nrg else AttackFx.KIN_SHAPES
		var rec := FxCatalog.recipe("passive:" + id)
		var st := VoyagerMoments.style(id, rec)
		out[id] = {
			"shape": pool[absi(hash(id)) % pool.size()],
			"nrg": nrg,
			"ranged": float(d.projectile_speed) > 0.0,
			"cls": str(d.champion_class),
			"hue": snappedf((rec.color as Color).h, 0.001),
			"sat": snappedf((rec.color as Color).s, 0.001),
			"motif": str(rec.motif),
			"chan": st.chan, "out": st.out, "death": st.death,
		}
	var f := FileAccess.open("res://tools/sfx_gen/looks.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", true))
	f.close()
	print("looks.json: %d Voyagers" % out.size())
	get_tree().quit()
