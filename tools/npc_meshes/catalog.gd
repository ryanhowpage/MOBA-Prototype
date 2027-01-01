extends RefCounted
## Every model tools/npc_meshes sculpts, by mesh set id (NpcSculpt), and how
## to build it the way the game does (painted by NpcLook, before NpcSculpt
## swaps its parts), for the export, import, render and test tools.

const IDS := [
	"minion_melee", "minion_caster", "minion_cannon",
	"minion_melee_armored", "minion_caster_armored", "minion_cannon_armored",
	"minion_melee_heavy", "minion_caster_heavy", "minion_cannon_heavy",
	"minion_melee_super", "minion_caster_super", "minion_cannon_super",
	"minor_a", "minor_a_leader", "minor_b", "minor_b_leader", "minor_c", "minor_c_leader",
	"major", "raider", "raider_leader", "sentinel", "scrap_scout", "scrap_scout_leader", "prism_koi",
	"salvage_hauler", "salvage_drone", "salvage_drone_last", "relay_beast", "relay_gate",
	"tower", "lane_gate", "core", "fountain_turret", "ruin_destroyed", "ruin_recaptured", "jammer",
	"shark_jarvis", "shark_javelin", "shark_fin",
	"truss_turret", "truss_pylon", "truss_tripwire", "truss_wall",
	"scaffold_bay", "scaffold_post", "dock_post", "dock_sill", "survey_bay", "survey_post", "waypoint", "north_star",
	"crate_heal", "crate_shield", "crate_speed", "debris_a", "debris_b", "debris_c",
	"corvid_drone", "oort_shard", "planet_banded", "planet_ringed", "planet_moon",
	"photon_mirror", "lagrange_buoy", "astronaut_sample", "summit_beacon", "summit_shell", "summit_axe",
	"summit_rope", "vesper_mine",
	"siege_walker", "delta_reactor", "spire_beacon",
	"vision_ward", "null_buoy", "scan_probe", "signal_beacon", "supply_pod", "power_cell", "signal_cell",
	"repair_node", "salvage_crate", "recon_satellite",
	"ward_corona_sun_king", "ward_null_broken_idol", "ward_regolith_dragonworks", "ward_vesper_moon_hunter",
	"ward_accretor_world_builder", "ward_albedo_mirror_queen", "ward_ansible_first_contact", "ward_astronaut_moon_landing",
	"ward_ballast_sleeping_giant", "ward_beepis_night_express_mail", "ward_bivouac_last_campfire", "ward_bloom_four_seasons",
	"ward_breach_titan_unchained", "ward_bulkhead_dragon_gate", "ward_cadence_last_aria", "ward_capcom_mission_zero", "ward_chorus_cathedral",
	"ward_cinder_torchbearer", "ward_coil_heavyweight", "ward_comet_wish", "ward_cordon_unbroken_line", "ward_corvid_murder_of_crows",
	"ward_coupler_transcontinental", "ward_crucible_forge_god", "ward_drogue_falling_star", "ward_drone_druid_wild_hunt",
	"ward_drydock_leviathan_works", "ward_epoch_end_of_days", "ward_equinox_twin_blades", "ward_ferrite_iron_tide", "ward_flashpoint_core_breach",
	"ward_geyser_old_faithful", "ward_glass_thousand_cuts", "ward_goobler_pickle_king", "ward_gyre_eye_of_the_storm", "ward_hawser_world_anchor",
	"ward_hush_silent_film", "ward_ion_storm_caller", "ward_keel_ghost_fleet", "ward_kessler_chain_reaction", "ward_kite_sky_whale",
	"ward_klaxon_last_trumpet", "ward_lagrange_still_point", "ward_lodestar_north_star", "ward_lumen_guardian_angel", "ward_magnetar_black_heart",
	"ward_meridian_edge_of_the_map", "ward_mirage_oasis", "ward_monolith_city_that_walks", "ward_oort_long_winter", "ward_orrery_grand_design",
	"ward_parsec_one_giant_leap", "ward_payload_orbital_strike", "ward_perihelion_icarus", "ward_photon_last_light", "ward_quasar_galaxy_eater",
	"ward_redshift_faster_than_light", "ward_rime_last_winter", "ward_rivet_hammer_of_stars", "ward_roche_tides_of_time", "ward_rover_best_friend",
	"ward_sable_nightmare", "ward_salvor_davys_locker", "ward_sharkbite_deep_king", "ward_shear_severed_thread", "ward_solstice_longest_day",
	"ward_spall_mother_lode", "ward_stowaway_thing_in_the_walls", "ward_strafe_double_trouble", "ward_summit_top_of_the_world",
	"ward_tachyon_before_the_bell", "ward_torque_center_of_the_world", "ward_truss_master_builder", "ward_umbra_total_eclipse",
	"ward_vela_solar_clipper", "ward_vigil_oathkeeper", "ward_wane_thirteenth_moon", "ward_zerus_smoke_and_mirrors",
	"ward_airlock_every_door", "ward_broadside_ship_of_the_line", "ward_compactor_star_press", "ward_flyby_ugly_duckling",
	"ward_gemini_binary_star", "ward_hoo_ahn_deep_field", "ward_infall_event_horizon", "ward_knell_thousand_lanterns", "ward_launchpad_olympus",
	"ward_maser_music_of_the_spheres", "ward_matriarch_never_forgets", "ward_retrograde_rewound", "ward_sapper_issue_number_one",
	"ward_stoker_walking_volcano", "ward_tardigrade_kaiju", "ward_torpor_queen_of_dreams", "ward_wingman_pegasus",
	"ward_wiretap_ghost_in_the_wires",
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
	if id.begins_with("minion_"):
		var bits := id.split("_")
		return [NpcModels.lane_creep(bits[1], BLUE, maxi(0, NpcModels.CREEP_LOOKS.find("_" + bits[2])) if bits.size() > 2 else 0), NpcLook.MINION]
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
			var was := SculptedBody.enabled
			SculptedBody.enabled = false
			var sm := ChampionModel.create(load("res://data/sharkbite.tres"), BLUE)
			SculptedBody.enabled = was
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
