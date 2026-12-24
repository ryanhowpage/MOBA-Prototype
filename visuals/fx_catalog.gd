class_name FxCatalog
extends RefCounted

const GLOBAL_CALLDOWNS := ["calldowns_unlocked", "calldown_recon", "calldown_rail_warn", "calldown_walker_drop"]

## Shared keys for server announcements and optional production audio.
const CALLDOWNS := {
	"calldowns_unlocked": ["calldowns_unlocked", "calldowns_unlocked"],
	"calldown_recon": ["calldown_recon", "calldown_recon_ping"],
	"calldown_pod_fall": ["calldown_pod", "calldown_pod_whistle"],
	"calldown_pod_land": ["", "calldown_pod_land"],
	"calldown_reveal_mark": ["", ""],
	"calldown_pod_open": ["", ""],
	"calldown_pod_end": ["", ""],
	"calldown_rail_warn": ["calldown_rail", "calldown_rail_charge"],
	"calldown_rail_hit": ["", "calldown_rail_hit"],
	"calldown_walker_drop": ["calldown_walker", "calldown_walker_drop"],
	"calldown_walker_step": ["", "calldown_walker_step"]
}
## Which effect every champion ability, passive, item active and utility spell
## uses. Presentation only: nothing here touches the simulation.
##
## Each entry is a recipe for visuals/ability_fx.gd, keyed by:
##   "<champion file>:<key>"  a champion ability, e.g. "flashpoint:Q" (data/flashpoint.tres)
##   "passive:<champion file>" the champion's passive
##   "item:<item id>"          an item active
##   "spell:<spell id>"        a utility spell
## A recipe is [color, accent, motif, ground, form, shape]:
##   color, accent  hex colors. The effect's own colors; team color is added
##                  by AbilityFx where it matters (shot halos, zone edges).
##   motif          the particle family (see AbilityFx.MOTIFS).
##   ground         the pattern drawn inside zones and sigils (AbilityFx.GROUNDS).
##   form           the cast flash (AbilityFx.FORMS).
##   shape          the projectile head, for skillshots and hooks (AbilityFx.SHAPES).
## A Voyager with its own effects files (visuals/fx_kits/<id>.gd) can also name
## that kit's own grounds and shapes, with form "kit".
## A champion shares one motif across its kit so it reads as one character;
## colors, ground, form and shape tell its abilities apart. Each champion also
## owns its own spot on the color wheel (Flashpoint orange, Shear welding
## yellow, Regolith dusty gray...), so two kits never look alike in a fight;
## pick a free hue for a new champion. Team (who cast it) and what a zone does
## (hazard, slow or damage rim) are drawn by AbilityFx on top, not here. Every recipe is
## different (tests/ability_fx_smoke.gd checks). Something missing here (a new
## champion) still gets an effect, made up from its key by fallback().

const RECIPES := {
	"astronaut:Q": ["FFEC7A", "FFFFFF", "stars", "leash", "kit", "carabiner"],
	"astronaut:W": ["FFD98A", "9FFCFF", "stars", "lifering", "kit", ""],
	"astronaut:E": ["FFE44A", "B8F0FF", "stars", "thrust", "kit", "thruster"],
	"astronaut:R": ["E8F4FF", "FFEC7A", "stars", "runway", "kit", ""],
	"passive:astronaut": ["F2F6FF", "FFEC7A", "stars", "charge", "kit", ""],

	"ballast:Q": ["D9BB3A", "C8FF8C", "rivets", "heave", "kit", "orb"],
	"ballast:W": ["B89F33", "FFF2A0", "rivets", "hull_plates", "kit", ""],
	"ballast:E": ["8A782B", "E0C960", "rivets", "dead_weight", "kit", ""],
	"ballast:R": ["FFDA3C", "FFF5C0", "scrap", "jettison", "kit", ""],
	"passive:ballast": ["C0A840", "FFF6A0", "rivets", "second_haul", "kit", ""],

	"bloom:Q": ["7CF2CB", "FFB3BC", "petals", "graft", "kit", ""],
	"bloom:W": ["A3E35A", "7CF2D6", "petals", "spores", "kit", ""],
	"bloom:E": ["839C4A", "C5F29A", "petals", "heartwood", "kit", ""],
	"bloom:R": ["4CF5FF", "FF9AD4", "petals", "verdant", "kit", ""],
	"passive:bloom": ["8CFFDA", "FFFFFF", "petals", "pollen", "kit", ""],
	# Pollinate (heal_near_target): a pollen-gold bloom over Bloom's green.
	"passive:bloom/heal_near_target": ["CEFF8A", "FFF38A", "petals", "pollen", "kit", ""],

	"breach:Q": ["FFA62A", "FFD1B0", "blast", "charge_ring", "kit", ""],
	"breach:W": ["FFC055", "FFFFFF", "blast", "ripple", "kit", ""],
	"breach:E": ["EFE3D2", "FFB444", "blast", "hull_plating", "kit", ""],
	"breach:R": ["FF2086", "FFCA60", "blast", "torn_hull", "kit", ""],
	"passive:breach": ["FFC870", "FFFFFF", "blast", "run_up", "kit", ""],

	"bulkhead:Q": ["8FB4D9", "FFE940", "panels", "blast_door", "kit", ""],
	"bulkhead:W": ["6FCEDC", "FFF38A", "panels", "hatch_door", "kit", ""],
	"bulkhead:E": ["FFE940", "8FB4D9", "panels", "leak", "kit", ""],
	"bulkhead:R": ["DCE8EE", "FFE940", "panels", "decompress", "kit", ""],
	"passive:bulkhead": ["A8C8E8", "FFFFFF", "panels", "brace", "kit", ""],

	"chorus:Q": ["8F7AFF", "CCA0FF", "notes", "choir_link", "kit", ""],
	"chorus:W": ["F8A0FF", "FFFFFF", "notes", "stave", "kit", ""],
	"chorus:E": ["B970FF", "7AFFF3", "notes", "howlround", "kit", "howl"],
	"chorus:R": ["D28AFF", "7AFFF3", "notes", "broadcast", "kit", ""],
	"passive:chorus": ["A88AFF", "E8D0FF", "notes", "harmonics", "kit", ""],
	# Harmonics' two chords (BETA): Resonance is a cool blue consonant ring,
	# Dissonance a sour pink spike (the pink of the "dissonant" status ring).
	"passive:chorus/shield_allies": ["7AF1FF", "E8F4FF", "notes", "harmonics", "kit", ""],
	"passive:chorus/damage_enemies": ["FF73D5", "CCA0FF", "notes", "harmonics", "kit", ""],

	"coil:Q": ["FF3ACE", "775AFF", "magnet", "winding", "kit", ""],
	"coil:W": ["805AFF", "FF3ACE", "magnet", "poles", "kit", ""],
	## Charged Fist also uses this magnetic motif for its dash trail.
	"coil:E": ["FF6AE7", "9AF9FF", "magnet", "dipole", "kit", ""],
	"coil:R": ["E92AFF", "FFC2F6", "magnet", "field_collapse", "kit", ""],
	"passive:coil": ["E07AF0", "A08AFF", "magnet", "discharge", "kit", ""],
	# Polarity at 5 charges: a white-hot discharge arcing through the crowd.
	"passive:coil/chain_shock": ["FF8AF4", "E8F4FF", "magnet", "discharge", "kit", ""],

	"corona:Q": ["FFE220", "FFBB00", "stars", "sunspot", "kit", ""],
	"corona:W": ["FFEC40", "BEFF8C", "stars", "coronal_hole", "kit", ""],
	"corona:E": ["FFF9D2", "FFFFFF", "stars", "field_lines", "kit", ""],
	"corona:R": ["FFF8D6", "FFB310", "stars", "shockwave", "kit", ""],
	"passive:corona": ["FFEB60", "FFFFFF", "stars", "afterglow", "kit", ""],

	"beepis:Q": ["5AF7FF", "FFFFFF", "rails", "rail_spike", "kit", "spear"],
	"beepis:W": ["3AEFFF", "FFFC6A", "rails", "thruster_burst", "kit", ""],
	"beepis:E": ["7AFAFF", "FFFC6A", "rails", "charged_slug", "kit", ""],
	"beepis:R": ["A0FDFF", "6C3AFF", "rails", "long_haul", "kit", "lance"],
	"passive:beepis": ["6AF9FF", "FFFFFF", "rails", "courier", "kit", ""],
	"passive:beepis/double_shot": ["6AF9FF", "FFFC6A", "rails", "courier", "kit", ""],
	"passive:beepis/double_shot_fire": ["E8FAFF", "6AF9FF", "rails", "courier_second", "kit", "spear"],

	"flashpoint:Q": ["FFA526", "FFF175", "embers", "flare", "kit", ""],
	"flashpoint:W": ["FFDC46", "FFF5D9", "embers", "plasma", "kit", "plasmoid"],
	"flashpoint:E": ["FFC759", "F8A1FF", "embers", "jacket", "kit", ""],
	"flashpoint:R": ["FFF152", "E69226", "embers", "meltdown", "kit", ""],
	"passive:flashpoint": ["FFBA39", "FFEBC3", "embers", "pilot_light", "kit", ""],

	"glass:Q": ["FFE0FA", "FFDF7A", "shards", "phase_knife", "kit", "phase_blade"],
	"glass:W": ["FFB0F5", "FFFFFF", "shards", "slipstream", "kit", ""],
	"glass:E": ["FFA6A6", "E0F0FF", "shards", "shatterpoint", "kit", ""],
	"glass:R": ["DDA0FF", "FFFFFF", "shards", "thousand_edges", "kit", "edge_storm"],
	"passive:glass": ["FFB0CD", "FFFFFF", "shards", "", "crown", ""],

	"regolith:Q": ["C0A486", "F4F4F4", "debris", "ram_track", "kit", ""],
	"regolith:W": ["A08970", "FFE273", "debris", "charge_pit", "kit", ""],
	"regolith:E": ["B8A894", "EAFF8C", "debris", "ore_plate", "kit", ""],
	"regolith:R": ["F4DCC4", "FFEC90", "debris", "bore_hole", "kit", ""],
	"passive:regolith": ["E0BF9D", "FFFFFF", "debris", "ore_seam", "kit", ""],

	"ion:Q": ["8D6AFF", "FFFFFF", "arcs", "arc_pulse", "kit", "ball_lightning"],
	"ion:W": ["7D4AFF", "B0D5FF", "arcs", "static_field", "kit", ""],
	"ion:E": ["A98FFF", "8CFFF3", "arcs", "static_fan", "kit", ""],
	"ion:R": ["A56AFF", "866AFF", "arcs", "ion_storm", "kit", "squall"],
	"passive:ion": ["B0C7FF", "F4FF9A", "arcs", "static_charge", "kit", ""],

	"cordon:Q": ["40F0D3", "FFFFFF", "hexes", "drag_cuff", "kit", "cuff"],
	"cordon:W": ["3CF0F2", "D0FFF8", "hexes", "barrier", "kit", ""],
	"cordon:E": ["60FFE1", "FFFFFF", "hexes", "stand_firm", "kit", ""],
	"cordon:R": ["E0FFFA", "40F6FF", "hexes", "bastion", "kit", ""],
	"passive:cordon": ["70F0DC", "FFFFFF", "hexes", "sworn", "kit", ""],

	# Keel (BETA rework): Tow Cable reels an ally in on a cable, Last Line
	# pulls the team's damage onto Keel, Full Escort hands off a wake.
	"keel:Q": ["29E5B6", "B8A6FF", "cable", "capstan", "kit", ""],
	"keel:W": ["8AFBD3", "BDB4FF", "cable", "bulwark", "kit", ""],
	"keel:E": ["3AE1DB", "F4FFD3", "cable", "anchor", "kit", ""],
	"keel:R": ["58FFD4", "FFCD54", "cable", "fleet", "kit", ""],
	"passive:keel": ["62F1C8", "FFF0A5", "cable", "escort", "kit", ""],

	"kite:Q": ["C2FF6A", "FFD26A", "drones", "volley_run", "kit", "drone_trio"],
	"kite:W": ["AFFF40", "FF4098", "drones", "boost_wash", "kit", ""],
	"kite:E": ["E0FF6A", "FFFFFF", "drones", "recoil_ring", "kit", ""],
	"kite:R": ["C2FF6A", "FFD26A", "drones", "strafe_box", "kit", ""],
	"passive:kite": ["D1FF90", "FFFFFF", "drones", "wingwash", "kit", ""],

	"lumen:Q": ["C0FFD3", "D09AFF", "nanites", "triage_glint", "kit", "prism_star"],
	"lumen:W": ["C0F6FF", "C0FFC4", "nanites", "nanite_mend", "kit", ""],
	"lumen:E": ["D2FFF0", "FFFFFF", "nanites", "halo_field", "kit", ""],
	"lumen:R": ["FFFFFF", "D09AFF", "nanites", "mass_reboot", "kit", ""],
	"passive:lumen": ["D0F4FF", "C0FFC4", "nanites", "triage", "kit", ""],

	"monolith:Q": ["E2D8FF", "A25CFF", "gravity", "grav_well", "kit", ""],
	"monolith:W": ["865AB0", "D8C8FF", "gravity", "mass_shell", "kit", ""],
	# Gravity Hook (rework): space folds in, a ring collapsing onto Monolith.
	# DEV rework: the hook flies as a singularity on a violet tether, and
	# Monolith lunges after it in a deeper violet trail.
	"monolith:E": ["C68AFF", "FFFFFF", "gravity", "gravity_hook", "kit", "event"],
	"monolith:E/lunge": ["AD5CFF", "E4D6FF", "gravity", "", "burst", ""],
	"monolith:R": ["9A2AFF", "FF6AE0", "gravity", "black_hole", "kit", ""],
	"passive:monolith": ["966AC0", "CFA0FF", "gravity", "dense_core", "kit", ""],
	# Event Horizon (DEV rework): the stacking slow aura and its tier rings.
	"passive:monolith/event_horizon": ["894ACF", "D2BCFF", "gravity", "horizon", "ring", ""],
	# Grav Well's lingering 1.5 s well (DEV rework).
	"monolith:Q/well": ["994BE8", "C4A8FF", "gravity", "vortex", "sigil", ""],
	# Mass Shell's speed slipstream, fading over 2.5 s (DEV rework).
	"monolith:W/speed": ["C18CFF", "EEE6FF", "gravity", "chevrons", "wings", ""],

	"null:Q": ["C14AFF", "FF4ADE", "void", "blink_door", "kit", ""],
	"null:W": ["AF2AFF", "FF6AF8", "void", "void_edge", "kit", ""],
	"null:E": ["7E4AA0", "D9A0FF", "void", "void_cut", "kit", ""],
	"null:R": ["FC2AFF", "A52AFF", "void", "event_void", "kit", ""],
	"passive:null": ["D56AFF", "FFFFFF", "void", "void_reset", "kit", ""],

	"rime:Q": ["43E4F9", "CABEFF", "frost", "ice_lance", "kit", "spindle"],
	"rime:W": ["86F5EB", "D6C4FF", "frost", "floe", "kit", ""],
	"rime:E": ["B4A0FF", "86FFF4", "frost", "frost_shell", "kit", ""],
	"rime:R": ["AC93FF", "C2FAFF", "frost", "whiteout", "kit", ""],
	"passive:rime": ["76E7F2", "D1FBFF", "frost", "rimebud", "kit", ""],

	"rivet:Q": ["E0D786", "BEFF8C", "embers", "rivet_slam", "kit", ""],
	"rivet:W": ["D0C77D", "FFF7A0", "embers", "shoulder_check", "kit", "spear"],
	"rivet:E": ["F0E890", "BCFF8C", "embers", "overtime", "kit", ""],
	"rivet:R": ["FFF499", "FFFFFF", "blast", "driver", "kit", ""],
	"passive:rivet": ["E8DF8B", "FFFFFF", "embers", "work_hardened", "kit", ""],

	"salvor:Q": ["ACC040", "70FFD0", "scrap", "tow_line", "kit", "towhook"],
	"salvor:W": ["A3B060", "B0FFBC", "scrap", "hull_patch", "kit", ""],
	"salvor:E": ["C0FF70", "B3C040", "scrap", "magclamp", "kit", ""],
	"salvor:R": ["E1FF40", "70FFD0", "scrap", "reel_in", "kit", ""],
	"passive:salvor": ["BDD060", "FFFFFF", "scrap", "heavy_haul", "kit", ""],

	"shear:Q": ["FFFE30", "FFFFFF", "molten", "saw_ring", "kit", ""],
	"shear:W": ["FDFF60", "FFE320", "molten", "cut_line", "kit", ""],
	"shear:E": ["FAFFA0", "F4F4F4", "molten", "torch_scar", "kit", ""],
	"shear:R": ["FFF420", "FEFFC0", "molten", "molten_run", "kit", ""],
	"passive:shear": ["FFFF50", "FFFFFF", "molten", "hot_edge", "kit", ""],
	# Shear's heals (Molten Edge's cut heal, Cutting Torch Dash's pass heal):
	# a warm yellow drawn back into Shear, with a pale green heal glint.
	"passive:shear/molten_heal": ["FFF65A", "E9FFA0", "molten", "", "ring", ""],
	"shear:E/heal": ["FFFA80", "E2FF90", "molten", "", "nova", ""],
	# Finishing Cut's empowered hit stuns: a molten clamp snapping shut.
	"shear:W/stun": ["FFE930", "FFFFFF", "molten", "", "implode", ""],
	# Breach Surge, the stacking buff each Molten Breach cast gives.
	"shear:R/breach_surge": ["FFE220", "FFF4B0", "molten", "", "crown", ""],

	"vesper:Q": ["FF5AB4", "FFD9A0", "scope", "breech", "kit", "sabot"],
	"vesper:W": ["FF3AA5", "FFE240", "scope", "tripfield", "kit", ""],
	"vesper:E": ["FF8ACD", "CA8AFF", "scope", "hot_coils", "kit", ""],
	"vesper:R": ["F548E0", "E48CFF", "scope", "lance_bore", "kit", "orbital_lance"],
	"passive:vesper": ["FF7AC3", "FFFFFF", "scope", "third_round", "kit", ""],






	"item:amplifier_array": ["FF5AE7", "FFF370", "hexes", "", "kit", ""],
	"item:burst_capacitor": ["FFF84A", "FFFFFF", "arcs", "", "kit", ""],
	"item:grapnel_launcher": ["B0B8C8", "FFE540", "scrap", "", "kit", "item_grapnel"],
	"item:hardlight_cocoon": ["FFEF70", "FFFFFF", "hexes", "", "kit", ""],
	"item:interceptor_harness": ["4AF1FF", "FFFFFF", "rails", "harness_guard", "kit", ""],
	"item:ion_lance": ["9C7AFF", "E0F0FF", "arcs", "", "kit", "ion_bolt"],
	"item:stasis_projector": ["FFE850", "FFF4D0", "hexes", "", "kit", ""],
	"item:survey_drone": ["7AFFE4", "FFFFFF", "drones", "", "kit", ""],
	"item:quarantine_field": ["FF5DB8", "FFE0E6", "nanites", "containment", "kit", ""],
	"item:razorwire_plating": ["4FE0A8", "FFB34A", "scrap", "", "kit", ""],
	# Item pool update: actives and passive procs.
	"item:charge_beacon": ["FFF65C", "FFFFFF", "wake", "", "kit", ""],
	"item:clarity_relay": ["FF8CDF", "E8FFFF", "prism", "clearing", "kit", ""],
	"item:mender_pylon": ["7AFFD2", "FF8CDF", "nanites", "mending", "kit", ""],
	"item:phase_blinker": ["B97BFF", "E0D8FF", "void", "", "kit", ""],
	"item:charged_rounds": ["D7F25A", "8AFEFF", "static", "", "burst", ""],
	"item:grinder_rounds": ["D7F25A", "FFD240", "grit", "", "burst", ""],
	"item:arc_cartridge": ["E36BFF", "8AFEFF", "arcs", "", "burst", ""],
	"item:spin_up_barrel": ["D7F25A", "FFFFFF", "rivets", "", "kit", ""],
	"item:primer_gauntlet": ["5FF0D8", "FFFFFF", "shards", "", "kit", ""],
	"item:static_primer": ["FFF65C", "C78CFF", "static", "", "kit", ""],
	"item:igniter_cell": ["FFCA3A", "FFED40", "embers", "", "kit", ""],
	"item:thermite_codex": ["FFB310", "FFFAA0", "cinders", "", "kit", ""],
	"item:pyre_matrix": ["FFC22A", "E36BFF", "embers", "", "kit", ""],
	"item:scorch_mantle": ["FFBB20", "FFF2A0", "molten", "", "kit", ""],
	"item:leech_furnace": ["4FE0A8", "FF4AB0", "slag", "", "kit", ""],
	"item:strider_optics": ["D7F25A", "E8FFFF", "wake", "", "wings", ""],
	"item:ricochet_coilgun": ["D7F25A", "FFF370", "scope", "", "kit", ""],
	"item:hairtrigger_carbine": ["D7F25A", "FFB34A", "scope", "", "kit", ""],
	"item:lifeline_tracer": ["D7F25A", "FF5DB8", "nanites", "", "kit", ""],
	"item:censer_heal": ["FF8CDF", "FFF4C0", "stars", "", "kit", ""],
	"item:starlight_censer": ["FF8CDF", "FFF5A0", "stars", "", "kit", ""],
	"item:anchor_bond": ["DCE3F2", "FF8CDF", "moorings", "", "kit", ""],
	"item:frostbound_hull": ["9FFCFF", "4FE0A8", "frost", "", "kit", ""],
	"item:gravlock_bulwark": ["4FE0A8", "B0B8C8", "gravity", "", "kit", ""],
	"item:unyielding_core": ["4FE0A8", "FFFFFF", "crystal", "", "kit", ""],
	"item:reactive_ablative": ["4FE0A8", "FFF370", "blast", "", "kit", ""],
	"item:inertia_plating": ["4FE0A8", "C8F0FF", "comet", "", "kit", ""],
	"item:cutthroat_edge": ["B97BFF", "FFFFFF", "nightblade", "", "kit", ""],
	"item:reaper_coil": ["B97BFF", "E1FF8A", "dusk", "", "kit", ""],
	"item:nightfall_shard": ["A45CFF", "E36BFF", "void", "", "kit", ""],
	"item:bailout_harness": ["B97BFF", "FFF370", "jets", "", "kit", ""],
	"item:dielectric_scope": ["D7F25A", "8AFEFF", "static", "", "kit", ""],
	"item:slipguard_blade": ["B97BFF", "C8F0FF", "haze", "", "kit", ""],
	"item:arcguard_blade": ["B97BFF", "8AFEFF", "arcs", "", "kit", ""],
	"item:ghost_vane": ["B97BFF", "E8ECF4", "haze", "", "kit", ""],

	"spell:barrier_pulse": ["8AF7FF", "FFFFFF", "hexes", "rings", "kit", ""],
	"spell:field_medkit": ["5AFFBF", "FFFFFF", "nanites", "sigil", "kit", ""],
	"spell:jammer": ["E04AFF", "5AFFEA", "arcs", "grid", "kit", ""],
	"spell:jump_drive": ["8B6AFF", "E0E8FF", "rails", "", "kit", ""],
	"spell:relay_transit": ["8E5CC2", "4FEDF7", "gravity", "sigil", "kit", ""],
	"spell:revive": ["FFF0B0", "8AFAFF", "stars", "sigil", "kit", ""],
	"spell:salvage_claw": ["FFDD40", "CFFF70", "scrap", "", "kit", ""],
	"spell:sprint_jets": ["6AFFFA", "FFFFFF", "wake", "chevrons", "kit", ""],
	"spell:system_purge": ["FFFFFF", "8AFEFF", "nanites", "rings", "kit", ""],
	"spell:thermite_tag": ["FFB310", "FFED40", "embers", "", "kit", ""],
}


## The recipe key for ability `a` used by `caster`. `info` is the fx info of a
## cast ({"item": ItemData} or {"spell": SpellData} for actives and spells).
## Works for the ranked copies champions cast (Champion.abilities) and for the
## AbilityData an effect node carries. "" if it can't tell.
static func key_for(caster, a, info := {}) -> String:
	if info.get("item") != null:
		return "item:" + str(info["item"].id)
	if a is SpellData:
		return "spell:" + a.id
	if a == null or caster == null or not is_instance_valid(caster):
		return ""
	if caster.get("abilities") is Dictionary:
		var champ := champion_id(caster)
		var variant = a.get("fx_variant")
		if variant != null and str(variant) != "":
			# A stance variant (Solstice's Night casts) has its own recipe.
			for k in caster.abilities:
				if caster.abilities[k].display_name == a.display_name:
					var vk := champ + ":" + str(k) + "/" + str(variant)
					return vk if RECIPES.has(vk) else champ + ":" + str(k)
		for k in caster.abilities:
			if caster.abilities[k] == a:
				return form_key(caster, champ, str(k))
		var inv = caster.get("inventory")
		if inv != null:
			for it in inv.active_items():
				if it.active == a:
					return "item:" + str(it.id)
		# A copy from an earlier rank: match by name.
		for k in caster.abilities:
			if caster.abilities[k].display_name == a.display_name:
				return form_key(caster, champ, str(k))
	return ""


## The recipe key for slot `k` of `champ`, following a form-swapping kit:
## while Zerus is in Condensed Form (zerus_form == "condensed") his Q/W/E
## slots cast the "C" recipes (zerus:CQ, CW, CE). Slots already named for a
## form ("CQ") and every other champion pass through unchanged.
static func form_key(caster, champ: String, k: String) -> String:
	if champ == "sharkbite" and caster.get("shark_form") == "jarvis" and k in ["Q", "W", "E", "R"]:
		return champ + ":C" + k
	if k.length() == 1 and k in "QWE" and caster.get("zerus_form") == "condensed" \
			and RECIPES.has(champ + ":C" + k):
		return champ + ":C" + k
	return champ + ":" + k


## "flashpoint" for a champion built from res://data/flashpoint.tres.
static func champion_id(c) -> String:
	var d = c.get("data") if c != null and is_instance_valid(c) else null
	if d == null or d.resource_path == "":
		return ""
	return d.resource_path.get_file().get_basename()


## The recipe key for passive `st` ("passive:chorus") when it fired effect
## `pe`: its own variant ("passive:chorus/damage_enemies") if the table has
## one, else `st`. Lets a passive with two effects (Chorus's chords) or a
## special trigger (Corvid's Flock Mark pop) look different each way.
static func passive_key(st: String, pe: String) -> String:
	if pe != "" and RECIPES.has(st + "/" + pe):
		return st + "/" + pe
	return st


## The recipe for `key`, resolved: {key, color, accent, motif, ground, form,
## shape}. Unknown keys get fallback(key, kind).
static func recipe(key: String, kind := "") -> Dictionary:
	var r: Array = RECIPES.get(key, [])
	if r.is_empty():
		return fallback(key, kind)
	return {"key": key, "color": Color(r[0]), "accent": Color(r[1]), "motif": r[2],
		"ground": r[3], "form": r[4], "shape": r[5]}


## A stable made-up recipe for something the table doesn't list yet, so a new
## ability still gets a distinct effect until someone gives it a real one.
static func fallback(key: String, kind := "") -> Dictionary:
	var h := absi(hash(key))
	var motifs: Array = AbilityFx.MOTIFS.keys()
	var grounds: Array = AbilityFx.GROUNDS.keys()
	# The last form needs a Voyager kit.
	var forms: Array = AbilityFx.FORMS.slice(0, AbilityFx.FORMS.find("kit"))
	var shapes: Array = AbilityFx.SHAPES.filter(func(x: String) -> bool: return x != "front")
	var c := Color.from_hsv(float(h % 360) / 360.0, 0.6, 1.0)
	return {"key": key, "color": c, "accent": c.lightened(0.5), "motif": motifs[h % motifs.size()],
		"ground": grounds[(h / 7) % grounds.size()], "form": forms[(h / 13) % forms.size()],
		"shape": shapes[(h / 17) % shapes.size()] if kind in ["skillshot", "hook", "grapple"] else ("front" if kind == "wave" else "")}
