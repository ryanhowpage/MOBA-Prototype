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
	"perihelion:Q": ["FFC32E", "FFF38A", "molten", "grid", "burst", "knife"],
	"perihelion:W": ["FFB31A", "FFE44A", "molten", "rings", "nova", ""],
	"perihelion:E": ["FFD45A", "FFF0C8", "molten", "", "spiral", ""],
	"perihelion:R": ["FFCC40", "FFFFFF", "molten", "spokes", "crown", ""],
	"passive:perihelion": ["FFBA2A", "FFEEA0", "molten", "", "ring", ""],
	# Equinox (roadmap): even blue, one blade lit and one dark.
	"equinox:Q": ["735AFF", "F4F1E0", "dusk", "", "burst", ""],
	"equinox:W": ["E8F0FF", "372A55", "dusk", "", "ring", ""],
	"equinox:E": ["7FEDFF", "2B1E50", "dusk", "", "spiral", ""],
	"equinox:R": ["9FF2FF", "18102E", "dusk", "sigil", "implode", ""],
	"passive:equinox": ["7F6AFF", "F4F1E0", "dusk", "", "crown", ""],
	# Lagrange (BETA): still-point teal with amber buoy lights.
	"lagrange:Q": ["2EC4B2", "FFE54A", "moorings", "vortex", "implode", ""],
	"lagrange:W": ["5FE0D0", "FFF3A0", "moorings", "", "ring", ""],
	"lagrange:E": ["23A898", "FFDD30", "moorings", "", "burst", "spear"],
	"lagrange:R": ["7AF0E1", "FFE54A", "moorings", "rings", "pillar", ""],
	"passive:lagrange": ["2EC4B2", "FFEF90", "moorings", "", "crown", ""],
	# Epoch (DEV): clock-face cyan with ivory hands and brass trim
	# ("clockwork"). Her clock, strike, Second Hand, Wind Up dial, Leap
	# Second and Midnight looks are her own (visuals/epoch_fx.gd).
	"epoch:Q": ["4DFFF7", "F4EBD0", "clockwork", "", "spiral", "lance"],
	"epoch:W": ["3FF0ED", "D9C95A", "clockwork", "spokes", "ring", ""],
	"epoch:E": ["8AFFFA", "F4EBD0", "clockwork", "", "burst", ""],
	"epoch:R": ["BFFAFF", "D9C95A", "clockwork", "reticle", "crown", ""],
	"passive:epoch": ["4DFFF7", "D9C95A", "clockwork", "", "crown", ""],
	"passive:epoch/clock": ["6FFFF9", "F4EBD0", "clockwork", "", "ring", ""],
	"passive:epoch/strike": ["E8FDFF", "4DFFF7", "clockwork", "", "nova", ""],
	"klaxon:Q": ["CE3481", "FF4BA0", "steam", "rings", "burst", "wave"],
	"klaxon:W": ["8F1D53", "FFE44A", "steam", "hex", "ring", ""],
	"klaxon:E": ["BB2872", "FFF6A3", "steam", "cracks", "wings", ""],
	"klaxon:R": ["EE388B", "FFD150", "steam", "rings", "pillar", ""],
	"passive:klaxon": ["A52666", "FF4BA0", "steam", "", "crown", ""],
	# Payload (DEV): ordnance olive with designator red ("designator"):
	# red reticles, ground spots and sky columns.
	"drone_druid:R": ["4E6B2A", "C7E04A", "designator", "reticle", "ring", ""],
	"drone_druid:W": ["4E6B2A", "C7E04A", "designator", "rings", "pillar", ""],
	"drone_druid:E": ["4E6B2A", "C7E04A", "designator", "cracks", "burst", ""],
	"drone_druid:Q": ["4E6B2A", "C7E04A", "designator", "vortex", "crown", ""],
	"drone_druid:R1": ["4E6B2A", "C7E04A", "designator", "rings", "ring", ""],
	"drone_druid:W1": ["4E6B2A", "C7E04A", "designator", "waves", "wings", ""],
	"drone_druid:E1": ["4E6B2A", "C7E04A", "designator", "cracks", "nova", ""],
	"drone_druid:R2": ["4E6B2A", "E1C942", "designator", "dots", "ring", ""],
	"drone_druid:W2": ["4E6B2A", "E1C942", "designator", "rings", "wings", ""],
	"drone_druid:E2": ["4E6B2A", "E1C942", "designator", "reticle", "burst", ""],
	"drone_druid:R3": ["4E6B2A", "BB9B44", "designator", "sigil", "pillar", ""],
	"drone_druid:W3": ["4E6B2A", "BB9B44", "designator", "rings", "crown", ""],
	"drone_druid:E3": ["4E6B2A", "BB9B44", "designator", "dots", "nova", ""],
	"passive:drone_druid": ["4E6B2A", "C7E04A", "designator", "", "spiral", ""],
	"payload:Q": ["ACB86A", "FF308C", "designator", "reticle", "ring", ""],
	"payload:W": ["909A5B", "FFB950", "designator", "", "pillar", ""],
	"payload:E": ["9AA870", "E8E0C0", "designator", "dots", "burst", ""],
	"payload:R": ["C8D890", "FF308C", "designator", "rings", "pillar", ""],
	"passive:payload": ["909A5B", "FF308C", "designator", "", "crown", ""],
	"passive:payload/paint": ["B6C078", "FF308C", "designator", "", "ring", ""],
	"passive:payload/strike": ["E8F0C0", "FF308C", "designator", "", "nova", ""],
	"torque:Q": ["7A6512", "FFDF00", "steam", "spokes", "burst", ""],
	"torque:W": ["AA8C0F", "FFE232", "steam", "hex", "ring", ""],
	"torque:E": ["D7B521", "FFF178", "steam", "cracks", "implode", ""],
	"torque:R": ["FFD500", "FFF688", "steam", "spokes", "nova", ""],
	"passive:torque": ["AB8B1C", "FFDF00", "steam", "", "spiral", ""],
	# Hawser: dock-navy steel cable with a cyan glow ("cable"):
	# cable sweeps, a grapnel claw, a deck anchor and a full-turn swirl
	# (visuals/hawser_fx.gd draws the bespoke parts).
	"hawser:Q": ["2CB1B8", "5FF8FF", "cable", "", "wings", ""],
	"hawser:W": ["1D757A", "9FFCFF", "cable", "", "burst", "claw"],
	"hawser:E": ["248A8F", "E6F7FF", "cable", "hex", "ring", ""],
	"hawser:R": ["3ACFD8", "FFFFFF", "cable", "spiral", "spiral", ""],
	"passive:hawser": ["1F8388", "5FF8FF", "cable", "", "nova", ""],
	# Coupler: olive freight tug, lime-lit steel chain ("chain"):
	# a claw flung on its chain, rail buffers, a drawbar lunge and a runaway
	# train (visuals/coupler_fx.gd draws the enemy links and track marks).
	"coupler:Q": ["818F2E", "E5FF5A", "chain", "", "burst", "claw"],
	"coupler:W": ["525A2A", "E8FFB0", "chain", "hex", "ring", ""],
	"coupler:E": ["98A83A", "F2FFD0", "chain", "", "wings", ""],
	"coupler:R": ["C3D84A", "FFFFFF", "chain", "chevrons", "nova", ""],
	"passive:coupler": ["657030", "E5FF5A", "chain", "", "burst", ""],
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
	"geyser:Q": ["3EBEC4", "8FFEFF", "vent", "cracks", "implode", ""],
	"geyser:W": ["5FD2D6", "F2FBFF", "vent", "", "nova", ""],
	"geyser:E": ["2EA6AD", "D8F6FF", "vent", "", "pillar", ""],
	"geyser:R": ["1F9BA3", "B8F2FF", "vent", "cracks", "crown", ""],
	"passive:geyser": ["35B1B8", "8FFEFF", "vent", "cracks", "burst", ""],
	# Drogue (DEV): heat-shield charcoal with re-entry embers ("reentry").
	"drogue:Q": ["5A6474", "FFCA3D", "reentry", "cracks", "burst", "spear"],
	"drogue:W": ["8892A4", "FFEAA0", "reentry", "", "implode", ""],
	"drogue:E": ["6E7888", "FFFFFF", "reentry", "", "wings", ""],
	"drogue:R": ["4A5260", "FFCA3D", "reentry", "sigil", "nova", ""],
	"passive:drogue": ["5A6474", "FFDB70", "reentry", "", "ring", ""],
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
	"bivouac:Q": ["FFE4A8", "FFCA3D", "foam", "dots", "burst", "wave"],
	"bivouac:W": ["FFEF8F", "FFCA3D", "foam", "hex", "ring", ""],
	"bivouac:E": ["F2E59A", "FFF8E8", "foam", "rings", "implode", ""],
	"bivouac:R": ["FFF6A0", "FFCA3D", "foam", "hex", "nova", ""],
	"passive:bivouac": ["FFF1CC", "FFCA3D", "foam", "", "ring", ""],
	"passive:bivouac/ripple": ["FFF4D8", "FFDB70", "foam", "", "burst", ""],
	"passive:bivouac/off": ["E8D6A8", "8A7A64", "foam", "", "implode", ""],
	"astronaut:Q": ["FFEC7A", "FFFFFF", "stars", "", "ring", "claw"],
	"astronaut:W": ["9FFCFF", "FFE6A8", "stars", "rings", "wings", ""],
	"astronaut:E": ["FFE44A", "B8F0FF", "stars", "", "burst", "orb"],
	"astronaut:R": ["E8F4FF", "FFEC7A", "stars", "chevrons", "nova", ""],
	"passive:astronaut": ["F2F6FF", "FFEC7A", "stars", "", "crown", ""],
	# Nebula-Touched update: violet nebula accents over each champion's light.
	"wane:Q": ["AE6BFF", "E8ECF4", "dusk", "", "spiral", "star"],
	"wane:W": ["692FB0", "AE6BFF", "dusk", "vortex", "sigil", ""],
	"wane:E": ["FB9CFF", "F4F4F4", "dusk", "dots", "wings", ""],
	"wane:R": ["401A70", "CA9CFF", "dusk", "spiral", "nova", ""],
	"passive:wane": ["8C4FD8", "E8ECF4", "dusk", "", "crown", ""],
	# Lodestar: warm gold starlight on the "stars" motif.
	"lodestar:Q": ["FFF48A", "FFFFFF", "stars", "", "ring", "lance"],
	"lodestar:W": ["FFED5A", "FFF4C8", "stars", "", "wings", ""],
	"lodestar:E": ["FFF0B8", "9FFCFF", "stars", "hex", "crown", ""],
	"lodestar:R": ["FFE93C", "FFFFFF", "stars", "spokes", "pillar", ""],
	"passive:lodestar": ["FFF7A0", "FFFFFF", "stars", "", "ring", ""],
	# Corvid: black drones with red eyes ("drones").
	"corvid:Q": ["3A3F52", "FF4AA8", "drones", "", "burst", "swarm"],
	"corvid:W": ["231E30", "8A90B8", "drones", "", "implode", ""],
	"corvid:E": ["FF4AA8", "2A2E3C", "drones", "", "spiral", ""],
	"corvid:R": ["C21E79", "3A3F52", "drones", "reticle", "nova", ""],
	"passive:corvid": ["5A5F78", "FF4AA8", "drones", "", "crown", ""],
	# Flock Mark pop (BETA): the drones burst red and fold back as a shield.
	"passive:corvid/flock_pop": ["FF2A9C", "8A90B8", "drones", "", "burst", ""],
	# Sable: night-watch blue blades and star specks ("nightblade").
	"sable:Q": ["966FFF", "F88CFF", "nightblade", "", "ring", ""],
	"sable:W": ["A9BCFF", "966FFF", "nightblade", "", "ring", "knife"],
	"sable:E": ["593AA8", "A9BCFF", "nightblade", "", "implode", ""],
	"sable:R": ["472B8C", "D8E2FF", "nightblade", "reticle", "nova", ""],
	"passive:sable": ["AD8FFF", "E8F0FF", "nightblade", "", "crown", ""],
	"passive:sable/marks": ["966FFF", "FFFFFF", "nightblade", "", "ring", ""],
	"passive:sable/detonate": ["DDE6FF", "754AE0", "nightblade", "", "burst", ""],
	# Ferrite: rust and iron filings, with a hot red pole ("filings").
	"ferrite:Q": ["C9AD5A", "FFDB70", "filings", "", "burst", "orb"],
	"ferrite:W": ["E0C370", "FF8CD0", "filings", "rings", "wings", ""],
	"ferrite:E": ["B0933F", "FFEAA0", "filings", "chevrons", "spiral", ""],
	"ferrite:R": ["8C6E2A", "FFDB70", "filings", "cracks", "nova", ""],
	"passive:ferrite": ["D4BA6A", "795FFF", "filings", "", "ring", ""],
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
	"drydock:Q": ["FFE93A", "FFCB20", "rivets", "", "burst", "bolt"],
	"drydock:W": ["FFF04A", "5FF3FF", "rivets", "grid", "pillar", ""],
	"drydock:E": ["FFDE20", "FFFFFF", "rivets", "chevrons", "implode", "knife"],
	"drydock:R": ["FFF370", "5FFFD0", "rivets", "hex", "nova", ""],
	"passive:drydock": ["FFEC60", "5FFFD0", "rivets", "", "ring", ""],
	"truss:Q": ["4CFFC5", "FFDF00", "arcs", "grid", "pillar", "bolt"],
	"truss:W": ["3EE0AE", "FFDF00", "panels", "chevrons", "burst", ""],
	"truss:E": ["5CFFD0", "FFE540", "static", "dots", "implode", ""],
	"truss:R": ["44F0B9", "FFDF00", "field", "hex", "crown", ""],
	"passive:truss": ["60E8BE", "FFDF00", "scrap", "", "ring", ""],
	# Comet: glacier blue and white ice streaming off a comet ("comet").
	"comet:Q": ["9FFAFF", "FFFFFF", "comet", "", "burst", "orb"],
	"comet:W": ["C8F2FF", "7FF8FF", "comet", "cracks", "crown", ""],
	"comet:E": ["7FF8FF", "E8FBFF", "comet", "spiral", "spiral", ""],
	"comet:R": ["5CF3FF", "FFFFFF", "comet", "chevrons", "wings", ""],
	"passive:comet": ["B8EEFF", "FFFFFF", "comet", "", "ring", ""],
	# Magnetar: collapsed-star orange on bending field lines ("field").
	"magnetar:Q": ["FFC94D", "FFE0C8", "field", "", "ring", "bolt"],
	"magnetar:W": ["FFBA2A", "FF8CD8", "field", "rings", "nova", ""],
	"magnetar:E": ["FFD460", "FFFFFF", "field", "vortex", "implode", ""],
	"magnetar:R": ["FFB31E", "D9FF8C", "field", "spiral", "pillar", ""],
	"passive:magnetar": ["FFDB80", "FFFFFF", "field", "", "crown", ""],
	# Meridian: pale survey blue, map crosses and grid lines ("survey").
	"meridian:Q": ["B4CCFF", "FFFFFF", "survey", "", "wings", ""],
	"meridian:W": ["B29AFF", "E8EEFF", "survey", "reticle", "sigil", ""],
	"meridian:E": ["C8D8FF", "9B7AFF", "survey", "grid", "burst", ""],
	"meridian:R": ["A98CFF", "FFFFFF", "survey", "waves", "pillar", ""],
	"passive:meridian": ["D0DCFF", "FFFFFF", "survey", "", "ring", ""],
	"passive:meridian/route_toll": ["A8C0FF", "F0F4FF", "survey", "grid", "burst", ""],
	# Ansible: violet comms light on the "entangle" motif.
	"ansible:Q": ["C88CFF", "FFFFFF", "entangle", "", "ring", "orb"],
	"ansible:W": ["C6A6FF", "8AFEFF", "entangle", "hex", "wings", ""],
	"ansible:E": ["B66BFF", "E8D8FF", "entangle", "chevrons", "implode", ""],
	"ansible:R": ["AA55FF", "FFB8F4", "entangle", "spiral", "pillar", ""],
	"passive:ansible": ["C9A8FF", "FFFFFF", "entangle", "", "crown", ""],
	# Cadence: sky-blue signal light on the "carrier" motif.
	"cadence:Q": ["8FF6FF", "B0FFD8", "carrier", "", "burst", "disc"],
	"cadence:W": ["A8E4FF", "FFFFFF", "carrier", "waves", "ring", ""],
	"cadence:E": ["6CF0FF", "D8C8FF", "carrier", "", "spiral", "front"],
	"cadence:R": ["7FFDFF", "FFFFFF", "carrier", "rings", "nova", ""],
	"passive:cadence": ["7FFDFF", "E8F8FF", "carrier", "", "crown", ""],
	# Orrery: periwinkle planets and brass on the "orbits" motif.
	"orrery:Q": ["B59AFF", "FFEB8A", "orbits", "", "ring", ""],
	"orrery:W": ["A27FFF", "FFFFFF", "orbits", "reticle", "burst", ""],
	"orrery:E": ["B4C2FF", "D9C96A", "orbits", "spiral", "spiral", ""],
	"orrery:R": ["AB8AFF", "FFE770", "orbits", "rings", "crown", ""],
	"passive:orrery": ["A8B8FF", "FFEB8A", "orbits", "", "ring", ""],
	# Goobler and the Pickler: stellar colors on a shared "debris" motif.
	"goobler:Q": ["FFF6E0", "FFDE47", "debris", "intercept", "kit", "star"],
	"goobler:W": ["FFE93C", "FFCB1E", "debris", "solar_flare", "kit", ""],
	"goobler:E": ["5FF3FF", "D8F4FF", "debris", "docking_burn", "kit", ""],
	"goobler:R": ["C81E6A", "FFC23A", "debris", "red_giant", "kit", ""],
	"passive:goobler": ["FFE9A8", "FFBA3A", "debris", "binary_lock", "kit", ""],
	# Capcom: mission-control gold with comm chevrons ("signal").
	"capcom:Q": ["FFF06A", "FFFFFF", "signal", "reticle", "pillar", ""],
	"capcom:W": ["FFF7A0", "8AFEFF", "signal", "", "burst", "singularity"],
	"capcom:E": ["FFF2C0", "8AFFDE", "signal", "rings", "ring", ""],
	"capcom:R": ["D2FF4A", "FFFFFF", "signal", "grid", "nova", ""],
	"passive:capcom": ["FFF58F", "FFFFFF", "signal", "", "crown", ""],
	# Accretor: copper hull fragments drawn inward ("accrete").
	"accretor:Q": ["E0BE5A", "FFEAA0", "accrete", "vortex", "implode", ""],
	"accretor:W": ["C09F48", "FFE790", "accrete", "hex", "pillar", ""],
	"accretor:E": ["F0D068", "FFFFFF", "accrete", "chevrons", "burst", ""],
	"accretor:R": ["D0A130", "FFDB70", "accrete", "spokes", "spiral", ""],
	"passive:accretor": ["E8C770", "FFFFFF", "accrete", "", "ring", ""],
	# Accrete: debris knocked loose, and debris locking on as plating.
	"passive:accretor/accrete_drop": ["B89748", "FFE0C0", "accrete", "", "burst", ""],
	"passive:accretor/accrete": ["FFDF80", "FFFFFF", "accrete", "", "crown", ""],
	# Q.U.I.N.N.: sand-gold planetary dust kicked up by treads ("dust").
	"rover:Q": ["E8D770", "FFFFFF", "dust", "rings", "burst", "orb"],
	"rover:W": ["C8BA70", "FFF2A0", "dust", "dots", "ring", ""],
	"rover:E": ["F0E390", "8AF3FF", "dust", "", "implode", "claw"],
	"rover:R": ["D8C448", "FFF0C0", "dust", "cracks", "pillar", ""],
	"passive:rover": ["E0D380", "FFFFFF", "dust", "", "crown", ""],

	"vigil:Q": ["814FB8", "4FEDF7", "crystal", "chevrons", "pillar", ""],
	"vigil:W": ["CA9CFF", "FFFFFF", "crystal", "cracks", "ring", ""],
	"vigil:E": ["B17FE8", "4FEDF7", "crystal", "", "burst", "lance"],
	"vigil:R": ["C9A6FF", "FF8CF8", "crystal", "cracks", "nova", ""],
	"passive:vigil": ["A87AE0", "E8ECF4", "crystal", "", "crown", ""],
	# Fixation (BETA spellblade): the charge creeps up the glass arm, the
	# charged hit shatters white-violet on the target.
	"passive:vigil/spellblade": ["CA9CFF", "E8ECF4", "crystal", "", "spiral", ""],
	"passive:vigil/spellblade_hit": ["E8ECF4", "B17FE8", "crystal", "cracks", "burst", ""],

	"hush:Q": ["4FEDF7", "CA9CFF", "static", "", "burst", "bolt"],
	"hush:W": ["7AFCFF", "CA9CFF", "static", "waves", "nova", ""],
	"hush:W_mark": ["66F6FF", "CA9CFF", "static", "", "ring", ""],
	"hush:E_hit": ["CA9CFF", "4FEDF7", "static", "", "burst", ""],
	"hush:E": ["CA9CFF", "4FEDF7", "static", "", "spiral", ""],
	"hush:R": ["803FD0", "7AFCFF", "static", "reticle", "implode", ""],
	"passive:hush": ["66F6FF", "D8C8FF", "static", "", "crown", ""],

	"spall:Q": ["FFD94D", "CA9CFF", "grit", "", "burst", "spear"],
	"spall:W": ["FFE47A", "FFFFFF", "grit", "", "ring", ""],
	"spall:E": ["FFCA2A", "FFEFA0", "grit", "chevrons", "spiral", ""],
	"spall:R": ["B17FE8", "FFD94D", "grit", "cracks", "nova", ""],
	"passive:spall": ["E0C150", "C9A6FF", "grit", "", "crown", ""],

	"crucible:Q": ["FFD23C", "CDFF8C", "slag", "rings", "pillar", ""],
	"crucible:W": ["FFE370", "CA9CFF", "slag", "hex", "wings", ""],
	"crucible:E": ["FFC22A", "CA9CFF", "slag", "", "burst", "disc"],
	"crucible:R": ["CA9CFF", "FFD23C", "slag", "sigil", "pillar", ""],
	"passive:crucible": ["FFDC60", "E8ECF4", "slag", "", "crown", ""],

	"ballast:Q": ["D9BB3A", "C8FF8C", "rivets", "spiral", "ring", "orb"],
	"ballast:W": ["B89F33", "FFF2A0", "rivets", "hex", "pillar", ""],
	"ballast:E": ["8A782B", "E0C960", "rivets", "grid", "sigil", ""],
	"ballast:R": ["FFDA3C", "FFF5C0", "rivets", "spokes", "nova", ""],
	"passive:ballast": ["C0A840", "FFF6A0", "rivets", "cracks", "crown", ""],

	"bloom:Q": ["7CF2CB", "FFB3BC", "petals", "petals", "spiral", ""],
	"bloom:W": ["A3E35A", "7CF2D6", "petals", "dots", "sigil", ""],
	"bloom:E": ["839C4A", "C5F29A", "petals", "hex", "wings", ""],
	"bloom:R": ["4CF5FF", "FF9AD4", "petals", "petals", "nova", ""],
	"passive:bloom": ["8CFFDA", "FFFFFF", "petals", "", "crown", ""],
	# Pollinate (heal_near_target): a pollen-gold bloom over Bloom's green.
	"passive:bloom/heal_near_target": ["CEFF8A", "FFF38A", "petals", "petals", "crown", ""],

	"breach:Q": ["FFA62A", "FFD1B0", "blast", "cracks", "burst", ""],
	"breach:W": ["FFC055", "FFFFFF", "blast", "rings", "ring", ""],
	"breach:E": ["FFB444", "F4F4F4", "blast", "hex", "spiral", ""],
	"breach:R": ["FF2086", "FFCA60", "blast", "cracks", "nova", ""],
	"passive:breach": ["FFC870", "FFFFFF", "blast", "", "wings", ""],

	"bulkhead:Q": ["8FB4D9", "FFE940", "panels", "grid", "ring", ""],
	"bulkhead:W": ["6FCEDC", "FFF38A", "panels", "hex", "pillar", ""],
	"bulkhead:E": ["FFE940", "8FB4D9", "panels", "chevrons", "sigil", ""],
	"bulkhead:R": ["FFB43A", "FFE940", "panels", "sigil", "pillar", ""],
	"passive:bulkhead": ["A8C8E8", "FFFFFF", "panels", "", "crown", ""],

	"chorus:Q": ["8F7AFF", "CCA0FF", "notes", "waves", "wings", ""],
	"chorus:W": ["F8A0FF", "FFFFFF", "notes", "waves", "spiral", ""],
	"chorus:E": ["B970FF", "7AFFF3", "notes", "", "burst", "wave"],
	"chorus:R": ["D28AFF", "7AFFF3", "notes", "waves", "nova", ""],
	"passive:chorus": ["A88AFF", "E8D0FF", "notes", "", "crown", ""],
	# Harmonics' two chords (BETA): Resonance is a cool blue consonant ring,
	# Dissonance a sour pink spike (the pink of the "dissonant" status ring).
	"passive:chorus/shield_allies": ["7AF1FF", "E8F4FF", "notes", "hex", "ring", ""],
	"passive:chorus/damage_enemies": ["FF73D5", "CCA0FF", "notes", "cracks", "burst", ""],

	"coil:Q": ["FF3ACE", "775AFF", "magnet", "spiral", "spiral", ""],
	"coil:W": ["805AFF", "FF3ACE", "magnet", "cracks", "pillar", ""],
	## Charged Fist also uses this magnetic motif for its dash trail.
	"coil:E": ["FF6AE7", "9AF9FF", "magnet", "", "spiral", ""],
	"coil:R": ["E92AFF", "775AFF", "magnet", "vortex", "implode", ""],
	"passive:coil": ["E07AF0", "A08AFF", "magnet", "", "crown", ""],
	# Polarity at 5 charges: a white-hot discharge arcing through the crowd.
	"passive:coil/chain_shock": ["FF8AF4", "E8F4FF", "magnet", "cracks", "burst", ""],

	"corona:Q": ["FFE220", "FFBB00", "stars", "spokes", "sigil", ""],
	"corona:W": ["FFEC40", "BEFF8C", "stars", "rings", "pillar", ""],
	"corona:E": ["FFF170", "FFFFFF", "stars", "hex", "nova", ""],
	"corona:R": ["FFF8A0", "FFB310", "stars", "spiral", "nova", ""],
	"passive:corona": ["FFEB60", "FFFFFF", "stars", "", "burst", ""],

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

	"glass:Q": ["FFE0FA", "FFDF7A", "shards", "", "burst", "knife"],
	"glass:W": ["FFB0F5", "FFFFFF", "shards", "", "wings", ""],
	"glass:E": ["FFA6A6", "E0F0FF", "shards", "cracks", "ring", ""],
	"glass:R": ["FFFFFF", "D48AFF", "shards", "", "nova", "swarm"],
	"passive:glass": ["FFB0CD", "FFFFFF", "shards", "", "crown", ""],

	"regolith:Q": ["C0A486", "F4F4F4", "debris", "rings", "burst", "orb"],
	"regolith:W": ["A08970", "FFE273", "debris", "rings", "ring", ""],
	"regolith:E": ["D0B292", "EAFF8C", "debris", "hex", "ring", ""],
	"regolith:R": ["FFD4B2", "FFEC90", "debris", "spiral", "nova", ""],
	"passive:regolith": ["E0BF9D", "FFFFFF", "debris", "", "crown", ""],

	"ion:Q": ["8D6AFF", "FFFFFF", "arcs", "", "burst", "bolt"],
	"ion:W": ["7D4AFF", "B0D5FF", "arcs", "cracks", "sigil", ""],
	"ion:E": ["A98FFF", "8CFFF3", "arcs", "spokes", "wings", ""],
	"ion:R": ["A56AFF", "866AFF", "arcs", "waves", "pillar", "front"],
	"passive:ion": ["B0C7FF", "F4FF9A", "arcs", "", "burst", ""],

	"cordon:Q": ["40F0D3", "FFFFFF", "hexes", "", "burst", "disc"],
	"cordon:W": ["40FFEE", "D0FFF8", "hexes", "hex", "wings", ""],
	"cordon:E": ["60FFE1", "FFFFFF", "hexes", "hex", "pillar", ""],
	"cordon:R": ["E0FFFA", "40F6FF", "hexes", "sigil", "nova", ""],
	"passive:cordon": ["70F0DC", "FFFFFF", "hexes", "", "crown", ""],

	# Keel (BETA rework): Tow Cable reels an ally in on a cable, Last Line
	# pulls the team's damage onto Keel, Full Escort hands off a wake.
	"keel:Q": ["29E5B6", "B8A6FF", "cable", "capstan", "kit", ""],
	"keel:W": ["8AFBD3", "BDB4FF", "cable", "bulwark", "kit", ""],
	"keel:E": ["3AE1DB", "F4FFD3", "cable", "anchor", "kit", ""],
	"keel:R": ["58FFD4", "FFCD54", "cable", "fleet", "kit", ""],
	"passive:keel": ["62F1C8", "FFF0A5", "cable", "escort", "kit", ""],

	"kite:Q": ["C2FF6A", "FFD26A", "drones", "", "burst", "swarm"],
	"kite:W": ["AFFF40", "FF4098", "drones", "chevrons", "wings", ""],
	"kite:E": ["E0FF6A", "FFFFFF", "drones", "rings", "ring", ""],
	"kite:R": ["C2FF6A", "FFD26A", "drones", "cracks", "sigil", ""],
	"passive:kite": ["D1FF90", "FFFFFF", "drones", "", "spiral", ""],

	"lumen:Q": ["C0FFD3", "D09AFF", "nanites", "", "burst", "star"],
	"lumen:W": ["C0F6FF", "C0FFC4", "nanites", "sigil", "spiral", ""],
	"lumen:E": ["99FFD7", "FFFFFF", "nanites", "rings", "crown", ""],
	"lumen:R": ["FFFFFF", "D09AFF", "nanites", "sigil", "pillar", ""],
	"passive:lumen": ["D0F4FF", "C0FFC4", "nanites", "", "ring", ""],

	"monolith:Q": ["B35AFF", "CCB0FF", "gravity", "vortex", "implode", ""],
	"monolith:W": ["865AB0", "D8C8FF", "gravity", "hex", "nova", ""],
	# Gravity Hook (rework): space folds in, a ring collapsing onto Monolith.
	# DEV rework: the hook flies as a singularity on a violet tether, and
	# Monolith lunges after it in a deeper violet trail.
	"monolith:E": ["C68AFF", "FFFFFF", "gravity", "spokes", "implode", "singularity"],
	"monolith:E/lunge": ["AD5CFF", "E4D6FF", "gravity", "", "burst", ""],
	"monolith:R": ["9A2AFF", "FF6AE0", "gravity", "spiral", "pillar", ""],
	"passive:monolith": ["966AC0", "CFA0FF", "gravity", "", "crown", ""],
	# Event Horizon (DEV rework): the stacking slow aura and its tier rings.
	"passive:monolith/event_horizon": ["894ACF", "D2BCFF", "gravity", "vortex", "ring", ""],
	# Grav Well's lingering 1.5 s well (DEV rework).
	"monolith:Q/well": ["994BE8", "C4A8FF", "gravity", "vortex", "sigil", ""],
	# Mass Shell's speed slipstream, fading over 2.5 s (DEV rework).
	"monolith:W/speed": ["C18CFF", "EEE6FF", "gravity", "chevrons", "wings", ""],

	"null:Q": ["C14AFF", "FF4ADE", "void", "", "implode", ""],
	"null:W": ["AF2AFF", "FF6AF8", "void", "", "spiral", ""],
	"null:E": ["7E4AA0", "D9A0FF", "void", "chevrons", "burst", ""],
	"null:R": ["FC2AFF", "A52AFF", "void", "vortex", "nova", ""],
	"passive:null": ["D56AFF", "FFFFFF", "void", "", "burst", ""],

	"rime:Q": ["43E4F9", "CABEFF", "frost", "ice_lance", "kit", "spindle"],
	"rime:W": ["86F5EB", "D6C4FF", "frost", "floe", "kit", ""],
	"rime:E": ["B4A0FF", "86FFF4", "frost", "frost_shell", "kit", ""],
	"rime:R": ["AC93FF", "C2FAFF", "frost", "whiteout", "kit", ""],
	"passive:rime": ["76E7F2", "D1FBFF", "frost", "rimebud", "kit", ""],

	"rivet:Q": ["E0D786", "BEFF8C", "steam", "", "ring", ""],
	"rivet:W": ["D0C77D", "FFF7A0", "steam", "cracks", "burst", "spear"],
	"rivet:E": ["F0E890", "BCFF8C", "steam", "chevrons", "wings", ""],
	"rivet:R": ["FFF499", "FFFFFF", "steam", "spokes", "pillar", ""],
	"passive:rivet": ["E8DF8B", "FFFFFF", "steam", "", "crown", ""],

	"salvor:Q": ["ACC040", "70FFD0", "scrap", "", "implode", "orb"],
	"salvor:W": ["A3B060", "B0FFBC", "scrap", "hex", "ring", ""],
	"salvor:E": ["C0FF70", "B3C040", "scrap", "grid", "pillar", ""],
	"salvor:R": ["E1FF40", "70FFD0", "scrap", "vortex", "implode", ""],
	"passive:salvor": ["BDD060", "FFFFFF", "scrap", "", "burst", ""],

	"shear:Q": ["FFFE30", "FFFFFF", "molten", "spokes", "ring", ""],
	"shear:W": ["FDFF60", "FFE320", "molten", "", "spiral", ""],
	"shear:E": ["FEFFA0", "F4F4F4", "molten", "cracks", "wings", "knife"],
	"shear:R": ["FFF420", "FEFFC0", "molten", "chevrons", "burst", "wave"],
	"passive:shear": ["FFFF50", "FFFFFF", "molten", "", "crown", ""],
	# Shear's heals (Molten Edge's cut heal, Cutting Torch Dash's pass heal):
	# a warm yellow drawn back into Shear, with a pale green heal glint.
	"passive:shear/molten_heal": ["FFF65A", "E9FFA0", "molten", "", "ring", ""],
	"shear:E/heal": ["FFFA80", "E2FF90", "molten", "", "nova", ""],
	# Finishing Cut's empowered hit stuns: a molten clamp snapping shut.
	"shear:W/stun": ["FFE930", "FFFFFF", "molten", "", "implode", ""],
	# Breach Surge, the stacking buff each Molten Breach cast gives.
	"shear:R/breach_surge": ["FFE220", "FFF4B0", "molten", "", "crown", ""],

	"vesper:Q": ["FF5AB4", "FFFFFF", "scope", "", "burst", "spear"],
	"vesper:W": ["FF3AA5", "FFE240", "scope", "reticle", "sigil", ""],
	"vesper:E": ["FF8ACD", "CA8AFF", "scope", "chevrons", "ring", ""],
	"vesper:R": ["FF2AA3", "E48CFF", "scope", "", "pillar", "lance"],
	"passive:vesper": ["FF7AC3", "FFFFFF", "scope", "", "crown", ""],

	# Oort: pale ice shards that drift ("icebelt"); her belt's breaks, lends
	# and growth each get their own look.
	"oort:Q": ["A8D8FF", "FFFFFF", "icebelt", "", "burst", "knife"],
	"oort:W": ["C8E8FF", "7FDBE8", "icebelt", "rings", "wings", ""],
	"oort:E": ["90E6F0", "E8F8FF", "icebelt", "dots", "spiral", ""],
	"oort:R": ["E0F4FF", "A8D8FF", "icebelt", "hex", "nova", ""],
	"passive:oort": ["B8E0FF", "FFFFFF", "icebelt", "", "crown", ""],
	"passive:oort/belt_break": ["E8F8FF", "8FF0FF", "icebelt", "cracks", "burst", ""],
	"passive:oort/belt_lend": ["B0DCFF", "FFFFFF", "icebelt", "", "wings", ""],
	"passive:oort/belt_grow": ["D0ECFF", "7FDBE8", "icebelt", "rings", "nova", ""],
	# Gyre: gas-giant cream and rust bands spun outward ("storm").
	"gyre:Q": ["FFDD6B", "CDFF8C", "storm", "waves", "ring", ""],
	"gyre:W": ["E8FF4A", "FFE0B0", "storm", "vortex", "spiral", ""],
	"gyre:E": ["FFE78A", "FFFFFF", "storm", "", "implode", ""],
	"gyre:R": ["E8A12A", "FFDD6B", "storm", "spiral", "pillar", ""],
	"passive:gyre": ["FFE280", "FFFFFF", "storm", "", "ring", ""],
	# Cinder: re-entry red-orange with white-hot accents ("cinders").
	"cinder:Q": ["FFBA3D", "FFEB8A", "cinders", "", "burst", ""],
	"cinder:W": ["FFAB20", "FFF2A0", "cinders", "cracks", "pillar", ""],
	"cinder:E": ["FFC950", "FFF0C0", "cinders", "chevrons", "wings", ""],
	"cinder:R": ["FFA310", "FFDC60", "cinders", "spokes", "nova", ""],
	"passive:cinder": ["FFC248", "FFE0B0", "cinders", "", "spiral", ""],
	# Photon (BETA): pale-gold light on the "prism" motif; mirrors, bounces
	# and a charging laser.
	"photon:Q": ["FFF3A8", "FFFFFF", "prism", "hex", "crown", ""],
	"photon:W": ["FFF56A", "F4F4F4", "prism", "", "ring", ""],
	"photon:E": ["FFF8D0", "FFED4A", "prism", "rings", "wings", ""],
	"photon:R": ["FFF680", "FFFFFF", "prism", "spokes", "pillar", ""],
	"passive:photon": ["FFFAA0", "FFFFFF", "prism", "", "burst", ""],
	# Albedo (BETA): ice-white glare; a flash cone, a mirror plate, a dome.
	"albedo:Q": ["E6F6FF", "FFF8D0", "glare", "", "burst", ""],
	"albedo:W": ["CDEBFF", "FFFFFF", "glare", "hex", "ring", ""],
	"albedo:E": ["B8E2FF", "FFFFFF", "glare", "chevrons", "wings", ""],
	"albedo:R": ["F2FAFF", "A8DCFF", "glare", "rings", "nova", ""],
	"passive:albedo": ["D6F0FF", "FFFFFF", "glare", "", "crown", ""],
	# Mirage (BETA): lilac heat haze with warm sand accents; decoys, an oasis.
	"mirage:Q": ["D9A6FF", "FFE0B0", "haze", "", "ring", ""],
	"mirage:W": ["D190FF", "FFFFFF", "haze", "", "spiral", ""],
	"mirage:E": ["E8C8FF", "FFEFA0", "haze", "dots", "wings", ""],
	"mirage:R": ["C180F0", "FFF2A0", "haze", "sigil", "pillar", ""],
	"passive:mirage": ["E0B8FF", "FFFFFF", "haze", "", "crown", ""],
	"passive:mirage/decoy_feedback": ["D59CFF", "FFE8C0", "haze", "cracks", "burst", ""],

	# Tachyon: amber clockwork, ticks and crosshairs that hang in the air.
	"tachyon:Q": ["FFD540", "FFF0D0", "chrono", "", "burst", ""],
	"tachyon:W": ["FFCB2A", "FFF3A0", "chrono", "reticle", "sigil", ""],
	"tachyon:E": ["FFDE5A", "FFFFFF", "chrono", "chevrons", "wings", "spear"],
	"tachyon:R": ["FFD43D", "FFEFA0", "chrono", "spiral", "spiral", ""],
	"passive:tachyon": ["FFE370", "FFFFFF", "chrono", "", "ring", ""],

	# Quasar: violet jets from a white-hot core.
	"quasar:Q": ["B178FF", "E6E0FF", "jets", "", "burst", ""],
	"quasar:W": ["9F5CFF", "C8F0FF", "jets", "rings", "ring", ""],
	"quasar:E": ["BD8CFF", "FFFFFF", "jets", "vortex", "ring", ""],
	"quasar:R": ["A86BFF", "F0E8FF", "jets", "spokes", "pillar", ""],
	"passive:quasar": ["C296FF", "FFFFFF", "jets", "", "crown", ""],

	# Solstice: sky blue with sun gold by Day, deep moon blue by Night
	# ("/night" recipes), both together in her dual stance ("/dual").
	"solstice:Q": ["947FFF", "FFEC7A", "solar", "", "burst", "star"],
	"solstice:Q/night": ["8D5FFF", "D8E4FF", "solar", "", "spiral", "disc"],
	"solstice:Q/dual": ["B09FFF", "FFE860", "solar", "", "nova", "star"],
	"solstice:W": ["A08FFF", "FFE04A", "solar", "petals", "pillar", ""],
	"solstice:W/night": ["774FE0", "BFD0FF", "solar", "dots", "sigil", ""],
	"solstice:E": ["A8D0FF", "FFF2A0", "solar", "chevrons", "wings", ""],
	"solstice:R": ["947FFF", "FFEC60", "solar", "sigil", "crown", ""],
	"passive:solstice": ["B0D4FF", "FFF5A0", "solar", "", "crown", ""],

	# Summit (DEV): Home climber's warm gold with glacier white and rope red
	# on the "scree" motif (rock chunks and snow). Rockfall's rings, Axe
	# Drop's crack, Bound's chevrons, Peak Drop's beacon reticle; Second
	# Wind's gold shell with a green-white regen mist (AbilityFx summit_*).
	"summit:Q": ["F2D844", "E8F4FF", "scree", "rings", "burst", ""],
	"summit:W": ["FFEC7A", "E8F4FF", "scree", "cracks", "implode", ""],
	"summit:E": ["E8D76A", "FFFFFF", "scree", "chevrons", "wings", ""],
	"summit:R": ["FFE85A", "D9933A", "scree", "reticle", "pillar", ""],
	"passive:summit": ["FFF2A0", "E8F4FF", "scree", "", "crown", ""],
	"passive:summit/second_wind": ["FFEC7A", "C8FFE0", "scree", "hex", "nova", ""],
	# Avalanche talent: Peak Drop's landing leaves a snowy slow field.
	"summit:R/well": ["E0D060", "E8F4FF", "scree", "dots", "sigil", ""],
	# Strafe (DEV): hot gunmetal orange, twin SMGs. The Right gun's tracers
	# are hot orange, the Left gun's pale cyan, so the alternation reads at a
	# glance; "tracers" are short streaks with brass casings dropping out.
	# Umbra: a living eclipse. Black-violet "dusk" haze with molten gold
	# corona light (his own gold, apart from Corona's flame orange).
	"umbra:Q": ["F2D940", "2D2238", "dusk", "", "wings", ""],
	"umbra:W": ["FFEC7A", "201828", "dusk", "", "crown", ""],
	"umbra:E": ["E0C530", "FFF0C0", "dusk", "", "implode", ""],
	"umbra:R": ["FFE857", "18101F", "dusk", "rings", "pillar", ""],
	"passive:umbra": ["D9C341", "403050", "dusk", "", "ring", ""],
	# Kessler: orbital debris. Cyan magnetic glow on bare-titanium "debris".
	"kessler:Q": ["39FAFF", "D8E4EC", "debris", "cracks", "burst", ""],
	"kessler:W": ["2AD0D8", "9FFCFF", "debris", "spiral", "spiral", ""],
	"kessler:E": ["7FFEFF", "FFFFFF", "debris", "", "ring", ""],
	"kessler:R": ["00F8FF", "E6FBFF", "debris", "", "nova", "star"],
	"passive:kessler": ["4FEBF0", "B8C8D2", "debris", "", "crown", ""],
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
	"roche:Q": ["9FD4CF", "E8F0F2", "moonchips", "cracks", "burst", "knife"],
	"roche:W": ["B8E6E1", "FFFFFF", "moonchips", "waves", "wings", ""],
	"roche:E": ["7FC4BC", "E8F0F2", "moonchips", "", "implode", ""],
	"roche:R": ["9FD4CF", "E8F0F2", "moonchips", "vortex", "nova", ""],
	"passive:roche": ["9FD4CF", "E8F0F2", "moonchips", "", "ring", ""],
	"passive:roche/steal": ["E8F0F2", "9FD4CF", "moonchips", "", "spiral", ""],
	"passive:roche/shatter": ["FFFFFF", "9FD4CF", "moonchips", "", "burst", "bolt"],
	"passive:roche/tether": ["7FC4BC", "FFFFFF", "moonchips", "", "sigil", ""],
	# Vela (DEV): pale solar blue with sun-gold seams, on the "sails" motif
	# (foil scraps streaming off on the solar wind). Sail Shot is a long
	# pale lance with gold sparks at each unit it pierces; Solar Sail lights
	# her up gold.
	"vela:Q": ["A6E4FF", "F2DE4E", "sails", "", "burst", "lance"],
	"vela:W": ["BDEBFF", "F2DE4E", "sails", "", "wings", ""],
	"vela:E": ["8FF7FF", "FFFFFF", "sails", "chevrons", "ring", ""],
	"vela:R": ["F2DE4E", "A6E4FF", "sails", "rings", "crown", ""],
	"passive:vela": ["A6E4FF", "E8F8FF", "sails", "", "ring", ""],
	"passive:vela/full_sail": ["F2DE4E", "FFFFFF", "sails", "", "burst", "bolt"],
	"passive:vela/solar_stack": ["FFEF78", "A6E4FF", "sails", "", "spiral", ""],
	# Zerus: deep Shroud violet on the "shroud" dust motif. Shroud Form
	# (Q/W/E) is soft violet haze with lilac light; Condensed Form (CQ/CW/CE)
	# is black glass with hot violet in the cracks. The kit sets zerus_form,
	# and key_for picks the CQ/CW/CE recipe for a Condensed cast.
	"zerus:Q": ["7D3AB8", "C8B0F0", "shroud", "spiral", "burst", ""],
	"zerus:W": ["914AD0", "E0D0FF", "shroud", "dots", "ring", ""],
	"zerus:E": ["612A96", "B89CF0", "shroud", "vortex", "implode", ""],
	"zerus:CQ": ["A650F0", "211230", "shroud", "", "spiral", ""],
	"zerus:CW": ["6D2EA8", "D8C8FF", "shroud", "chevrons", "wings", ""],
	"zerus:CE": ["B25CFF", "180C24", "shroud", "cracks", "nova", ""],
	"zerus:R": ["8338C8", "F0E8FF", "shroud", "sigil", "sigil", ""],
	"passive:zerus": ["8842C8", "D8C8FF", "shroud", "", "ring", ""],
	# Residue motes (1 to 6, glowing from 2, a chime flash at 6), Crystallize's glass shell and
	# shatter, the execute flash, and the two Phase Change bursts.
	"passive:zerus/residue": ["A15AE0", "E8DCFF", "shroud", "dots", "ring", ""],
	"passive:zerus/residue_full": ["B370F0", "FFFFFF", "shroud", "dots", "crown", ""],
	"passive:zerus/crystallize": ["C380FF", "1D1028", "shroud", "cracks", "implode", ""],
	"passive:zerus/execute": ["E0C8FF", "9A2AFF", "shroud", "cracks", "nova", ""],
	"passive:zerus/form_shroud": ["9150D0", "C8B8F0", "shroud", "", "burst", ""],
	"passive:zerus/form_condensed": ["2E1840", "B25CFF", "shroud", "", "implode", ""],

	"item:amplifier_array": ["FF5AE7", "FFF370", "hexes", "sigil", "crown", ""],
	"item:burst_capacitor": ["FFF84A", "FFFFFF", "arcs", "chevrons", "wings", ""],
	"item:grapnel_launcher": ["B0B8C8", "FFE540", "scrap", "", "burst", "claw"],
	"item:hardlight_cocoon": ["FFEF70", "FFFFFF", "hexes", "hex", "nova", ""],
	"item:interceptor_harness": ["4AF1FF", "FFFFFF", "rails", "", "wings", ""],
	"item:ion_lance": ["9C7AFF", "E0F0FF", "arcs", "", "burst", "lance"],
	"item:stasis_projector": ["FFE850", "FFF4D0", "hexes", "sigil", "pillar", ""],
	"item:survey_drone": ["7AFFE4", "FFFFFF", "drones", "reticle", "ring", ""],
	"item:quarantine_field": ["FF5DB8", "FFE0E6", "nanites", "grid", "ring", ""],
	"item:razorwire_plating": ["4FE0A8", "FFB34A", "scrap", "", "burst", ""],
	# Item pool update: actives and passive procs.
	"item:charge_beacon": ["FFF65C", "FFFFFF", "wake", "chevrons", "wings", ""],
	"item:clarity_relay": ["FF8CDF", "E8FFFF", "prism", "rings", "nova", ""],
	"item:mender_pylon": ["7AFFD2", "FF8CDF", "nanites", "petals", "pillar", ""],
	"item:phase_blinker": ["B97BFF", "E0D8FF", "void", "", "implode", ""],
	"item:charged_rounds": ["D7F25A", "8AFEFF", "static", "", "burst", ""],
	"item:grinder_rounds": ["D7F25A", "FFD240", "grit", "", "burst", ""],
	"item:arc_cartridge": ["E36BFF", "8AFEFF", "arcs", "", "burst", ""],
	"item:spin_up_barrel": ["D7F25A", "FFFFFF", "rivets", "", "spiral", ""],
	"item:primer_gauntlet": ["5FF0D8", "FFFFFF", "shards", "", "burst", ""],
	"item:static_primer": ["FFF65C", "C78CFF", "static", "", "nova", ""],
	"item:igniter_cell": ["FFCA3A", "FFED40", "embers", "", "ring", ""],
	"item:thermite_codex": ["FFB310", "FFFAA0", "cinders", "", "burst", ""],
	"item:pyre_matrix": ["FFC22A", "E36BFF", "embers", "", "crown", ""],
	"item:scorch_mantle": ["FFBB20", "FFF2A0", "molten", "rings", "ring", ""],
	"item:leech_furnace": ["4FE0A8", "FF4AB0", "slag", "rings", "ring", ""],
	"item:strider_optics": ["D7F25A", "E8FFFF", "wake", "", "wings", ""],
	"item:ricochet_coilgun": ["D7F25A", "FFF370", "scope", "", "burst", "bolt"],
	"item:lifeline_tracer": ["D7F25A", "FF5DB8", "nanites", "", "crown", ""],
	"item:censer_heal": ["FF8CDF", "FFF4C0", "stars", "", "ring", ""],
	"item:starlight_censer": ["FF8CDF", "FFF5A0", "stars", "", "burst", ""],
	"item:anchor_bond": ["DCE3F2", "FF8CDF", "moorings", "", "ring", ""],
	"item:frostbound_hull": ["9FFCFF", "4FE0A8", "frost", "", "burst", ""],
	"item:gravlock_bulwark": ["4FE0A8", "B0B8C8", "gravity", "", "implode", ""],
	"item:unyielding_core": ["4FE0A8", "FFFFFF", "crystal", "", "crown", ""],
	"item:reactive_ablative": ["4FE0A8", "FFF370", "blast", "spokes", "nova", ""],
	"item:inertia_plating": ["4FE0A8", "C8F0FF", "comet", "", "burst", ""],
	"item:cutthroat_edge": ["B97BFF", "FFFFFF", "nightblade", "", "burst", ""],
	"item:reaper_coil": ["B97BFF", "E1FF8A", "dusk", "", "spiral", ""],
	"item:nightfall_shard": ["A45CFF", "E36BFF", "void", "", "burst", ""],
	"item:bailout_harness": ["B97BFF", "FFF370", "jets", "", "wings", ""],
	"item:dielectric_scope": ["D7F25A", "8AFEFF", "static", "", "ring", ""],
	"item:slipguard_blade": ["B97BFF", "C8F0FF", "haze", "", "ring", ""],
	"item:arcguard_blade": ["B97BFF", "8AFEFF", "arcs", "", "ring", ""],
	"item:ghost_vane": ["B97BFF", "E8ECF4", "haze", "", "wings", ""],

	"spell:barrier_pulse": ["8AF7FF", "FFFFFF", "hexes", "rings", "ring", ""],
	"spell:field_medkit": ["5AFFBF", "FFFFFF", "nanites", "sigil", "crown", ""],
	"spell:jammer": ["E04AFF", "5AFFEA", "arcs", "grid", "burst", ""],
	"spell:jump_drive": ["8B6AFF", "E0E8FF", "rails", "", "implode", ""],
	"spell:relay_transit": ["8E5CC2", "4FEDF7", "gravity", "sigil", "pillar", ""],
	"spell:revive": ["FFF0B0", "8AFAFF", "stars", "sigil", "pillar", ""],
	"spell:salvage_claw": ["FFDD40", "CFFF70", "scrap", "", "burst", "claw"],
	"spell:sprint_jets": ["6AFFFA", "FFFFFF", "wake", "chevrons", "wings", ""],
	"spell:system_purge": ["FFFFFF", "8AFEFF", "nanites", "rings", "nova", ""],
	"spell:thermite_tag": ["FFB310", "FFED40", "embers", "", "burst", ""],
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
	return champ + ":" + k


## Dash trails (abilities/trail_zone.gd) that draw their own look instead
## of the plain "burn" or "frost" strip: effect key -> look.
##   "seam"  a molten fissure torn into the ground (Molten Breach).
const TRAIL_LOOKS := {"shear:R": "seam"}


## How a trail laid by effect `key` looks: its own look from TRAIL_LOOKS,
## else `look` ("burn" or "frost") as the simulation set it.
static func trail_look(key: String, look: String) -> String:
	return TRAIL_LOOKS.get(key, look)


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
