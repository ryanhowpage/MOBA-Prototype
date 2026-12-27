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
	# Perihelion (roadmap): white-hot sun-grazer orange, molten sparks.
	"perihelion:Q": ["FFC32E", "FFF38A", "molten", "flyby", "kit", "near_sun"],
	"perihelion:W": ["FFB31A", "FFE44A", "molten", "corona", "kit", ""],
	"perihelion:E": ["FFD45A", "FFF0C8", "molten", "aphelion", "kit", ""],
	"perihelion:R": ["FFCC40", "FFFFFF", "molten", "orbit", "kit", ""],
	"passive:perihelion": ["FFBA2A", "FFEEA0", "molten", "sungraze", "kit", ""],
	# Equinox (roadmap): even blue, one blade lit and one dark.
	"equinox:Q": ["735AFF", "F4F1E0", "dusk", "crossing", "kit", ""],
	"equinox:W": ["E8F0FF", "372A55", "dusk", "half_moons", "kit", ""],
	"equinox:E": ["7FEDFF", "2B1E50", "dusk", "strides", "kit", ""],
	"equinox:R": ["9FF2FF", "18102E", "dusk", "balance", "kit", ""],
	"passive:equinox": ["7F6AFF", "F4F1E0", "dusk", "measure", "kit", ""],
	# Lagrange (BETA): still-point teal with amber buoy lights.
	"lagrange:Q": ["2EC4B2", "FFE54A", "moorings", "lagrange_point", "kit", ""],
	"lagrange:W": ["5FE0D0", "FFF3A0", "moorings", "co_orbit", "kit", ""],
	"lagrange:E": ["23A898", "FFDD30", "moorings", "mooring", "kit", ""],
	"lagrange:R": ["7AF0E1", "FFE54A", "moorings", "transfer_ring", "kit", ""],
	"passive:lagrange": ["2EC4B2", "FFEF90", "moorings", "held_fast", "kit", ""],
	# Epoch (DEV): clock-face cyan with ivory hands and brass trim
	# ("clockwork"). Her clock, strike, Second Hand, Wind Up dial, Leap
	# Second and Midnight looks are her own (visuals/epoch_fx.gd).
	"epoch:Q": ["4DFFF7", "F4EBD0", "clockwork", "escapement", "kit", "lance"],
	"epoch:W": ["3FF0ED", "D9C95A", "clockwork", "wound_dial", "kit", ""],
	"epoch:E": ["8AFFFA", "F4EBD0", "clockwork", "skipped_tick", "kit", ""],
	"epoch:R": ["BFFAFF", "D9C95A", "clockwork", "midnight_dial", "kit", ""],
	"passive:epoch": ["4DFFF7", "D9C95A", "clockwork", "hour_struck", "kit", ""],
	"passive:epoch/clock": ["6FFFF9", "F4EBD0", "clockwork", "", "ring", ""],
	"passive:epoch/strike": ["E8FDFF", "4DFFF7", "clockwork", "", "nova", ""],
	# Retrograde: soft violet after-images, ivory and brass clock parts that run
	# backward (visuals/retrograde_fx.gd draws his ring and the paths he sees).
	"retrograde:Q": ["A97CFF", "E8DFCA", "clockwork", "thrown_ring", "kit", ""],
	"retrograde:W": ["C3A2FF", "F4ECFF", "clockwork", "old_spot", "kit", ""],
	"retrograde:E": ["8E62F2", "D2BCFF", "clockwork", "split_dial", "kit", ""],
	"retrograde:R": ["B58CFF", "C39A4A", "clockwork", "backward_dial", "kit", ""],
	"passive:retrograde": ["9C78F0", "E9DCFF", "clockwork", "boot_prints", "kit", ""],
	# Stoker: coal fire, furnace red to orange, with white steam ("slag").
	"stoker:Q": ["FF9A14", "FFE3A0", "slag", "shovel_arc", "kit", ""],
	"stoker:W": ["D98A12", "FFC65A", "slag", "coal_bed", "kit", ""],
	"stoker:E": ["F1E4C8", "FFA63A", "slag", "steam_vent", "kit", ""],
	"stoker:R": ["FF950A", "FFF0C8", "slag", "furnace_grate", "kit", ""],
	"passive:stoker": ["C27C1E", "FFCF7A", "slag", "coal_lumps", "kit", ""],
	"klaxon:Q": ["CE3481", "FF4BA0", "notes", "siren_pulse", "kit", "wave"],
	"klaxon:W": ["8F1D53", "FFE44A", "notes", "red_light", "kit", ""],
	"klaxon:E": ["BB2872", "FFF6A3", "notes", "all_hands", "kit", ""],
	"klaxon:R": ["EE388B", "FFD150", "notes", "red_alert", "kit", ""],
	"passive:klaxon": ["A52666", "FF4BA0", "notes", "drawn_fire", "kit", ""],
	# Matriarch: Vael's violet dust with stars in it, and torn deck ("dusk").
	"matriarch:Q": ["8E5CF0", "E9A0FF", "dusk", "hind_kick", "kit", ""],
	"matriarch:W": ["A468FF", "FFE3FF", "dusk", "trumpet", "kit", ""],
	"matriarch:E": ["7B4FD8", "FFD9A0", "dusk", "ride", "kit", ""],
	"matriarch:R": ["6A3FD0", "F3B8FF", "dusk", "stampede", "kit", ""],
	"passive:matriarch": ["9A78E8", "F3D9FF", "dusk", "chase", "kit", ""],
	# Payload (DEV): ordnance olive with designator red ("designator"):
	# red reticles, ground spots and sky columns.
	"drone_druid:R": ["C9D94A", "4E6B2A", "hive", "hive", "kit", ""],
	"drone_druid:W": ["4E6B2A", "E1C942", "hive", "hive", "kit", ""],
	"drone_druid:E": ["4E6B2A", "C7E04A", "hive", "hive", "kit", ""],
	"drone_druid:Q": ["D2C24A", "C7E04A", "hive", "broodshift", "kit", ""],
	"drone_druid:R1": ["A9C93A", "F0F7A0", "hive", "bramble_pod", "kit", ""],
	"drone_druid:W1": ["A9C93A", "F0F7A0", "hive", "thornhide", "kit", ""],
	"drone_druid:E1": ["A9C93A", "F0F7A0", "hive", "overrun", "kit", ""],
	"drone_druid:R2": ["E1C942", "FFF3B0", "hive", "paper_nest", "kit", ""],
	"drone_druid:W2": ["E1C942", "FFF3B0", "hive", "frenzy", "kit", ""],
	"drone_druid:E2": ["E1C942", "FFF3B0", "hive", "crossfire", "kit", ""],
	"drone_druid:R3": ["C79A45", "FFD98A", "hive", "hatch", "kit", ""],
	"drone_druid:W3": ["C79A45", "FFD98A", "hive", "commandeer", "kit", ""],
	"drone_druid:E3": ["C79A45", "FFD98A", "hive", "bombard", "kit", ""],
	"passive:drone_druid": ["E1C942", "C7E04A", "hive", "hive", "kit", ""],
	"payload:Q": ["ACB86A", "FF308C", "designator", "grid_ref", "kit", ""],
	"payload:W": ["909A5B", "FFB950", "designator", "flyover", "kit", ""],
	"payload:E": ["9AA870", "E8E0C0", "designator", "smoke_screen", "kit", ""],
	"payload:R": ["C8D890", "FF308C", "designator", "danger_close", "kit", ""],
	"passive:payload": ["909A5B", "FF308C", "designator", "uplink", "kit", ""],
	"passive:payload/paint": ["B6C078", "FF308C", "designator", "lock_on", "kit", ""],
	"passive:payload/strike": ["E8F0C0", "FF308C", "designator", "kill_box", "kit", ""],
	# Broadside: brass shells, gold powder fire and pale gun smoke.
	"broadside:Q": ["D9962E", "FFF8EC", "tracers", "gun_deck", "kit", "volley"],
	"broadside:W": ["E0A038", "FFDC78", "tracers", "fresh_rack", "kit", ""],
	"broadside:E": ["C98A3A", "AEB6C4", "tracers", "skid_marks", "kit", ""],
	"broadside:R": ["E8A02C", "FFF8EC", "tracers", "firing_table", "kit", ""],
	"passive:broadside": ["D08E30", "FFE2A8", "tracers", "shell_rack", "kit", ""],
	# Hoo-Ahn: amber powder fire, gray gun smoke, steam and broken deck. The C
	# keys are Cannon form's.
	"hoo_ahn:Q": ["E8A93C", "FFE9BE", "blast", "buckshot", "kit", ""],
	"hoo_ahn:W": ["D9B26A", "F3F1E6", "steam", "turn_over", "kit", ""],
	"hoo_ahn:E": ["D89A34", "F6EBCF", "grit", "tramp", "kit", ""],
	"hoo_ahn:R": ["C98420", "FFD98C", "debris", "broken_rings", "kit", ""],
	"hoo_ahn:CQ": ["F2B544", "FFF6DE", "blast", "gun_sight", "kit", "last_call"],
	"hoo_ahn:CE": ["C79A45", "FFEFC2", "scope", "range_arc", "kit", ""],
	"hoo_ahn:CR": ["B9883A", "FFE2A0", "grit", "spades_down", "kit", ""],
	"passive:hoo_ahn": ["E8A93C", "FFF0CC", "tracers", "three_shells", "kit", ""],
	"torque:Q": ["7A6512", "FFDF00", "rivets", "spanner_swing", "kit", ""],
	"torque:W": ["AA8C0F", "FFE232", "rivets", "clutch", "kit", ""],
	"torque:E": ["D7B521", "FFF178", "rivets", "lug_wrench", "kit", ""],
	"torque:R": ["FFD500", "FFF688", "rivets", "redline", "kit", ""],
	"passive:torque": ["AB8B1C", "FFDF00", "rivets", "flywheel", "kit", ""],
	# Hawser: dock-navy steel cable with a cyan glow ("cable"):
	# cable sweeps, a grapnel claw, a deck anchor and a full-turn swirl
	# (visuals/hawser_fx.gd draws the bespoke parts).
	"hawser:Q": ["2CB1B8", "5FF8FF", "cable", "lash", "kit", ""],
	"hawser:W": ["1D757A", "9FFCFF", "cable", "throw_line", "kit", "grapnel"],
	"hawser:E": ["248A8F", "E6F7FF", "cable", "belay_line", "kit", ""],
	"hawser:R": ["3ACFD8", "FFFFFF", "cable", "whirled_rope", "kit", ""],
	"passive:hawser": ["1F8388", "5FF8FF", "cable", "splice", "kit", ""],
	# Coupler: olive freight tug, lime-lit steel chain ("chain"):
	# a claw flung on its chain, rail buffers, a drawbar lunge and a runaway
	# train (visuals/coupler_fx.gd draws the enemy links and track marks).
	"coupler:Q": ["818F2E", "E5FF5A", "chain", "hitch_plate", "kit", "coupling_hook"],
	"coupler:W": ["525A2A", "E8FFB0", "chain", "buffer_stops", "kit", ""],
	"coupler:E": ["98A83A", "F2FFD0", "chain", "drawbar", "kit", ""],
	"coupler:R": ["C3D84A", "FFFFFF", "chain", "rail_bed", "kit", ""],
	"passive:coupler": ["657030", "E5FF5A", "chain", "slack_links", "kit", ""],
	# Compactor: trash-truck yellow-green over dark iron, with hazard orange
	# on the ultimate.
	"compactor:Q": ["A8A02A", "FFE27A", "scrap", "pressed_square", "kit", "scrap_cube"],
	"compactor:W": ["BDB83A", "D8E04A", "scrap", "open_hatch", "kit", ""],
	"compactor:E": ["8F8A22", "F4EFA0", "scrap", "toothed_doors", "kit", ""],
	"compactor:R": ["C9BC2C", "FFAC3C", "scrap", "press_zone", "kit", ""],
	"passive:compactor": ["9C9826", "D8E04A", "scrap", "bitten_ring", "kit", ""],
	# Sharkbite (Voyager Test): Corsa repo robot riding his robo-shark Jarvis.
	# Sea-teal and chrome with blood-red Bite Marks ("bite": tooth shards and
	# spray). On foot Q/W/E/R; riding Jarvis CQ/CW/CE/CR.
	"sharkbite:Q": ["2FEEEA", "FF3A9F", "bite", "javelin", "kit", "jarvis_javelin"],
	"sharkbite:W": ["1EA8A8", "BFF6FF", "bite", "circling", "kit", ""],
	"sharkbite:E": ["5FFFFD", "E8FBFF", "bite", "fin_hop", "kit", ""],
	"sharkbite:R": ["FF3A9F", "2FEEEA", "bite", "blood_trail", "kit", "trail_javelin"],
	"sharkbite:CQ": ["9FE4F0", "FF3A9F", "bite", "chomp", "kit", ""],
	"sharkbite:CW": ["3FD0CF", "FFFFFF", "bite", "thrash", "kit", ""],
	"sharkbite:CE": ["169090", "6FFDFF", "bite", "deep_dive", "kit", ""],
	"sharkbite:CR": ["FF2494", "F4FEFF", "bite", "last_bite", "kit", ""],
	"passive:sharkbite": ["2FEEEA", "FF3A9F", "bite", "", "ring", ""],
	"passive:sharkbite/bar_full": ["2FEEEA", "E8FBFF", "bite", "feeding", "kit", ""],
	"passive:sharkbite/surface": ["1FC8C8", "FFFFFF", "bite", "surface", "kit", ""],
	"passive:sharkbite/dive": ["157C86", "BFF6FF", "bite", "dive", "kit", ""],
	"passive:sharkbite/javelin_pull": ["2FEEEA", "FF3A9F", "bite", "javelin_pull", "kit", ""],
	# Geyser: ice-moon steam, pale ice-cyan cracks and white
	# steam ("vent"): cracked ground, a vented steam dome, a jet column and
	# three-ring eruptions (visuals/geyser_fx.gd draws the bespoke parts).
	"geyser:Q": ["3EBEC4", "8FFEFF", "vent", "crackline", "kit", ""],
	"geyser:W": ["5FD2D6", "F2FBFF", "vent", "steam_mantle", "kit", ""],
	"geyser:E": ["2EA6AD", "D8F6FF", "vent", "blowhole", "kit", ""],
	"geyser:R": ["1F9BA3", "B8F2FF", "vent", "cryovolcano", "kit", ""],
	"passive:geyser": ["35B1B8", "8FFEFF", "vent", "thin_crust", "kit", ""],
	# Sapper (Voyager Test): burnt orange and soot, blinking charges ("blast"):
	# hammer slams, cone blasts and the big demolition charge
	# (visuals/sapper_fx.gd draws the bespoke parts).
	"sapper:Q": ["E2922A", "FFC170", "blast", "cracks", "burst", ""],
	"sapper:W": ["C87E1E", "FFD6A0", "blast", "", "pillar", ""],
	"sapper:E": ["A86B1C", "FFE2B0", "blast", "hex", "wings", ""],
	"sapper:R": ["FFA52F", "FFF0D0", "blast", "reticle", "nova", ""],
	"passive:sapper": ["B5741E", "FFA52F", "blast", "", "implode", ""],
	# Gemini (Voyager Test): the Near pilot's gold and the Far pilot's pale
	# starlight ("stars"), clear of the blue team (visuals/fx_kits/gemini.gd).
	"gemini:Q": ["AAC3FF", "FFD25A", "stars", "", "kit", "split_bolt"],
	"gemini:W": ["90A4D8", "FFE59A", "stars", "", "kit", ""],
	"gemini:E": ["FFC93A", "AAC3FF", "stars", "cross", "kit", ""],
	"gemini:R": ["7080A8", "FFD25A", "stars", "dock", "kit", ""],
	"passive:gemini": ["FFD25A", "AAC3FF", "stars", "", "kit", ""],
	# Airlock (Voyager Test): slate and frost, venting air and a sealed door
	# ("frost") (visuals/airlock_fx.gd draws the vents and the Outer Door).
	"airlock:Q": ["A3D9F5", "E8FAFF", "frost", "pressure_slit", "kit", ""],
	"airlock:W": ["BFE9FF", "FFFFFF", "frost", "hull_breach", "kit", ""],
	"airlock:E": ["85B0C8", "DFF6FF", "frost", "vacuum_lane", "kit", ""],
	"airlock:R": ["425363", "BFE9FF", "frost", "door_track", "kit", ""],
	"passive:airlock": ["90BED8", "BFE9FF", "frost", "sealed_off", "kit", ""],
	# Launchpad (Voyager Test): safety yellow and rocket fire ("jets"): flame
	# trenches, launch columns and landing craters (visuals/launchpad_fx.gd).
	"launchpad:Q": ["FFA51E", "FFD04D", "jets", "trench", "kit", ""],
	"launchpad:W": ["FFD04D", "FFF2C0", "jets", "pad_mark", "kit", ""],
	"launchpad:E": ["E08D10", "FFE080", "jets", "scorch", "kit", ""],
	"launchpad:R": ["FFB02E", "FFFFFF", "jets", "clock", "kit", ""],
	"passive:launchpad": ["C88418", "FFD04D", "jets", "safety_line", "kit", ""],
	# Flyby (Voyager Test): violet plasma and white light ("orbits"): bent
	# light, burn stages, an orbit and the comet she kicks out of it
	# (visuals/flyby_fx.gd and visuals/fx_kits/flyby.gd).
	"flyby:Q": ["9E86FF", "E0DEFF", "orbits", "bent_light", "kit", ""],
	"flyby:W": ["B6A4FF", "FFFFFF", "orbits", "burn_stages", "kit", ""],
	"flyby:E": ["7D64E0", "CFCBFF", "orbits", "retro_fan", "kit", ""],
	"flyby:R": ["4B3A8F", "C8C4FF", "orbits", "escape_orbit", "kit", ""],
	"passive:flyby": ["8D74F0", "B6A4FF", "orbits", "", "kit", ""],
	# Wingman (Voyager Test): racing amber tracers, pale foil and formation
	# lines ("tracers").
	"wingman:Q": ["FFAD3D", "FFF2D8", "tracers", "marker", "kit", "burst_line"],
	"wingman:W": ["E8DCC0", "FFC466", "tracers", "foil", "kit", ""],
	"wingman:E": ["E09C3C", "FFF6E6", "tracers", "formation", "kit", ""],
	"wingman:R": ["FFC466", "FFFFFF", "tracers", "scramble", "kit", ""],
	"passive:wingman": ["F0A43A", "FFE0B0", "tracers", "cover", "kit", ""],
	# Drogue (DEV): heat-shield charcoal with re-entry embers ("reentry").
	"drogue:Q": ["5A6474", "FFCA3D", "reentry", "piton", "kit", ""],
	"drogue:W": ["8892A4", "FFEAA0", "reentry", "blackout", "kit", ""],
	"drogue:E": ["6E7888", "FFFFFF", "reentry", "ripcord", "kit", ""],
	"drogue:R": ["4A5260", "FFCA3D", "reentry", "drop", "kit", ""],
	"passive:drogue": ["5A6474", "FFDB70", "reentry", "high_orbit", "kit", ""],
	# Stowaway (DEV): cargo-hold magenta with crate splinters ("cargo"):
	# hook-knife crescents, hatch slams and bursting crates.
	"stowaway:Q": ["E07BFF", "FFD6FF", "cargo", "gut_hook", "kit", ""],
	"stowaway:W": ["8A5A9C", "E07BFF", "cargo", "stow", "kit", ""],
	"stowaway:E": ["C45BE6", "FFFFFF", "cargo", "jump_ship", "kit", ""],
	"stowaway:R": ["B040D8", "FFB8FF", "cargo", "breakout", "kit", ""],
	"passive:stowaway": ["9A4AB8", "F0A8FF", "cargo", "", "ring", ""],
	"passive:stowaway/exit": ["C45BE6", "F0A8FF", "cargo", "exit", "kit", ""],
	"passive:stowaway/crit": ["E07BFF", "FFFFFF", "cargo", "first_cut", "kit", ""],
	# Parsec (roadmap): jump-drive violet, thruster steam.
	"parsec:Q": ["B87BFF", "D8CCFF", "steam", "ram", "kit", "knife"],
	"parsec:W": ["A05CF0", "FFEC7A", "steam", "provoke", "kit", ""],
	"parsec:E": ["CDA2FF", "FFFFFF", "steam", "hop", "kit", ""],
	"parsec:R": ["C9B8FF", "A05CF0", "steam", "parsec_jump", "kit", ""],
	"passive:parsec": ["AC6CF8", "E8E0FF", "steam", "distance", "kit", ""],
	"passive:parsec/dash_guard": ["C28CFF", "FFFFFF", "steam", "dash_guard", "kit", ""],
	# Bivouac (Home): cream canvas and setting foam with safety-orange seal
	# tape ("foam"); the dome, patch and bounce draw on visuals/bivouac_fx.gd.
	"bivouac:Q": ["FFE4A8", "FFCA3D", "foam", "seal", "kit", "foam"],
	"bivouac:W": ["FFEF8F", "FFCA3D", "foam", "patchwork", "kit", ""],
	"bivouac:E": ["F2E59A", "FFCA3D", "foam", "bounce", "kit", ""],
	"bivouac:R": ["FFF6A0", "FFCA3D", "foam", "canvas", "kit", ""],
	"passive:bivouac": ["FFF1CC", "FFCA3D", "foam", "pressure", "kit", ""],
	"passive:bivouac/ripple": ["FFF4D8", "FFDB70", "foam", "dent", "kit", ""],
	"passive:bivouac/off": ["E8D6A8", "8A7A64", "foam", "valve", "kit", ""],
	"astronaut:Q": ["FFEC7A", "FFFFFF", "stars", "leash", "kit", "carabiner"],
	"astronaut:W": ["FFD98A", "9FFCFF", "stars", "lifering", "kit", ""],
	"astronaut:E": ["FFE44A", "B8F0FF", "stars", "thrust", "kit", "thruster"],
	"astronaut:R": ["E8F4FF", "FFEC7A", "stars", "runway", "kit", ""],
	"passive:astronaut": ["F2F6FF", "FFEC7A", "stars", "charge", "kit", ""],
	# Nebula-Touched update: violet nebula accents over each champion's light.
	"wane:Q": ["AE6BFF", "E8ECF4", "dusk", "lightless", "kit", "dark_star"],
	"wane:W": ["692FB0", "AE6BFF", "dusk", "shade_pool", "kit", ""],
	"wane:E": ["FB9CFF", "F4F4F4", "dusk", "starfall", "kit", ""],
	"wane:R": ["401A70", "CA9CFF", "dusk", "eleventh_hour", "kit", ""],
	"passive:wane": ["8C4FD8", "E8ECF4", "dusk", "", "crown", ""],

	# Wiretap: phosphor green, square pulses and tape. The recordings it plays
	# keep their owner's row (fx_key).
	"wiretap:Q": ["B4FF7A", "F4FFE6", "signal", "call_back", "kit", "dial_pulse"],
	"wiretap:W": ["9BEB62", "E9FFD6", "static", "busy_cells", "kit", ""],
	"wiretap:E": ["E4FFB0", "A89484", "wake", "fast_forward", "kit", ""],
	"wiretap:R": ["98E84C", "A89484", "panels", "reel_plan", "kit", "noise_wall"],
	"passive:wiretap": ["B4FF7A", "A89484", "static", "", "crown", ""],
	# Lodestar: warm gold starlight on the "stars" motif.
	"lodestar:Q": ["FFF48A", "FFFFFF", "stars", "starline", "kit", "guide_star"],
	"lodestar:W": ["FFED5A", "FFF4C8", "stars", "guiding", "kit", ""],
	"lodestar:E": ["FFF0B8", "9FFCFF", "stars", "polaris", "kit", ""],
	"lodestar:R": ["FFE93C", "FFFFFF", "stars", "north_star", "kit", ""],
	"passive:lodestar": ["FFF7A0", "FFFFFF", "stars", "true_heading", "kit", ""],
	# Corvid: black drones with red eyes ("drones").
	"corvid:Q": ["3A3F52", "FF4AA8", "drones", "peck_tracks", "kit", "crow_trio"],
	"corvid:W": ["231E30", "8A90B8", "drones", "scatter_down", "kit", ""],
	"corvid:E": ["FF4AA8", "2A2E3C", "drones", "reform_call", "kit", ""],
	"corvid:R": ["C21E79", "3A3F52", "drones", "strike_mark", "kit", ""],
	"passive:corvid": ["5A5F78", "FF4AA8", "drones", "flock_tally", "kit", ""],
	# Flock Mark pop (BETA): the drones burst red and fold back as a shield.
	"passive:corvid/flock_pop": ["FF2A9C", "8A90B8", "drones", "flock_tally", "kit", ""],
	# Sable: night-watch blue blades and star specks ("nightblade").
	"sable:Q": ["966FFF", "F88CFF", "nightblade", "moon_cut", "kit", ""],
	"sable:W": ["A9BCFF", "966FFF", "nightblade", "moon_throw", "kit", "night_knife"],
	"sable:E": ["593AA8", "A9BCFF", "nightblade", "night_step", "kit", ""],
	"sable:R": ["472B8C", "D8E2FF", "nightblade", "dead_of_night", "kit", ""],
	"passive:sable": ["AD8FFF", "E8F0FF", "nightblade", "", "crown", ""],
	"passive:sable/marks": ["966FFF", "FFFFFF", "nightblade", "", "ring", ""],
	"passive:sable/detonate": ["DDE6FF", "754AE0", "nightblade", "", "burst", ""],
	# Ferrite: rust and iron filings, with a hot red pole ("filings").
	"ferrite:Q": ["C9AD5A", "FFDB70", "filings", "lodestone", "kit", "ore"],
	"ferrite:W": ["F6EBCB", "FFA6D8", "filings", "polarity", "kit", ""],
	"ferrite:E": ["B0933F", "FFEAA0", "filings", "rail", "kit", ""],
	"ferrite:R": ["8C6E2A", "FFDB70", "filings", "iron_slam", "kit", ""],
	"passive:ferrite": ["D4BA6A", "795FFF", "filings", "ore_vein", "kit", ""],
	"passive:ferrite/magnetized": ["E0B23A", "FFEAA0", "filings", "", "implode", ""],
	"passive:ferrite/repel": ["FFB23A", "E0B23A", "filings", "", "burst", ""],
	# Redshift: red-shifted pink streaks ("doppler").
	"redshift:Q": ["FF5AB8", "FFD0DA", "doppler", "slip", "kit", ""],
	"redshift:W": ["FF8ACC", "FFE0E8", "doppler", "blur", "kit", ""],
	"redshift:E": ["D03A91", "FF8ACC", "doppler", "recall_image", "kit", ""],
	"redshift:R": ["B01E76", "FFB0C0", "doppler", "light_delay", "kit", ""],
	"passive:redshift": ["FF6ABF", "FFFFFF", "doppler", "lag", "kit", ""],
	"passive:redshift/afterimage": ["FF4AB0", "FFC0CC", "doppler", "lag", "kit", ""],
	"passive:redshift/image_pop": ["FFC0CC", "FF4AB0", "doppler", "lag_image", "burst", ""],
	"passive:redshift/image_swap": ["FF2AA4", "FFE0E8", "doppler", "lag_swap", "kit", ""],
	# Drydock: yard-yellow sparks and welding light ("rivets").
	"drydock:Q": ["FFE93A", "FFCB20", "rivets", "bolt_hole", "kit", "hex_bolt"],
	"drydock:W": ["FFF04A", "5FF3FF", "rivets", "scaffold", "kit", ""],
	"drydock:E": ["FFDE20", "5FFFD0", "rivets", "tow_clamp", "kit", "jaws"],
	"drydock:R": ["FFF370", "5FFFD0", "rivets", "dry_dock", "kit", ""],
	"passive:drydock": ["FFEC60", "5FFFD0", "rivets", "repair_order", "kit", ""],
	"truss:Q": ["4CFFC5", "FFDF00", "arcs", "arc_turret", "kit", "bolt"],
	"truss:W": ["3EE0AE", "FFDF00", "panels", "blast_wall", "kit", ""],
	"truss:E": ["5CFFD0", "FFE540", "static", "tripwire", "kit", ""],
	"truss:R": ["44F0B9", "FFDF00", "field", "keystone", "kit", ""],
	"passive:truss": ["60E8BE", "FFDF00", "scrap", "dug_in", "kit", ""],
	# Comet: glacier blue and white ice streaming off a comet ("comet").
	"comet:Q": ["9FFAFF", "FFFFFF", "comet", "sliver", "kit", "nucleus"],
	"comet:W": ["C8F2FF", "7FF8FF", "comet", "coma", "kit", ""],
	"comet:E": ["7FF8FF", "E8FBFF", "comet", "tailspin", "kit", ""],
	"comet:R": ["5CF3FF", "FFFFFF", "comet", "longburn", "kit", ""],
	"passive:comet": ["B8EEFF", "FFFFFF", "comet", "momentum", "kit", ""],
	# Magnetar: collapsed-star orange on bending field lines ("field").
	"magnetar:Q": ["FFC94D", "FFE0C8", "field", "field_line", "kit", "starcore"],
	"magnetar:W": ["FFBA2A", "FF8CD8", "field", "repulse", "kit", ""],
	"magnetar:E": ["FFD460", "FFFFFF", "field", "attract", "kit", ""],
	"magnetar:R": ["FFF1D2", "FFB31E", "field", "neutron", "kit", ""],
	"passive:magnetar": ["FFDB80", "FFFFFF", "field", "fluxline", "kit", ""],
	# Meridian: pale survey blue, map crosses and grid lines ("survey").
	"meridian:Q": ["B4CCFF", "FFFFFF", "survey", "plotted", "kit", ""],
	"meridian:W": ["B29AFF", "E8EEFF", "survey", "benchmark", "kit", ""],
	"meridian:E": ["C8D8FF", "9B7AFF", "survey", "boundary", "kit", ""],
	"meridian:R": ["A98CFF", "FFFFFF", "survey", "longitude", "kit", ""],
	"passive:meridian": ["D0DCFF", "FFFFFF", "survey", "mapped", "kit", ""],
	"passive:meridian/route_toll": ["A8C0FF", "F0F4FF", "survey", "toll", "kit", ""],
	# Ansible: violet comms light on the "entangle" motif.
	"ansible:Q": ["C88CFF", "FFFFFF", "entangle", "ping", "kit", "pinger"],
	"ansible:W": ["C6A6FF", "8AFEFF", "entangle", "split_shield", "kit", ""],
	"ansible:E": ["B66BFF", "E8D8FF", "entangle", "swap", "kit", ""],
	"ansible:R": ["AA55FF", "FFB8F4", "entangle", "quantum_pair", "kit", ""],
	"passive:ansible": ["C9A8FF", "FFFFFF", "entangle", "paired", "kit", ""],
	# Cadence: sky-blue signal light on the "carrier" motif.
	"cadence:Q": ["8FF6FF", "B0FFD8", "carrier", "carrier_wave", "kit", "pulse"],
	"cadence:W": ["A8E4FF", "FFFFFF", "carrier", "level_bars", "kit", ""],
	"cadence:E": ["6CF0FF", "D8C8FF", "carrier", "torn_rows", "kit", "static_wall"],
	"cadence:R": ["7FFDFF", "FFFFFF", "carrier", "mast_arcs", "kit", ""],
	"passive:cadence": ["7FFDFF", "E8F8FF", "carrier", "accord", "kit", ""],
	# Orrery: periwinkle planets and brass on the "orbits" motif.
	"orrery:Q": ["B59AFF", "FFEB8A", "orbits", "set_orbit", "kit", ""],
	"orrery:W": ["A27FFF", "FFFFFF", "orbits", "align", "kit", "planet"],
	"orrery:E": ["B4C2FF", "D9C96A", "orbits", "gears", "kit", ""],
	"orrery:R": ["AB8AFF", "FFE770", "orbits", "grand_orrery", "kit", ""],
	"passive:orrery": ["A8B8FF", "FFEB8A", "orbits", "model", "kit", ""],
	# Goobler and the Pickler: stellar colors on a shared "debris" motif.
	"goobler:Q": ["FFF6E0", "FFDE47", "debris", "intercept", "kit", "star"],
	"goobler:W": ["FFE93C", "FFCB1E", "debris", "solar_flare", "kit", ""],
	"goobler:E": ["5FF3FF", "D8F4FF", "debris", "docking_burn", "kit", ""],
	"goobler:R": ["C81E6A", "FFC23A", "debris", "red_giant", "kit", ""],
	"passive:goobler": ["FFE9A8", "FFBA3A", "debris", "binary_lock", "kit", ""],
	# Capcom: mission-control gold with comm chevrons ("signal").
	"capcom:Q": ["FFF06A", "FFFFFF", "signal", "airdrop", "kit", ""],
	"capcom:W": ["FFF7A0", "8AFEFF", "signal", "comms", "kit", "radio"],
	"capcom:E": ["FFF2C0", "8AFFDE", "signal", "beacon", "kit", ""],
	"capcom:R": ["D2FF4A", "8AFEFF", "signal", "resupply", "kit", ""],
	"passive:capcom": ["FFF58F", "FFFFFF", "signal", "manifest", "kit", ""],
	# Accretor: copper hull fragments drawn inward ("accrete").
	"accretor:Q": ["E0BE5A", "FFEAA0", "accrete", "gather", "kit", ""],
	"accretor:W": ["C09F48", "FFE790", "accrete", "bedrock", "kit", ""],
	"accretor:E": ["F0D068", "FFFFFF", "accrete", "roll", "kit", ""],
	"accretor:R": ["FFF3DC", "D0A130", "accrete", "collapse", "kit", ""],
	"passive:accretor": ["E8C770", "FFFFFF", "accrete", "debris_ring", "kit", ""],
	# Accrete: debris knocked loose, and debris locking on as plating.
	"passive:accretor/accrete_drop": ["B89748", "FFE0C0", "accrete", "knocked_loose", "kit", ""],
	"passive:accretor/accrete": ["FFDF80", "FFFFFF", "accrete", "plating", "kit", ""],
	# Q.U.I.N.N.: sand-gold planetary dust kicked up by treads ("dust").
	"rover:Q": ["E8D770", "FFFFFF", "dust", "furrow", "kit", ""],
	"rover:W": ["C8BA70", "FFF2A0", "dust", "duststorm", "kit", ""],
	"rover:E": ["F0E390", "8AF3FF", "dust", "drum", "kit", "winch"],
	"rover:R": ["D8C448", "FFF0C0", "dust", "borehole", "kit", ""],
	"passive:rover": ["E0D380", "FFFFFF", "dust", "tread", "kit", ""],

	"vigil:Q": ["814FB8", "4FEDF7", "crystal", "closing_gap", "kit", ""],
	"vigil:W": ["CA9CFF", "FFFFFF", "crystal", "breakwater", "kit", ""],
	"vigil:E": ["B17FE8", "4FEDF7", "crystal", "shard_lash", "kit", "glass_lash"],
	"vigil:R": ["C9A6FF", "FF8CF8", "crystal", "let_it_take", "kit", ""],
	"passive:vigil": ["A87AE0", "E8ECF4", "crystal", "", "crown", ""],
	# Fixation (BETA spellblade): the charge creeps up the glass arm, the
	# charged hit shatters white-violet on the target.
	"passive:vigil/spellblade": ["CA9CFF", "E8ECF4", "crystal", "fixation", "kit", ""],
	"passive:vigil/spellblade_hit": ["E8ECF4", "B17FE8", "crystal", "cracks", "burst", ""],

	"hush:Q": ["4FEDF7", "CA9CFF", "static", "feedback", "kit", "spike"],
	"hush:W": ["7AFCFF", "CA9CFF", "static", "dead_air", "kit", ""],
	"hush:W_mark": ["66F6FF", "CA9CFF", "static", "", "ring", ""],
	"hush:E_hit": ["CA9CFF", "4FEDF7", "static", "", "burst", ""],
	"hush:E": ["CA9CFF", "4FEDF7", "static", "signal_jump", "kit", ""],
	"hush:R": ["803FD0", "7AFCFF", "static", "dropout", "kit", ""],
	"passive:hush": ["66F6FF", "D8C8FF", "static", "", "crown", ""],

	"spall:Q": ["FFD94D", "CA9CFF", "grit", "crystal_shot", "kit", "crystal_round"],
	"spall:W": ["FFE47A", "FFFFFF", "grit", "kickback", "kit", ""],
	"spall:E": ["FFCA2A", "FFEFA0", "grit", "hot_vein", "kit", ""],
	"spall:R": ["B17FE8", "FFD94D", "grit", "mother_lode", "kit", ""],
	"passive:spall": ["E0C150", "C9A6FF", "grit", "", "crown", ""],

	"crucible:Q": ["FFD23C", "CDFF8C", "slag", "ladle", "kit", ""],
	"crucible:W": ["FFE370", "CA9CFF", "slag", "forge_ward", "kit", ""],
	"crucible:E": ["FFC22A", "CA9CFF", "slag", "quench", "kit", "ladleful"],
	"crucible:R": ["CA9CFF", "FFD23C", "slag", "mold", "kit", ""],
	"passive:crucible": ["FFDC60", "E8ECF4", "slag", "heat_sink", "kit", ""],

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
	# Knell (Voyager Test): bell gold and candlelight.
	"knell:Q": ["FFC65C", "FFF1C9", "embers", "toll_ring", "kit", ""],
	"knell:W": ["FFD995", "FFB84A", "embers", "candle_glow", "kit", ""],
	"knell:E": ["FFF0D2", "FFC65C", "embers", "carried", "kit", ""],
	"knell:R": ["FFE3A3", "FFC65C", "embers", "called_back", "kit", ""],
	"passive:knell": ["FFE0A8", "FFFFFF", "embers", "left_on", "kit", ""],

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

	# Oort: pale ice shards that drift ("icebelt"); her belt's breaks, lends
	# Torpor (Voyager Test): moth-dust mint and silk white, everything soft.
	"torpor:Q": ["7FE0C4", "F6F1E4", "wingdust", "wingbeat", "kit", ""],
	"torpor:W": ["CFE8D8", "FFFFFF", "wingdust", "cocoon", "kit", ""],
	"torpor:E": ["9FEBD2", "E6E2D6", "wingdust", "drift", "kit", ""],
	"torpor:R": ["BFF5E2", "FFFFFF", "wingdust", "long_winter", "kit", ""],
	"passive:torpor": ["A8EED8", "F6F1E4", "wingdust", "wing_dust", "kit", ""],
	# and growth each get their own look.
	"oort:Q": ["A8D8FF", "FFFFFF", "icebelt", "comet", "kit", "snowball"],
	"oort:W": ["C8E8FF", "7FDBE8", "icebelt", "comet_tow", "kit", ""],
	"oort:E": ["90E6F0", "E8F8FF", "icebelt", "rink", "kit", ""],
	"oort:R": ["E0F4FF", "A8D8FF", "icebelt", "heliopause", "kit", ""],
	"passive:oort": ["B8E0FF", "FFFFFF", "icebelt", "belt", "kit", ""],
	"passive:oort/belt_break": ["E8F8FF", "8FF0FF", "icebelt", "belt_chip", "kit", ""],
	"passive:oort/belt_lend": ["B0DCFF", "FFFFFF", "icebelt", "belt_loan", "kit", ""],
	"passive:oort/belt_grow": ["D0ECFF", "7FDBE8", "icebelt", "belt_bloom", "kit", ""],
	# Gyre: gas-giant cream and rust bands spun outward ("storm").
	"gyre:Q": ["FFDD6B", "CDFF8C", "storm", "squall_line", "kit", ""],
	"gyre:W": ["E8FF4A", "FFE0B0", "storm", "storm_wall", "kit", ""],
	"gyre:E": ["FFE78A", "FFFFFF", "storm", "calm_eye", "kit", ""],
	"gyre:R": ["E8A12A", "FFF2D8", "storm", "red_spot", "kit", ""],
	"passive:gyre": ["FFE280", "FFFFFF", "storm", "low_pressure", "kit", ""],
	# Cinder: re-entry red-orange with white-hot accents ("cinders").
	"cinder:Q": ["FFBA3D", "FFEB8A", "cinders", "slash", "kit", ""],
	"cinder:W": ["FFAB20", "FFF2A0", "cinders", "flashover", "kit", ""],
	"cinder:E": ["FFC950", "FFF0C0", "cinders", "reentry_bow", "kit", "bow_shock"],
	"cinder:R": ["FFA310", "FFDC60", "cinders", "burnout", "kit", ""],
	"passive:cinder": ["FFC248", "FFE0B0", "cinders", "afterburn", "kit", ""],
	# Maser: microwave green, leaning to blue so it never reads as green team.
	"maser:Q": ["2CF0A8", "E8FFF5", "notes", "long_pulse", "kit", ""],
	"maser:W": ["1CC487", "B8FFE4", "notes", "held_note", "kit", ""],
	"maser:E": ["17A874", "8CFFD6", "notes", "kick_pulse", "kit", ""],
	"maser:R": ["5CFFC4", "FFFFFF", "notes", "standing", "kit", ""],
	"passive:maser": ["2CF0A8", "C8FFE8", "notes", "in_phase", "kit", ""],
	# Photon (BETA): pale-gold light on the "prism" motif; mirrors, bounces
	# and a charging laser.
	"photon:Q": ["FFF3A8", "FFFFFF", "prism", "set_mirror", "kit", ""],
	"photon:W": ["FFF56A", "F4F4F4", "prism", "focal", "kit", ""],
	"photon:E": ["FFF8D0", "FFED4A", "prism", "lightstep", "kit", ""],
	"photon:R": ["FFF680", "FFFFFF", "prism", "aperture", "kit", ""],
	"passive:photon": ["FFFAA0", "FFFFFF", "prism", "glance", "kit", ""],
	# Albedo (BETA): ice-white glare; a flash cone, a mirror plate, a dome.
	"albedo:Q": ["E6F6FF", "FFF8D0", "glare", "flash_bulb", "kit", ""],
	"albedo:W": ["CDEBFF", "FFFFFF", "glare", "mirror_plate", "kit", ""],
	"albedo:E": ["B8E2FF", "FFFFFF", "glare", "step_in", "kit", ""],
	"albedo:R": ["F2FAFF", "A8DCFF", "glare", "white_out", "kit", ""],
	"passive:albedo": ["D6F0FF", "FFFFFF", "glare", "glint", "kit", ""],
	# Mirage (BETA): lilac heat haze with warm sand accents; decoys, an oasis.
	"mirage:Q": ["D9A6FF", "FFE0B0", "haze", "heat_haze", "kit", ""],
	"mirage:W": ["D190FF", "FFFFFF", "haze", "twinned", "kit", ""],
	"mirage:E": ["E8C8FF", "FFEFA0", "haze", "heat_fade", "kit", ""],
	"mirage:R": ["C180F0", "FFF2A0", "haze", "oasis", "kit", ""],
	"passive:mirage": ["E0B8FF", "FFFFFF", "haze", "shimmer", "kit", ""],
	"passive:mirage/decoy_feedback": ["D59CFF", "FFE8C0", "haze", "cracks", "burst", ""],

	# Tachyon: amber clockwork, ticks and crosshairs that hang in the air.
	"tachyon:Q": ["FFD540", "FFF0D0", "chrono", "echo", "kit", ""],
	"tachyon:W": ["FFCB2A", "FFF3A0", "chrono", "lead", "kit", ""],
	"tachyon:E": ["FFDE5A", "FFFFFF", "chrono", "backstep", "kit", ""],
	"tachyon:R": ["FFD43D", "FFEFA0", "chrono", "loop", "kit", ""],
	"passive:tachyon": ["FFE370", "FFFFFF", "chrono", "prefire", "kit", ""],

	# Quasar: violet jets from a white-hot core.
	"quasar:Q": ["B178FF", "E6E0FF", "jets", "jet_pulse", "kit", ""],
	"quasar:W": ["9F5CFF", "C8F0FF", "jets", "lens", "kit", ""],
	"quasar:E": ["BD8CFF", "FFFFFF", "jets", "recoil", "kit", ""],
	"quasar:R": ["A86BFF", "F0E8FF", "jets", "jets", "kit", ""],
	"passive:quasar": ["C296FF", "FFFFFF", "jets", "feed", "kit", ""],
	"infall:Q": ["FFA42B", "FFE6B0", "embers", "torn", "kit", ""],
	"infall:W": ["E09434", "FFD090", "embers", "soft_clock", "kit", ""],
	"infall:E": ["F59E26", "D8B49A", "embers", "fall_in", "kit", ""],
	"infall:R": ["FF9B1A", "FFF0D0", "embers", "last_ring", "kit", ""],
	"passive:infall": ["F0A23C", "FFD79A", "embers", "hot_disc", "kit", ""],

	# Solstice: sky blue with sun gold by Day, deep moon blue by Night
	# ("/night" recipes), both together in her dual stance ("/dual").
	"solstice:Q": ["947FFF", "FFEC7A", "solar", "sunbolt", "kit", "sun"],
	"solstice:Q/night": ["8D5FFF", "D8E4FF", "solar", "moonbolt", "kit", "moon"],
	"solstice:Q/dual": ["B09FFF", "FFE860", "solar", "eclipse_bolt", "kit", "sun_and_moon"],
	"solstice:W": ["A08FFF", "FFE04A", "solar", "noon", "kit", ""],
	"solstice:W/night": ["774FE0", "BFD0FF", "solar", "moonrise", "kit", ""],
	"solstice:E": ["A8D0FF", "FFF2A0", "solar", "twilight", "kit", ""],
	"solstice:R": ["947FFF", "FFEC60", "solar", "longest_day", "kit", ""],
	"passive:solstice": ["B0D4FF", "FFF5A0", "solar", "season", "kit", ""],

	# Tardigrade: green claw marks and shock rings, Moon dust, and the water
	# he carries.
	"tardigrade:Q": ["C4DC5A", "F2E8C6", "bite", "claw_rake", "kit", ""],
	"tardigrade:W": ["CFF5EE", "B9DC62", "vent", "wet_ring", "kit", ""],
	"tardigrade:E": ["B8AE97", "B9DC62", "foam", "belly_print", "kit", ""],
	"tardigrade:R": ["96E35A", "F4FFD0", "moonchips", "roll_track", "kit", ""],
	"passive:tardigrade": ["D0E89A", "D6CDB0", "cargo", "dry_husk", "kit", ""],
	# Summit (DEV): Home climber's warm gold with glacier white and rope red
	# on the "scree" motif (rock chunks and snow). Rockfall's rings, Axe
	# Drop's crack, Bound's chevrons, Peak Drop's beacon reticle; Second
	# Wind's gold shell with a green-white regen mist (AbilityFx summit_*).
	"summit:Q": ["F2D844", "E8F4FF", "scree", "scarp", "kit", ""],
	"summit:W": ["FFEC7A", "E8F4FF", "scree", "fissure", "kit", ""],
	"summit:E": ["E8D76A", "FFFFFF", "scree", "crampon", "kit", ""],
	"summit:R": ["FFE85A", "D9933A", "scree", "peak", "kit", ""],
	"passive:summit": ["FFF2A0", "E8F4FF", "scree", "cairn", "kit", ""],
	"passive:summit/second_wind": ["FFEC7A", "C8FFE0", "scree", "gale", "kit", ""],
	# Avalanche talent: Peak Drop's landing leaves a snowy slow field.
	"summit:R/well": ["E0D060", "E8F4FF", "scree", "dots", "sigil", ""],
	# Strafe (DEV): hot gunmetal orange, twin SMGs. The Right gun's tracers
	# are hot orange, the Left gun's pale cyan, so the alternation reads at a
	# glance; "tracers" are short streaks with brass casings dropping out.
	# Umbra: a living eclipse. Black-violet "dusk" haze with molten gold
	# corona light (his own gold, apart from Corona's flame orange).
	"umbra:Q": ["F2D940", "2D2238", "dusk", "crescents", "kit", ""],
	"umbra:W": ["FFEC7A", "201828", "dusk", "totality", "kit", ""],
	"umbra:E": ["E0C530", "FFF0C0", "dusk", "shadow_cones", "kit", ""],
	"umbra:R": ["FFE857", "18101F", "dusk", "full_eclipse", "kit", ""],
	"passive:umbra": ["D9C341", "403050", "dusk", "penumbra", "kit", ""],
	# Kessler: orbital debris. Cyan magnetic glow on bare-titanium "debris".
	"kessler:Q": ["39FAFF", "D8E4EC", "debris", "crater", "kit", ""],
	"kessler:W": ["2AD0D8", "9FFCFF", "debris", "debris_belt", "kit", ""],
	"kessler:E": ["7FFEFF", "FFFFFF", "debris", "clear_orbit", "kit", ""],
	"kessler:R": ["00F8FF", "E6FBFF", "debris", "chain", "kit", ""],
	"passive:kessler": ["4FEBF0", "B8C8D2", "debris", "shard_orbit", "kit", ""],
	"strafe:Q": ["F2B833", "A8ECFF", "tracers", "slide_step", "kit", ""],
	"strafe:W": ["FFCA3A", "FFF2A0", "tracers", "hot_mags", "kit", ""],
	"strafe:E": ["FFB31A", "FFFFFF", "tracers", "pin_down", "kit", "twin_rounds"],
	"strafe:R": ["F2B833", "A8ECFF", "tracers", "overclock", "kit", ""],
	"passive:strafe": ["F2B833", "FFEAA0", "tracers", "twin_rhythm", "kit", ""],
	"passive:strafe/right_shot": ["FFBB1A", "FFE380", "tracers", "", "burst", "bolt"],
	"passive:strafe/left_shot": ["A8ECFF", "E8FAFF", "tracers", "", "burst", "bolt"],
	"passive:strafe/both_shot": ["FFBB1A", "A8ECFF", "tracers", "", "burst", "bolt"],
	"passive:strafe/tally": ["F2B833", "FFFFFF", "tracers", "tally", "kit", ""],
	"passive:strafe/true_shot": ["FFFFFF", "FFBB1A", "tracers", "true_shot", "kit", "bolt"],
	# Roche (DEV): pale moon silver-teal on the "moonchips" motif (chips of
	# a torn moon ring drawn inward like a tide). Theft streams are silver;
	# Roche Limit is a wide ring of debris with an inward pull.
	"roche:Q": ["9FD4CF", "E8F0F2", "moonchips", "fracture", "kit", "moonshard"],
	"roche:W": ["B8E6E1", "FFFFFF", "moonchips", "swell", "kit", ""],
	"roche:E": ["7FC4BC", "E8F0F2", "moonchips", "bind", "kit", ""],
	"roche:R": ["9FD4CF", "E8F0F2", "moonchips", "limit", "kit", ""],
	"passive:roche": ["9FD4CF", "E8F0F2", "moonchips", "tithe", "kit", ""],
	"passive:roche/steal": ["E8F0F2", "9FD4CF", "moonchips", "tithe", "kit", ""],
	"passive:roche/shatter": ["FFFFFF", "9FD4CF", "moonchips", "fracture", "kit", ""],
	"passive:roche/tether": ["7FC4BC", "FFFFFF", "moonchips", "bind", "kit", ""],
	# Vela (DEV): pale solar blue with sun-gold seams, on the "sails" motif
	# (foil scraps streaming off on the solar wind). Sail Shot is a long
	# pale lance with gold sparks at each unit it pierces; Solar Sail lights
	# her up gold.
	"vela:Q": ["A6E4FF", "F2DE4E", "sails", "heading", "kit", "lance"],
	"vela:W": ["BDEBFF", "F2DE4E", "sails", "two_sails", "kit", ""],
	"vela:E": ["8FF7FF", "FFFFFF", "sails", "zigzag", "kit", ""],
	"vela:R": ["F2DE4E", "A6E4FF", "sails", "sun_rays", "kit", ""],
	"passive:vela": ["A6E4FF", "E8F8FF", "sails", "wind_curls", "kit", ""],
	"passive:vela/full_sail": ["F2DE4E", "FFFFFF", "sails", "compass_rose", "kit", ""],
	"passive:vela/solar_stack": ["FFEF78", "A6E4FF", "sails", "small_sun", "kit", ""],
	# Zerus: deep Shroud violet on the "shroud" dust motif. Shroud Form
	# (Q/W/E) is soft violet haze with lilac light; Condensed Form (CQ/CW/CE)
	# is black glass with hot violet in the cracks. The kit sets zerus_form,
	# and key_for picks the CQ/CW/CE recipe for a Condensed cast.
	"zerus:Q": ["7D3AB8", "C8B0F0", "shroud", "dust_bank", "kit", ""],
	"zerus:W": ["914AD0", "E0D0FF", "shroud", "veil_ring", "kit", ""],
	"zerus:E": ["612A96", "B89CF0", "shroud", "inversion", "kit", ""],
	"zerus:CQ": ["A650F0", "211230", "shroud", "wick", "kit", ""],
	"zerus:CW": ["6D2EA8", "D8C8FF", "shroud", "seep", "kit", ""],
	"zerus:CE": ["B25CFF", "180C24", "shroud", "black_glass", "kit", ""],
	"zerus:R": ["8338C8", "F0E8FF", "shroud", "phase", "kit", ""],
	"passive:zerus": ["8842C8", "D8C8FF", "shroud", "shroud_mote", "kit", ""],
	# Residue motes (1 to 6, glowing from 2, a chime flash at 6), Crystallize's glass shell and
	# shatter, the execute flash, and the two Phase Change bursts.
	"passive:zerus/residue": ["A15AE0", "E8DCFF", "shroud", "dots", "ring", ""],
	"passive:zerus/residue_full": ["B370F0", "FFFFFF", "shroud", "dots", "crown", ""],
	"passive:zerus/crystallize": ["C380FF", "1D1028", "shroud", "cracks", "implode", ""],
	"passive:zerus/execute": ["E0C8FF", "9A2AFF", "shroud", "cracks", "nova", ""],
	"passive:zerus/form_shroud": ["9150D0", "C8B8F0", "shroud", "", "burst", ""],
	"passive:zerus/form_condensed": ["2E1840", "B25CFF", "shroud", "", "implode", ""],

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
	# A borrowed ability (Wiretap's Playback) keeps the look of its owner.
	if a is AbilityData and a.has_meta(&"fx_key"):
		return str(a.get_meta(&"fx_key"))
	if a == null or caster == null or not is_instance_valid(caster):
		return ""
	if caster.get("abilities") is Dictionary:
		var champ := champion_id(caster)
		if a is AbilityData and a.brood_slot > 0:
			return "%s:%s%d" % [champ, a.key, a.brood_slot]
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
	var kit = caster.get("kit")
	if kit is VoyagerKit and kit.second_form() and RECIPES.has(champ + ":C" + k):
		return champ + ":C" + k
	return champ + ":" + k


## "flashpoint" for a champion built from res://data/flashpoint.tres.
static func champion_id(c) -> String:
	var d = c.get("data") if c != null and is_instance_valid(c) else null
	if d == null or d.resource_path == "":
		return ""
	return d.resource_path.get_file().get_basename()


## The same, but the owner's while Wiretap plays an ultimate it borrowed.
static func playing_id(c) -> String:
	return c.borrowing if c is Champion and c.is_borrower() else champion_id(c)


## The recipe key for passive `st` ("passive:chorus") when it fired effect
## `pe`: its own variant ("passive:chorus/damage_enemies") if the table has
## one, else `st`. Lets a passive with two effects (Chorus's chords) or a
## special trigger (Corvid's Flock Mark pop) look different each way.
static func passive_key(st: String, pe: String) -> String:
	if pe != "" and RECIPES.has(st + "/" + pe):
		return st + "/" + pe
	return st


## The recipe for `key`, resolved: {key, color, accent, motif, ground, form,
## shape}. Unknown keys get fallback(key, kind). `by` is who or what it comes
## from (a unit, a shot, an area: anything with a team), so a Voyager in a
## higher tier skin casts in that skin's look (SkinKit.dye).
static func recipe(key: String, kind := "", by = null) -> Dictionary:
	var r: Array = RECIPES.get(key, [])
	if r.is_empty():
		return fallback(key, kind)
	return SkinKit.dye({"key": key, "color": Color(r[0]), "accent": Color(r[1]), "motif": r[2],
		"ground": r[3], "form": r[4], "shape": r[5]}, by)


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
