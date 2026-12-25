extends RefCounted
## Every model tools/npc_meshes sculpts, by mesh set id (NpcSculpt), and how
## to build it the way the game does (painted by NpcLook, before NpcSculpt
## swaps its parts), for the export, import, render and test tools.

const IDS := [
	"minion_melee", "minion_caster", "minion_cannon",
	"minor_a", "minor_a_leader", "minor_b", "minor_b_leader", "minor_c", "minor_c_leader",
	"major", "raider", "raider_leader", "sentinel", "scrap_scout", "scrap_scout_leader", "prism_koi",
	"salvage_hauler", "salvage_drone", "salvage_drone_last", "relay_beast", "relay_gate",
	"tower", "lane_gate", "core", "fountain_turret", "ruin_destroyed", "ruin_recaptured", "jammer",
	"shark_jarvis", "shark_javelin", "shark_fin",
	"truss_turret", "truss_pylon", "truss_tripwire", "truss_wall",
	"scaffold_bay", "scaffold_post", "dock_post", "dock_sill", "survey_bay", "survey_post", "waypoint", "north_star",
	"crate_heal", "crate_shield", "crate_speed", "debris_a", "debris_b", "debris_c",
	"corvid_drone", "kite_drone", "oort_shard", "planet_banded", "planet_ringed", "planet_moon",
	"photon_mirror", "lagrange_buoy", "astronaut_sample", "summit_beacon", "summit_shell", "summit_axe",
	"summit_rope", "vesper_mine",
	"siege_walker", "delta_reactor", "spire_beacon",
	"vision_ward", "null_buoy", "scan_probe", "signal_beacon", "supply_pod", "power_cell", "signal_cell",
	"repair_node", "salvage_crate", "recon_satellite",
	"ward_corona_sun_king", "ward_null_broken_idol", "ward_regolith_dragonworks", "ward_vesper_moon_hunter",
]
const SharkModel := preload("res://entities/models/sharkbite.gd")
## The fx_catalog row whose colors each of WallMarkerModels' pieces wears.
const WALL_FX := {"scaffold_bay": "drydock:W", "scaffold_post": "drydock:W", "dock_post": "drydock:R", "dock_sill": "drydock:R",
	"survey_bay": "meridian:E", "survey_post": "meridian:E", "waypoint": "meridian:W", "north_star": "lodestar:R"}
const BLUE := Color(0.3, 0.55, 1.0)


## [model, NpcLook look] for `id`, built in blue. `sculpted` false gives the
## old parts (what export_rig reads); true what the game draws now (before
## StaticBatch merges its parts).
static func build(id: String, sculpted := false) -> Array:
	var was := NpcSculpt.enabled
	NpcSculpt.enabled = sculpted
	NpcModels.batching = false
	NpcModels._models.clear()
	var out := _build(id)
	NpcSculpt.enabled = was
	NpcModels.batching = true
	NpcModels._models.clear()
	return out


static func _build(id: String) -> Array:
	if id in KitProps.IDS:
		var prop := KitProps.parts(id, KitProps.sample_glow(id), BLUE)
		NpcSculpt.apply(prop, id, KitProps.LOOK)
		return [prop, KitProps.LOOK]
	if PlacedGear.LOOKS.has(id):
		return [PlacedGear.build(id, BLUE), PlacedGear.LOOKS[id]]
	if id.begins_with("ward_"):
		return [SharedGear.vision_ward(BLUE, id.trim_prefix("ward_")), SharedGear.LOOKS["vision_ward"]]
	if SharedGear.LOOKS.has(id):
		return [SharedGear.build(id, BLUE), SharedGear.LOOKS[id]]
	match id:
		"minion_melee", "minion_caster", "minion_cannon":
			return [NpcModels.lane_creep(id.substr(7), BLUE), NpcLook.MINION]
		"salvage_hauler":
			return [NpcModels.salvage_hauler(NpcModels.LOOT), NpcLook.SALVAGE]
		"salvage_drone", "salvage_drone_last":
			return [NpcModels.salvage_drone(id == "salvage_drone_last"), NpcLook.SALVAGE]
		"relay_beast":
			return [NpcModels.relay_beast(), NpcLook.wild("relay_beast")]
		"relay_gate":
			return [NpcModels.relay_gate(), NpcLook.RELAY_GATE]
		"ruin_destroyed":
			return [NpcModels.tower_ruin("destroyed"), NpcLook.RUIN]
		"ruin_recaptured":
			return [NpcModels.tower_ruin("recaptured", BLUE), NpcLook.STRUCTURE]
		"tower", "lane_gate", "core", "fountain_turret":
			var m: Node3D
			match id:
				"tower":
					m = StructureModels.tower(BLUE)
				"lane_gate":
					m = StructureModels.lane_gate(BLUE, LaneGate.PYLON_SIZE, LaneGate.PYLON_OFFSET)
				"core":
					m = StructureModels.core(BLUE)
				_:
					m = StructureModels.fountain_turret(BLUE)
			StructureModels.finish(m, id, BLUE)
			return [m, NpcLook.STRUCTURE]
		"truss_turret":
			return [TrussModel.turret(BLUE), TrussModel.LOOK]
		"truss_pylon":
			return [TrussModel.pylon(BLUE), TrussModel.LOOK]
		"truss_tripwire":
			return [TrussModel.tripwire(BLUE), TrussModel.LOOK]
		"truss_wall":
			var rec := FxCatalog.recipe("truss:W")
			return [TrussModel.wall_panel(BLUE, rec.color, rec.accent), TrussModel.LOOK]
		"jammer":
			# The capture ring is built after the sculpt (its size follows
			# the rules), so it isn't part of the sculpted model. It is only
			# taken out of the tree: the model still animates it.
			var jm := JammerModel.build(BLUE, Jammer.RULES.ring_radius)
			var ring := jm.get_node_or_null("CaptureRing")
			if ring != null:
				jm.remove_child(ring)
			return [jm, NpcLook.STRUCTURE]
		"shark_jarvis", "shark_javelin", "shark_fin":
			# What Sharkbite rides, throws and is circled by: parts of his
			# model, taken out of it as it rests.
			var was := [SculptedBody.enabled, BlendedBody.enabled]
			SculptedBody.enabled = false
			BlendedBody.enabled = false
			var sm := ChampionModel.create(load("res://data/sharkbite.tres"), BLUE)
			SculptedBody.enabled = was[0]
			BlendedBody.enabled = was[1]
			var prop: Node3D = sm.get({"shark_jarvis": "_shark", "shark_javelin": "_javelin", "shark_fin": "_fin_ring"}[id])
			prop.get_parent().remove_child(prop)
			sm.free()
			prop.visible = true
			prop.transform = Transform3D.IDENTITY
			prop.name = "Prop"
			NpcSculpt.apply(prop, id, SharkModel.PROP_LOOK)
			return [prop, SharkModel.PROP_LOOK]
		"siege_walker":
			return [SiegeWalkerModel.build(BLUE, PropLook.light(CalldownFx.WALKER)), SiegeWalkerModel.LOOK]
		"delta_reactor", "spire_beacon":
			return [ReactorModel.build(id, ReactorModel.DECK_RADIUS[id]), ReactorModel.LOOK]
	if WALL_FX.has(id):
		var rec := FxCatalog.recipe(WALL_FX[id], "")
		return [WallMarkerModels.build(id, rec.color, rec.accent, BLUE), WallMarkerModels.LOOK]
	var leader := id.ends_with("_leader")
	var mid := id.trim_suffix("_leader")
	return [NpcModels.jungle(mid, leader), NpcLook.wild(mid)]
