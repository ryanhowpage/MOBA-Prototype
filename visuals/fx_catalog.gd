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
	"perihelion:Q": ["FF7B2E", "FFE08A", "molten", "", "burst", ""],
	"perihelion:W": ["FF5A1A", "FFC04A", "molten", "rings", "nova", ""],
	"perihelion:E": ["FFA05A", "FFF0C8", "molten", "", "spiral", ""],
	"perihelion:R": ["FF8F40", "FFFFFF", "molten", "spokes", "crown", ""],
	"passive:perihelion": ["FF6A2A", "FFD8A0", "molten", "", "ring", ""],
	# Equinox (roadmap): even blue, one blade lit and one dark.
	"equinox:Q": ["5AA8FF", "F4F1E0", "dusk", "", "burst", ""],
	"equinox:W": ["E8F0FF", "2A2F55", "dusk", "", "ring", ""],
	"equinox:E": ["7FBFFF", "1E2A50", "dusk", "", "spiral", ""],
	"equinox:R": ["9FD0FF", "10162E", "dusk", "sigil", "implode", ""],
	"passive:equinox": ["6AB4FF", "F4F1E0", "dusk", "", "crown", ""],
	# Lagrange (BETA): still-point teal with amber buoy lights.
	"lagrange:Q": ["2EC4B5", "FFC24A", "moorings", "vortex", "implode", ""],
	"lagrange:W": ["5FE0D0", "FFE2A0", "moorings", "", "ring", ""],
	"lagrange:E": ["23A89B", "FFB030", "moorings", "", "burst", "spear"],
	"lagrange:R": ["7AF0E2", "FFC24A", "moorings", "rings", "pillar", ""],
	"passive:lagrange": ["2EC4B5", "FFD890", "moorings", "", "crown", ""],
	# Epoch (DEV): clock-face cyan with ivory hands and brass trim
	# ("clockwork"). Her clock, strike, Second Hand, Wind Up dial, Leap
	# Second and Midnight looks are her own (visuals/epoch_fx.gd).
	"epoch:Q": ["4DF2FF", "F4EBD0", "clockwork", "", "spiral", "lance"],
	"epoch:W": ["3FD8F0", "D9B25A", "clockwork", "spokes", "ring", ""],
	"epoch:E": ["8AF6FF", "F4EBD0", "clockwork", "", "burst", ""],
	"epoch:R": ["BFFAFF", "D9B25A", "clockwork", "reticle", "crown", ""],
	"passive:epoch": ["4DF2FF", "D9B25A", "clockwork", "", "crown", ""],
	"passive:epoch/clock": ["6FF4FF", "F4EBD0", "clockwork", "", "ring", ""],
	"passive:epoch/strike": ["E8FDFF", "4DF2FF", "clockwork", "", "nova", ""],
	"klaxon:Q": ["CE343C", "FF4B4B", "steam", "rings", "burst", "wave"],
	"klaxon:W": ["8F1D1D", "FFC04A", "steam", "hex", "ring", ""],
	"klaxon:E": ["BB2832", "FFE7A3", "steam", "cracks", "wings", ""],
	"klaxon:R": ["EE3D38", "FF9A50", "steam", "rings", "pillar", ""],
	"passive:klaxon": ["A5262D", "FF4B4B", "steam", "", "crown", ""],
	# Payload (DEV): ordnance olive with designator red ("designator"):
	# red reticles, ground spots and sky columns.
	"drone_druid:R": ["2F6B2A", "B7E04A", "designator", "reticle", "ring", ""],
	"drone_druid:W": ["2F6B2A", "B7E04A", "designator", "rings", "pillar", ""],
	"drone_druid:E": ["2F6B2A", "B7E04A", "designator", "cracks", "burst", ""],
	"drone_druid:Q": ["2F6B2A", "B7E04A", "designator", "vortex", "crown", ""],
	"drone_druid:R1": ["2F6B2A", "B7E04A", "designator", "rings", "ring", ""],
	"drone_druid:W1": ["2F6B2A", "B7E04A", "designator", "waves", "wings", ""],
	"drone_druid:E1": ["2F6B2A", "B7E04A", "designator", "cracks", "nova", ""],
	"drone_druid:R2": ["2F6B2A", "E1A842", "designator", "dots", "ring", ""],
	"drone_druid:W2": ["2F6B2A", "E1A842", "designator", "rings", "wings", ""],
	"drone_druid:E2": ["2F6B2A", "E1A842", "designator", "reticle", "burst", ""],
	"drone_druid:R3": ["2F6B2A", "BB7444", "designator", "sigil", "pillar", ""],
	"drone_druid:W3": ["2F6B2A", "BB7444", "designator", "rings", "crown", ""],
	"drone_druid:E3": ["2F6B2A", "BB7444", "designator", "dots", "nova", ""],
	"passive:drone_druid": ["2F6B2A", "B7E04A", "designator", "", "spiral", ""],
	"payload:Q": ["A4B86A", "FF3B30", "designator", "reticle", "ring", ""],
	"payload:W": ["8A9A5B", "FF6A50", "designator", "", "pillar", ""],
	"payload:E": ["9AA870", "E8E0C0", "designator", "dots", "burst", ""],
	"payload:R": ["C8D890", "FF3B30", "designator", "rings", "pillar", ""],
	"passive:payload": ["8A9A5B", "FF3B30", "designator", "", "crown", ""],
	"passive:payload/paint": ["B0C078", "FF3B30", "designator", "", "ring", ""],
	"passive:payload/strike": ["E8F0C0", "FF3B30", "designator", "", "nova", ""],
	"torque:Q": ["7A4A12", "FFB000", "steam", "spokes", "burst", ""],
	"torque:W": ["AA660F", "FFBA32", "steam", "hex", "ring", ""],
	"torque:E": ["D78921", "FFDC78", "steam", "cracks", "implode", ""],
	"torque:R": ["FF9D00", "FFE688", "steam", "spokes", "nova", ""],
	"passive:torque": ["AB631C", "FFB000", "steam", "", "spiral", ""],
	# Hawser: dock-navy steel cable with a cyan glow ("cable"):
	# cable sweeps, a grapnel claw, a deck anchor and a full-turn swirl
	# (visuals/hawser_fx.gd draws the bespoke parts).
	"hawser:Q": ["2C8FB8", "5FD3FF", "cable", "", "wings", ""],
	"hawser:W": ["1D5F7A", "9FE8FF", "cable", "", "burst", "claw"],
	"hawser:E": ["24718F", "E6F7FF", "cable", "hex", "ring", ""],
	"hawser:R": ["3AA8D8", "FFFFFF", "cable", "spiral", "spiral", ""],
	"passive:hawser": ["1F6A88", "5FD3FF", "cable", "", "nova", ""],
	# Coupler: olive freight tug, lime-lit steel chain ("chain"):
	# a claw flung on its chain, rail buffers, a drawbar lunge and a runaway
	# train (visuals/coupler_fx.gd draws the enemy links and track marks).
	"coupler:Q": ["7A8F2E", "D6FF5A", "chain", "", "burst", "claw"],
	"coupler:W": ["4D5A2A", "E8FFB0", "chain", "hex", "ring", ""],
	"coupler:E": ["8FA83A", "F2FFD0", "chain", "", "wings", ""],
	"coupler:R": ["B8D84A", "FFFFFF", "chain", "chevrons", "nova", ""],
	"passive:coupler": ["5E7030", "D6FF5A", "chain", "", "burst", ""],
	# Sharkbite (Voyager Test): Corsa repo robot riding his robo-shark Jarvis.
	# Sea-teal and chrome with blood-red Bite Marks ("bite": tooth shards and
	# spray). On foot Q/W/E/R; riding Jarvis CQ/CW/CE/CR.
	"sharkbite:Q": ["2FD6EE", "FF3A4A", "bite", "", "burst", "spear"],
	"sharkbite:W": ["1E8FA8", "BFF6FF", "bite", "waves", "ring", ""],
	"sharkbite:E": ["5FE8FF", "E8FBFF", "bite", "", "wings", ""],
	"sharkbite:R": ["FF3A4A", "2FD6EE", "bite", "chevrons", "crown", "lance"],
	"sharkbite:CQ": ["9FE4F0", "FF3A4A", "bite", "", "implode", ""],
	"sharkbite:CW": ["3FB8D0", "FFFFFF", "bite", "spiral", "nova", ""],
	"sharkbite:CE": ["167A90", "6FE0FF", "bite", "cracks", "pillar", ""],
	"sharkbite:CR": ["FF2436", "F4FEFF", "bite", "sigil", "implode", ""],
	"passive:sharkbite": ["2FD6EE", "FF3A4A", "bite", "waves", "ring", ""],
	# Geyser: ice-moon steam, pale ice-cyan cracks and white
	# steam ("vent"): cracked ground, a vented steam dome, a jet column and
	# three-ring eruptions (visuals/geyser_fx.gd draws the bespoke parts).
	"geyser:Q": ["3E9EC4", "8FE9FF", "vent", "cracks", "implode", ""],
	"geyser:W": ["5FB7D6", "F2FBFF", "vent", "", "nova", ""],
	"geyser:E": ["2E86AD", "D8F6FF", "vent", "", "pillar", ""],
	"geyser:R": ["1F79A3", "B8F2FF", "vent", "cracks", "crown", ""],
	"passive:geyser": ["3592B8", "8FE9FF", "vent", "cracks", "burst", ""],
	# Sapper (Voyager Test): burnt orange and soot, blinking charges ("blast"):
	# hammer slams, cone blasts and the big demolition charge
	# (visuals/sapper_fx.gd draws the bespoke parts).
	"sapper:Q": ["E2622A", "FFB070", "blast", "cracks", "burst", ""],
	"sapper:W": ["C8501E", "FFD0A0", "blast", "", "pillar", ""],
	"sapper:E": ["A84A1C", "FFE2B0", "blast", "hex", "wings", ""],
	"sapper:R": ["FF7A2F", "FFF0D0", "blast", "reticle", "nova", ""],
	"passive:sapper": ["B5541E", "FF7A2F", "blast", "", "implode", ""],
	# Gemini (Voyager Test): the Near pilot's gold and the Far pilot's blue
	# ("stars"): bolts, slashes, a swap and a twin link (visuals/gemini_fx.gd).
	"gemini:Q": ["5C8CFF", "FFD25A", "stars", "", "burst", "bolt"],
	"gemini:W": ["4A72D8", "FFE59A", "stars", "chevrons", "wings", ""],
	"gemini:E": ["FFC93A", "8FB0FF", "stars", "", "spiral", ""],
	"gemini:R": ["2B4FA8", "FFD25A", "stars", "sigil", "nova", ""],
	"passive:gemini": ["FFD25A", "5C8CFF", "stars", "", "ring", ""],
	# Airlock (Voyager Test): slate and frost, venting air and a sealed door
	# ("frost") (visuals/airlock_fx.gd draws the vents and the Outer Door).
	"airlock:Q": ["9FD8F5", "E8FAFF", "frost", "", "wings", ""],
	"airlock:W": ["BFE9FF", "FFFFFF", "frost", "rings", "nova", ""],
	"airlock:E": ["6FA8C8", "DFF6FF", "frost", "waves", "implode", ""],
	"airlock:R": ["3A4F63", "BFE9FF", "frost", "hex", "pillar", ""],
	"passive:airlock": ["7FB8D8", "BFE9FF", "frost", "", "ring", ""],
	# Launchpad (Voyager Test): safety yellow and rocket fire ("jets"): flame
	# trenches, launch columns and landing craters (visuals/launchpad_fx.gd).
	"launchpad:Q": ["FF8A1E", "FFD04D", "jets", "waves", "burst", ""],
	"launchpad:W": ["FFD04D", "FFF2C0", "jets", "rings", "ring", ""],
	"launchpad:E": ["E07A10", "FFE080", "jets", "cracks", "pillar", ""],
	"launchpad:R": ["FFB02E", "FFFFFF", "jets", "chevrons", "crown", ""],
	"passive:launchpad": ["C88418", "FFD04D", "jets", "", "nova", ""],
	# Flyby (Voyager Test): indigo and pale violet orbits ("orbits"): slingshot
	# rings, a loop and a kick with a comet trail (visuals/flyby_fx.gd).
	"flyby:Q": ["8C86FF", "E0DEFF", "orbits", "", "wings", ""],
	"flyby:W": ["A9A4FF", "FFFFFF", "orbits", "spiral", "ring", ""],
	"flyby:E": ["6A64E0", "CFCBFF", "orbits", "", "implode", ""],
	"flyby:R": ["3D3A8F", "C8C4FF", "orbits", "vortex", "crown", ""],
	"passive:flyby": ["7A74F0", "A9A4FF", "orbits", "", "spiral", ""],
	# Drogue (DEV): heat-shield charcoal with re-entry embers ("reentry").
	"drogue:Q": ["5A6474", "FF8A3D", "reentry", "cracks", "burst", "spear"],
	"drogue:W": ["8892A4", "FFD0A0", "reentry", "", "implode", ""],
	"drogue:E": ["6E7888", "FFFFFF", "reentry", "", "wings", ""],
	"drogue:R": ["4A5260", "FF8A3D", "reentry", "sigil", "nova", ""],
	"passive:drogue": ["5A6474", "FFB070", "reentry", "", "ring", ""],
	# Stowaway (DEV): cargo-hold magenta with crate splinters ("cargo"):
	# hook-knife crescents, hatch slams and bursting crates.
	"stowaway:Q": ["E07BFF", "FFD6FF", "cargo", "", "burst", ""],
	"stowaway:W": ["8A5A9C", "E07BFF", "cargo", "", "implode", ""],
	"stowaway:E": ["C45BE6", "FFFFFF", "cargo", "", "wings", ""],
	"stowaway:R": ["B040D8", "FFB8FF", "cargo", "reticle", "nova", ""],
	"passive:stowaway": ["9A4AB8", "F0A8FF", "cargo", "", "ring", ""],
	# Parsec (roadmap): jump-drive violet, thruster steam.
	"parsec:Q": ["9A7BFF", "D8CCFF", "steam", "", "burst", ""],
	"parsec:W": ["7E5CF0", "FFD27A", "steam", "hex", "ring", ""],
	"parsec:E": ["B8A2FF", "FFFFFF", "steam", "", "spiral", ""],
	"parsec:R": ["C9B8FF", "7E5CF0", "steam", "reticle", "nova", ""],
	"passive:parsec": ["8A6CF8", "E8E0FF", "steam", "", "wings", ""],
	"passive:parsec/dash_guard": ["A88CFF", "FFFFFF", "steam", "", "burst", ""],
	# Bivouac (Home): cream canvas and setting foam with safety-orange seal
	# tape ("foam"); the dome, patch and bounce draw on visuals/bivouac_fx.gd.
	"bivouac:Q": ["FFE4A8", "FF8A3D", "foam", "dots", "burst", "wave"],
	"bivouac:W": ["FFD98F", "FF8A3D", "foam", "hex", "ring", ""],
	"bivouac:E": ["F2D49A", "FFF8E8", "foam", "rings", "implode", ""],
	"bivouac:R": ["FFE7A0", "FF8A3D", "foam", "hex", "nova", ""],
	"passive:bivouac": ["FFF1CC", "FF8A3D", "foam", "", "ring", ""],
	"passive:bivouac/ripple": ["FFF4D8", "FFB070", "foam", "", "burst", ""],
	"passive:bivouac/off": ["E8D6A8", "8A7A64", "foam", "", "implode", ""],
	"astronaut:Q": ["FFD27A", "FFFFFF", "stars", "", "ring", "claw"],
	"astronaut:W": ["9FE8FF", "FFE6A8", "stars", "rings", "wings", ""],
	"astronaut:E": ["FFC04A", "B8F0FF", "stars", "", "burst", "orb"],
	"astronaut:R": ["E8F4FF", "FFD27A", "stars", "chevrons", "nova", ""],
	"passive:astronaut": ["F2F6FF", "FFD27A", "stars", "", "crown", ""],
	# Nebula-Touched update: violet nebula accents over each champion's light.
	"wane:Q": ["8A6BFF", "E8ECF4", "dusk", "", "spiral", "star"],
	"wane:W": ["4A2FB0", "8A6BFF", "dusk", "vortex", "sigil", ""],
	"wane:E": ["B39CFF", "4FC3F7", "dusk", "dots", "wings", ""],
	"wane:R": ["2A1A70", "B39CFF", "dusk", "spiral", "nova", ""],
	"passive:wane": ["6A4FD8", "E8ECF4", "dusk", "", "crown", ""],
	# Lodestar: warm gold starlight on the "stars" motif.
	"lodestar:Q": ["FFE38A", "FFFFFF", "stars", "", "ring", "lance"],
	"lodestar:W": ["FFD25A", "FFF4C8", "stars", "", "wings", ""],
	"lodestar:E": ["FFF0B8", "9FE8FF", "stars", "hex", "crown", ""],
	"lodestar:R": ["FFC93C", "FFFFFF", "stars", "spokes", "pillar", ""],
	"passive:lodestar": ["FFE9A0", "FFFFFF", "stars", "", "ring", ""],
	# Corvid: black drones with red eyes ("drones").
	"corvid:Q": ["3A3F52", "FF4A5A", "drones", "", "burst", "swarm"],
	"corvid:W": ["1E2230", "8A90B8", "drones", "", "implode", ""],
	"corvid:E": ["FF4A5A", "2A2E3C", "drones", "", "spiral", ""],
	"corvid:R": ["C21E3A", "3A3F52", "drones", "reticle", "nova", ""],
	"passive:corvid": ["5A5F78", "FF4A5A", "drones", "", "crown", ""],
	# Flock Mark pop (BETA): the drones burst red and fold back as a shield.
	"passive:corvid/flock_pop": ["FF2A44", "8A90B8", "drones", "", "burst", ""],
	# Sable: night-watch blue blades and star specks ("nightblade").
	"sable:Q": ["6F8DFF", "E8F0FF", "nightblade", "", "burst", ""],
	"sable:W": ["A9BCFF", "6F8DFF", "nightblade", "", "ring", "knife"],
	"sable:E": ["3A4FA8", "A9BCFF", "nightblade", "", "implode", ""],
	"sable:R": ["2B3A8C", "D8E2FF", "nightblade", "reticle", "nova", ""],
	"passive:sable": ["8FA6FF", "E8F0FF", "nightblade", "", "crown", ""],
	"passive:sable/marks": ["6F8DFF", "FFFFFF", "nightblade", "", "ring", ""],
	"passive:sable/detonate": ["DDE6FF", "4A63E0", "nightblade", "", "burst", ""],
	# Ferrite: rust and iron filings, with a hot red pole ("filings").
	"ferrite:Q": ["C98A5A", "FFB070", "filings", "", "burst", "orb"],
	"ferrite:W": ["E0A070", "FF5A3A", "filings", "rings", "wings", ""],
	"ferrite:E": ["B0703F", "FFD0A0", "filings", "chevrons", "spiral", ""],
	"ferrite:R": ["8C4A2A", "FFB070", "filings", "cracks", "nova", ""],
	"passive:ferrite": ["D49A6A", "5FA8FF", "filings", "", "ring", ""],
	"passive:ferrite/magnetized": ["E07A3A", "FFD0A0", "filings", "", "implode", ""],
	"passive:ferrite/repel": ["FF5A3A", "E07A3A", "filings", "", "burst", ""],
	# Redshift: red-shifted pink streaks ("doppler").
	"redshift:Q": ["FF5A7A", "FFD0DA", "doppler", "", "burst", ""],
	"redshift:W": ["FF8AA0", "FFE0E8", "doppler", "", "wings", ""],
	"redshift:E": ["D03A5A", "FF8AA0", "doppler", "", "implode", ""],
	"redshift:R": ["B01E44", "FFB0C0", "doppler", "reticle", "pillar", ""],
	"passive:redshift": ["FF6A88", "FFFFFF", "doppler", "", "spiral", ""],
	"passive:redshift/afterimage": ["FF4A6A", "FFC0CC", "doppler", "", "ring", ""],
	"passive:redshift/image_pop": ["FFC0CC", "FF4A6A", "doppler", "", "burst", ""],
	"passive:redshift/image_swap": ["FF2A55", "FFE0E8", "doppler", "", "implode", ""],
	# Drydock: yard-yellow sparks and welding light ("rivets").
	"drydock:Q": ["FFC83A", "FF8A20", "rivets", "", "burst", "bolt"],
	"drydock:W": ["FFD84A", "5FC8FF", "rivets", "grid", "pillar", ""],
	"drydock:E": ["FFB020", "FFFFFF", "rivets", "chevrons", "implode", ""],
	"drydock:R": ["FFE070", "5FFFB0", "rivets", "hex", "nova", ""],
	"passive:drydock": ["FFD060", "5FFFB0", "rivets", "", "ring", ""],
	"truss:Q": ["4CFF9A", "FFB000", "arcs", "grid", "pillar", "bolt"],
	"truss:W": ["3EE08A", "FFB000", "panels", "chevrons", "burst", ""],
	"truss:E": ["5CFFB0", "FFC040", "static", "dots", "implode", ""],
	"truss:R": ["44F090", "FFB000", "field", "hex", "crown", ""],
	"passive:truss": ["60E8A0", "FFB000", "scrap", "", "ring", ""],
	# Comet: glacier blue and white ice streaming off a comet ("comet").
	"comet:Q": ["9FE3FF", "FFFFFF", "comet", "", "burst", "spear"],
	"comet:W": ["C8F2FF", "7FD8FF", "comet", "cracks", "crown", ""],
	"comet:E": ["7FD8FF", "E8FBFF", "comet", "spiral", "spiral", ""],
	"comet:R": ["5CC8FF", "FFFFFF", "comet", "chevrons", "wings", ""],
	"passive:comet": ["B8EEFF", "FFFFFF", "comet", "", "ring", ""],
	# Magnetar: collapsed-star orange on bending field lines ("field").
	"magnetar:Q": ["FF8A4D", "FFE0C8", "field", "", "ring", "bolt"],
	"magnetar:W": ["FF6A2A", "FFD0A0", "field", "rings", "nova", ""],
	"magnetar:E": ["FFA060", "FFFFFF", "field", "vortex", "implode", ""],
	"magnetar:R": ["FF5A1E", "FFE8D0", "field", "spiral", "pillar", ""],
	"passive:magnetar": ["FFB080", "FFFFFF", "field", "", "crown", ""],
	# Meridian: pale survey blue, map crosses and grid lines ("survey").
	"meridian:Q": ["B4CCFF", "FFFFFF", "survey", "", "wings", ""],
	"meridian:W": ["9AB6FF", "E8EEFF", "survey", "reticle", "sigil", ""],
	"meridian:E": ["C8D8FF", "7A9CFF", "survey", "grid", "burst", ""],
	"meridian:R": ["8CA8FF", "FFFFFF", "survey", "waves", "pillar", ""],
	"passive:meridian": ["D0DCFF", "FFFFFF", "survey", "", "ring", ""],
	"passive:meridian/route_toll": ["A8C0FF", "F0F4FF", "survey", "grid", "burst", ""],
	# Ansible: violet comms light on the "entangle" motif.
	"ansible:Q": ["B58CFF", "FFFFFF", "entangle", "", "ring", "orb"],
	"ansible:W": ["C6A6FF", "8AE8FF", "entangle", "hex", "wings", ""],
	"ansible:E": ["9D6BFF", "E8D8FF", "entangle", "chevrons", "implode", ""],
	"ansible:R": ["8A55FF", "FFB8F4", "entangle", "spiral", "pillar", ""],
	"passive:ansible": ["C9A8FF", "FFFFFF", "entangle", "", "crown", ""],
	# Cadence: sky-blue signal light on the "carrier" motif.
	"cadence:Q": ["8FD6FF", "B0FFD8", "carrier", "", "burst", "disc"],
	"cadence:W": ["A8E4FF", "FFFFFF", "carrier", "waves", "ring", ""],
	"cadence:E": ["6CC4FF", "D8C8FF", "carrier", "", "spiral", "front"],
	"cadence:R": ["7FE3FF", "FFFFFF", "carrier", "rings", "nova", ""],
	"passive:cadence": ["7FE3FF", "E8F8FF", "carrier", "", "crown", ""],
	# Orrery: periwinkle planets and brass on the "orbits" motif.
	"orrery:Q": ["9AB0FF", "FFD08A", "orbits", "", "ring", ""],
	"orrery:W": ["7F98FF", "FFFFFF", "orbits", "reticle", "burst", ""],
	"orrery:E": ["B4C2FF", "D9B36A", "orbits", "spiral", "spiral", ""],
	"orrery:R": ["8AA0FF", "FFC870", "orbits", "rings", "crown", ""],
	"passive:orrery": ["A8B8FF", "FFD08A", "orbits", "", "ring", ""],
	# Goobler and the Pickler: stellar colors on a shared "debris" motif.
	"goobler:Q": ["FFF6E0", "FFB347", "debris", "", "burst", "star"],
	"goobler:W": ["FFC93C", "FF8A1E", "debris", "spokes", "crown", ""],
	"goobler:E": ["5FC8FF", "D8F4FF", "debris", "hex", "implode", ""],
	"goobler:R": ["C8261E", "FF7A3A", "debris", "waves", "nova", ""],
	"passive:goobler": ["FFE9A8", "FF6A3A", "debris", "", "spiral", ""],
	# Capcom: mission-control gold with comm chevrons ("signal").
	"capcom:Q": ["FFD86A", "FFFFFF", "signal", "reticle", "pillar", ""],
	"capcom:W": ["FFE9A0", "8AE8FF", "signal", "", "burst", "wave"],
	"capcom:E": ["FFF2C0", "8AFFC8", "signal", "rings", "ring", ""],
	"capcom:R": ["FFCC4A", "FFFFFF", "signal", "grid", "nova", ""],
	"passive:capcom": ["FFE48F", "FFFFFF", "signal", "", "crown", ""],
	# Accretor: copper hull fragments drawn inward ("accrete").
	"accretor:Q": ["E0955A", "FFD0A0", "accrete", "vortex", "implode", ""],
	"accretor:W": ["C07848", "FFC890", "accrete", "hex", "pillar", ""],
	"accretor:E": ["F0A868", "FFFFFF", "accrete", "chevrons", "burst", ""],
	"accretor:R": ["D06A30", "FFB070", "accrete", "spokes", "spiral", ""],
	"passive:accretor": ["E8A070", "FFFFFF", "accrete", "", "ring", ""],
	# Accrete: debris knocked loose, and debris locking on as plating.
	"passive:accretor/accrete_drop": ["B87048", "FFE0C0", "accrete", "", "burst", ""],
	"passive:accretor/accrete": ["FFB880", "FFFFFF", "accrete", "", "crown", ""],
	# Q.U.I.N.N.: sand-gold planetary dust kicked up by treads ("dust").
	"rover:Q": ["E8C070", "FFFFFF", "dust", "", "burst", ""],
	"rover:W": ["C8A870", "FFE0A0", "dust", "dots", "ring", ""],
	"rover:E": ["F0D090", "8AD0FF", "dust", "", "implode", "claw"],
	"rover:R": ["D8A848", "FFF0C0", "dust", "cracks", "pillar", ""],
	"passive:rover": ["E0C080", "FFFFFF", "dust", "", "crown", ""],

	"vigil:Q": ["6A4FB8", "4FC3F7", "crystal", "chevrons", "pillar", ""],
	"vigil:W": ["B39CFF", "FFFFFF", "crystal", "cracks", "ring", ""],
	"vigil:E": ["9A7FE8", "4FC3F7", "crystal", "", "burst", "lance"],
	"vigil:R": ["C9A6FF", "6A4FB8", "crystal", "cracks", "nova", ""],
	"passive:vigil": ["8F7AE0", "E8ECF4", "crystal", "", "crown", ""],
	# Fixation (BETA spellblade): the charge creeps up the glass arm, the
	# charged hit shatters white-violet on the target.
	"passive:vigil/spellblade": ["B39CFF", "E8ECF4", "crystal", "", "spiral", ""],
	"passive:vigil/spellblade_hit": ["E8ECF4", "9A7FE8", "crystal", "cracks", "burst", ""],

	"hush:Q": ["4FC3F7", "B39CFF", "static", "", "burst", "bolt"],
	"hush:W": ["7AE0FF", "B39CFF", "static", "waves", "nova", ""],
	"hush:W_mark": ["66D0FF", "B39CFF", "static", "", "ring", ""],
	"hush:E_hit": ["B39CFF", "4FC3F7", "static", "", "burst", ""],
	"hush:E": ["B39CFF", "4FC3F7", "static", "", "spiral", ""],
	"hush:R": ["5B3FD0", "7AE0FF", "static", "reticle", "implode", ""],
	"passive:hush": ["66D0FF", "D8C8FF", "static", "", "crown", ""],

	"spall:Q": ["FFA94D", "B39CFF", "grit", "", "burst", "spear"],
	"spall:W": ["FFC27A", "FFFFFF", "grit", "", "ring", ""],
	"spall:E": ["FF8A2A", "FFD9A0", "grit", "chevrons", "spiral", ""],
	"spall:R": ["9A7FE8", "FFA94D", "grit", "cracks", "nova", ""],
	"passive:spall": ["E09A50", "C9A6FF", "grit", "", "crown", ""],

	"crucible:Q": ["FF9A3C", "FFE0A0", "slag", "rings", "ring", ""],
	"crucible:W": ["FFC070", "B39CFF", "slag", "hex", "wings", ""],
	"crucible:E": ["FF7A2A", "B39CFF", "slag", "", "burst", "disc"],
	"crucible:R": ["B39CFF", "FF9A3C", "slag", "sigil", "pillar", ""],
	"passive:crucible": ["FFB060", "E8ECF4", "slag", "", "crown", ""],

	"ballast:Q": ["D9953A", "FFCC7A", "rivets", "cracks", "ring", ""],
	"ballast:W": ["B87E33", "FFE0A0", "rivets", "hex", "pillar", ""],
	"ballast:E": ["8A612B", "E0AA60", "rivets", "grid", "sigil", ""],
	"ballast:R": ["FFAA3C", "FFF5C0", "rivets", "spokes", "nova", ""],
	"passive:ballast": ["C08940", "FFE7A0", "rivets", "cracks", "crown", ""],

	"bloom:Q": ["7CF2AD", "FFB3BC", "petals", "petals", "spiral", ""],
	"bloom:W": ["60E35A", "7CF2C7", "petals", "dots", "sigil", ""],
	"bloom:E": ["6C9C4A", "9AF29F", "petals", "hex", "wings", ""],
	"bloom:R": ["4CFF9F", "FF9AAF", "petals", "petals", "nova", ""],
	"passive:bloom": ["8CFFBF", "FFFFFF", "petals", "", "crown", ""],
	# Pollinate (heal_near_target): a pollen-gold bloom over Bloom's green.
	"passive:bloom/heal_near_target": ["9CFF8A", "FFE08A", "petals", "petals", "crown", ""],

	"breach:Q": ["FF412A", "FFD1B0", "blast", "cracks", "burst", ""],
	"breach:W": ["FF7855", "FFFFFF", "blast", "rings", "ring", ""],
	"breach:E": ["FF5E44", "FFBBA0", "blast", "hex", "pillar", ""],
	"breach:R": ["FF2720", "FF8D60", "blast", "cracks", "nova", ""],
	"passive:breach": ["FF8A70", "FFFFFF", "blast", "", "wings", ""],

	"bulkhead:Q": ["8FB4D9", "FFC940", "panels", "grid", "ring", ""],
	"bulkhead:W": ["6FA8DC", "FFE08A", "panels", "hex", "wings", ""],
	"bulkhead:E": ["FFC940", "8FB4D9", "panels", "chevrons", "sigil", ""],
	"bulkhead:R": ["FF5E3A", "FFC940", "panels", "sigil", "pillar", ""],
	"passive:bulkhead": ["A8C8E8", "FFFFFF", "panels", "", "crown", ""],

	"chorus:Q": ["7AB8FF", "B7A0FF", "notes", "waves", "wings", ""],
	"chorus:W": ["AFA0FF", "FFFFFF", "notes", "waves", "spiral", ""],
	"chorus:E": ["A070FF", "7AFFFC", "notes", "", "burst", "wave"],
	"chorus:R": ["CE8AFF", "7AFFFC", "notes", "waves", "nova", ""],
	"passive:chorus": ["8AA5FF", "E8D0FF", "notes", "", "crown", ""],
	# Harmonics' two chords (BETA): Resonance is a cool blue consonant ring,
	# Dissonance a sour pink spike (the pink of the "dissonant" status ring).
	"passive:chorus/shield_allies": ["7AC8FF", "E8F4FF", "notes", "hex", "ring", ""],
	"passive:chorus/damage_enemies": ["FF73B3", "B7A0FF", "notes", "cracks", "burst", ""],

	"coil:Q": ["FF3AA8", "5AA0FF", "magnet", "spiral", "spiral", ""],
	"coil:W": ["5A8CFF", "FF3AA8", "magnet", "cracks", "pillar", ""],
	## Charged Fist also uses this magnetic motif for its dash trail.
	"coil:E": ["FF6AD8", "9AE0FF", "magnet", "", "spiral", ""],
	"coil:R": ["FF2A9A", "5AA0FF", "magnet", "vortex", "implode", ""],
	"passive:coil": ["E07AF0", "8AB8FF", "magnet", "", "crown", ""],
	# Polarity at 5 charges: a white-hot discharge arcing through the crowd.
	"passive:coil/chain_shock": ["FF8AF0", "E8F4FF", "magnet", "cracks", "burst", ""],

	"corona:Q": ["FFB920", "FF6900", "stars", "spokes", "sigil", ""],
	"corona:W": ["FFCE40", "FF7920", "stars", "rings", "pillar", ""],
	"corona:E": ["FFDC70", "FFFFFF", "stars", "hex", "nova", ""],
	"corona:R": ["FFEBA0", "FF5910", "stars", "spiral", "nova", ""],
	"passive:corona": ["FFCE60", "FFFFFF", "stars", "", "burst", ""],

	"beepis:Q": ["5ACFFF", "FFFFFF", "rails", "", "burst", "spear"],
	"beepis:W": ["3AB8FF", "FFF16A", "rails", "", "wings", ""],
	"beepis:E": ["7ADDFF", "FFF16A", "rails", "", "spiral", ""],
	"beepis:R": ["A0E9FF", "3A6AFF", "rails", "", "pillar", "lance"],
	"passive:beepis": ["6AD6FF", "FFFFFF", "rails", "", "crown", ""],
	"passive:beepis/double_shot": ["6AD6FF", "FFF16A", "rails", "", "spiral", ""],
	"passive:beepis/double_shot_fire": ["E8FAFF", "6AD6FF", "rails", "", "burst", "spear"],

	"flashpoint:Q": ["FF7D2E", "FFD85C", "embers", "rings", "pillar", ""],
	"flashpoint:W": ["FF913A", "FFF3A0", "embers", "", "burst", "orb"],
	"flashpoint:E": ["FF6C20", "FFC460", "embers", "hex", "nova", ""],
	"flashpoint:R": ["FF5410", "FFD85C", "embers", "cracks", "sigil", ""],
	"passive:flashpoint": ["FF8B40", "FFE3A0", "embers", "", "burst", ""],

	"glass:Q": ["FFE0FA", "FFB77A", "shards", "", "burst", "knife"],
	"glass:W": ["FFB0F5", "FFFFFF", "shards", "", "wings", ""],
	"glass:E": ["FFA6A6", "E0F0FF", "shards", "cracks", "ring", ""],
	"glass:R": ["FFFFFF", "D48AFF", "shards", "", "nova", "swarm"],
	"passive:glass": ["FFB0CD", "FFFFFF", "shards", "", "crown", ""],

	"regolith:Q": ["C0A486", "FFB873", "debris", "cracks", "burst", ""],
	"regolith:W": ["A08970", "FFBD73", "debris", "rings", "ring", ""],
	"regolith:E": ["D0B292", "FFD380", "debris", "hex", "pillar", ""],
	"regolith:R": ["FFD4B2", "FFD390", "debris", "spiral", "nova", ""],
	"passive:regolith": ["E0BF9D", "FFFFFF", "debris", "", "crown", ""],

	"ion:Q": ["6A96FF", "FFFFFF", "arcs", "", "burst", "bolt"],
	"ion:W": ["4A6BFF", "B0D5FF", "arcs", "cracks", "sigil", ""],
	"ion:E": ["8FB0FF", "FFFFFF", "arcs", "spokes", "wings", ""],
	"ion:R": ["756AFF", "6AA4FF", "arcs", "waves", "pillar", "front"],
	"passive:ion": ["B0C7FF", "F1FF9A", "arcs", "", "burst", ""],

	"cordon:Q": ["40F0CD", "FFFFFF", "hexes", "", "burst", "disc"],
	"cordon:W": ["40FFFA", "D0FFF8", "hexes", "hex", "wings", ""],
	"cordon:E": ["60FFD7", "FFFFFF", "hexes", "hex", "pillar", ""],
	"cordon:R": ["A0FFED", "40C9FF", "hexes", "sigil", "nova", ""],
	"passive:cordon": ["70F0DA", "FFFFFF", "hexes", "", "crown", ""],

	# Keel (BETA rework): Tow Cable reels an ally in on a cable, Last Line
	# pulls the team's damage onto Keel, Full Escort hands off a wake.
	"keel:Q": ["3AD0CB", "E0FFFA", "wake", "", "implode", "claw"],
	"keel:W": ["4AB5D0", "E0FFFA", "wake", "hex", "ring", ""],
	"keel:E": ["2A95B0", "8AF5FF", "wake", "rings", "pillar", ""],
	"keel:R": ["60F0EB", "FFFFFF", "wake", "hex", "pillar", ""],
	"passive:keel": ["50C5D0", "E0FFFA", "wake", "chevrons", "wings", ""],

	"kite:Q": ["83FF6A", "FF9C6A", "drones", "", "burst", "swarm"],
	"kite:W": ["5DFF40", "FF4540", "drones", "chevrons", "wings", ""],
	"kite:E": ["C9FF6A", "FFFFFF", "drones", "rings", "ring", ""],
	"kite:R": ["83FF6A", "FF9C6A", "drones", "dots", "sigil", ""],
	"passive:kite": ["A1FF90", "FFFFFF", "drones", "", "spiral", ""],

	"lumen:Q": ["C0FFD3", "C19AFF", "nanites", "", "burst", "star"],
	"lumen:W": ["C0F6FF", "C0FFC4", "nanites", "sigil", "spiral", ""],
	"lumen:E": ["99FFB6", "FFFFFF", "nanites", "rings", "crown", ""],
	"lumen:R": ["FFFFFF", "C19AFF", "nanites", "sigil", "pillar", ""],
	"passive:lumen": ["D0F4FF", "C0FFC4", "nanites", "", "ring", ""],

	"monolith:Q": ["9D5AFF", "CCB0FF", "gravity", "vortex", "implode", ""],
	"monolith:W": ["785AB0", "D8C8FF", "gravity", "hex", "nova", ""],
	# Gravity Hook (rework): space folds in, a ring collapsing onto Monolith.
	# DEV rework: the hook flies as a singularity on a violet tether, and
	# Monolith lunges after it in a deeper violet trail.
	"monolith:E": ["B38AFF", "FFFFFF", "gravity", "spokes", "implode", "singularity"],
	"monolith:E/lunge": ["8E5CFF", "E4D6FF", "gravity", "", "burst", ""],
	"monolith:R": ["792AFF", "FF6AC9", "gravity", "spiral", "pillar", ""],
	"passive:monolith": ["886AC0", "BEA0FF", "gravity", "", "crown", ""],
	# Event Horizon (DEV rework): the stacking slow aura and its tier rings.
	"passive:monolith/event_horizon": ["6C4ACF", "D2BCFF", "gravity", "vortex", "ring", ""],
	# Grav Well's lingering 1.5 s well (DEV rework).
	"monolith:Q/well": ["7B4BE8", "C4A8FF", "gravity", "vortex", "sigil", ""],
	# Mass Shell's speed slipstream, fading over 2.5 s (DEV rework).
	"monolith:W/speed": ["A58CFF", "EEE6FF", "gravity", "chevrons", "wings", ""],

	"null:Q": ["C14AFF", "FF4AC7", "void", "", "implode", ""],
	"null:W": ["AA2AFF", "FF6AF8", "void", "", "spiral", ""],
	"null:E": ["7A4AA0", "D4A0FF", "void", "chevrons", "burst", ""],
	"null:R": ["FC2AFF", "942AFF", "void", "vortex", "nova", ""],
	"passive:null": ["D56AFF", "FFFFFF", "void", "", "burst", ""],

	"rime:Q": ["8ACEFF", "FFFFFF", "frost", "", "burst", "lance"],
	"rime:W": ["6AB5FF", "D0F4FF", "frost", "cracks", "sigil", ""],
	"rime:E": ["B0DDFF", "FFFFFF", "frost", "hex", "nova", ""],
	"rime:R": ["4A9CFF", "E0FAFF", "frost", "spokes", "pillar", ""],
	"passive:rime": ["A0D5FF", "FFFFFF", "frost", "", "burst", ""],

	"rivet:Q": ["E0CA86", "FFFFFF", "steam", "", "spiral", ""],
	"rivet:W": ["D0BA7D", "FFE9A0", "steam", "cracks", "burst", ""],
	"rivet:E": ["F0DB90", "FFFFFF", "steam", "chevrons", "wings", ""],
	"rivet:R": ["FFE399", "FFFFFF", "steam", "spokes", "pillar", ""],
	"passive:rivet": ["E8D18B", "FFFFFF", "steam", "", "crown", ""],

	"salvor:Q": ["A0C040", "70FFAC", "scrap", "", "implode", "claw"],
	"salvor:W": ["9BB060", "B0FFBC", "scrap", "hex", "ring", ""],
	"salvor:E": ["7FFF70", "AFC040", "scrap", "grid", "pillar", ""],
	"salvor:R": ["CEFF40", "70FFAC", "scrap", "vortex", "implode", ""],
	"passive:salvor": ["B1D060", "FFFFFF", "scrap", "", "burst", ""],

	"shear:Q": ["FFF130", "FFFFFF", "molten", "spokes", "ring", ""],
	"shear:W": ["FFFA60", "FFBA20", "molten", "", "spiral", ""],
	"shear:E": ["FFFCA0", "FFDA20", "molten", "", "wings", ""],
	"shear:R": ["FFDD20", "FEFFC0", "molten", "chevrons", "burst", "wave"],
	"passive:shear": ["FFF650", "FFFFFF", "molten", "", "crown", ""],
	# Shear's heals (Molten Edge's cut heal, Cutting Torch Dash's pass heal):
	# a warm yellow drawn back into Shear, with a pale green heal glint.
	"passive:shear/molten_heal": ["FFE45A", "D8FFA0", "molten", "", "ring", ""],
	"shear:E/heal": ["FFEE80", "C8FF90", "molten", "", "nova", ""],
	# Finishing Cut's empowered hit stuns: a molten clamp snapping shut.
	"shear:W/stun": ["FFC830", "FFFFFF", "molten", "", "implode", ""],
	# Breach Surge, the stacking buff each Molten Breach cast gives.
	"shear:R/breach_surge": ["FFB820", "FFF4B0", "molten", "", "crown", ""],

	"vesper:Q": ["FF5A73", "FFFFFF", "scope", "", "burst", "spear"],
	"vesper:W": ["FF3A56", "FFBA40", "scope", "reticle", "sigil", ""],
	"vesper:E": ["FF8AA1", "BC8AFF", "scope", "chevrons", "wings", ""],
	"vesper:R": ["FF2A52", "FFD0E0", "scope", "", "pillar", "lance"],
	"passive:vesper": ["FF7A8F", "FFFFFF", "scope", "", "crown", ""],

	# Oort: pale ice shards that drift ("icebelt"); her belt's breaks, lends
	# and growth each get their own look.
	"oort:Q": ["A8D8FF", "FFFFFF", "icebelt", "", "burst", "knife"],
	"oort:W": ["C8E8FF", "7FB8E8", "icebelt", "rings", "wings", ""],
	"oort:E": ["90C8F0", "E8F8FF", "icebelt", "dots", "spiral", ""],
	"oort:R": ["E0F4FF", "A8D8FF", "icebelt", "hex", "nova", ""],
	"passive:oort": ["B8E0FF", "FFFFFF", "icebelt", "", "crown", ""],
	"passive:oort/belt_break": ["E8F8FF", "8FC8FF", "icebelt", "cracks", "burst", ""],
	"passive:oort/belt_lend": ["B0DCFF", "FFFFFF", "icebelt", "", "wings", ""],
	"passive:oort/belt_grow": ["D0ECFF", "7FB8E8", "icebelt", "rings", "nova", ""],
	# Gyre: gas-giant cream and rust bands spun outward ("storm").
	"gyre:Q": ["FFB36B", "FFF0D8", "storm", "waves", "wings", ""],
	"gyre:W": ["FFA04A", "FFE0B0", "storm", "vortex", "spiral", ""],
	"gyre:E": ["FFC88A", "FFFFFF", "storm", "", "implode", ""],
	"gyre:R": ["E8502A", "FFB36B", "storm", "spiral", "pillar", ""],
	"passive:gyre": ["FFBE80", "FFFFFF", "storm", "", "ring", ""],
	# Cinder: re-entry red-orange with white-hot accents ("cinders").
	"cinder:Q": ["FF6A3D", "FFD08A", "cinders", "", "burst", ""],
	"cinder:W": ["FF4A20", "FFE0A0", "cinders", "cracks", "pillar", ""],
	"cinder:E": ["FF8A50", "FFF0C0", "cinders", "chevrons", "wings", ""],
	"cinder:R": ["FF3A10", "FFB060", "cinders", "spokes", "nova", ""],
	"passive:cinder": ["FF7A48", "FFE0B0", "cinders", "", "spiral", ""],
	# Photon (BETA): pale-gold light on the "prism" motif; mirrors, bounces
	# and a charging laser.
	"photon:Q": ["FFF3A8", "FFFFFF", "prism", "hex", "crown", ""],
	"photon:W": ["FFE36A", "FFF8D8", "prism", "", "spiral", ""],
	"photon:E": ["FFF8D0", "FFD24A", "prism", "rings", "wings", ""],
	"photon:R": ["FFE680", "FFFFFF", "prism", "spokes", "pillar", ""],
	"passive:photon": ["FFF0A0", "FFFFFF", "prism", "", "burst", ""],
	# Albedo (BETA): ice-white glare; a flash cone, a mirror plate, a dome.
	"albedo:Q": ["E6F6FF", "FFF8D0", "glare", "", "burst", ""],
	"albedo:W": ["CDEBFF", "FFFFFF", "glare", "hex", "ring", ""],
	"albedo:E": ["B8E2FF", "FFFFFF", "glare", "chevrons", "wings", ""],
	"albedo:R": ["F2FAFF", "A8DCFF", "glare", "rings", "nova", ""],
	"passive:albedo": ["D6F0FF", "FFFFFF", "glare", "", "crown", ""],
	# Mirage (BETA): lilac heat haze with warm sand accents; decoys, an oasis.
	"mirage:Q": ["D9A6FF", "FFE0B0", "haze", "", "ring", ""],
	"mirage:W": ["C990FF", "FFFFFF", "haze", "", "spiral", ""],
	"mirage:E": ["E8C8FF", "FFD9A0", "haze", "dots", "wings", ""],
	"mirage:R": ["B880F0", "FFE0A0", "haze", "sigil", "pillar", ""],
	"passive:mirage": ["E0B8FF", "FFFFFF", "haze", "", "crown", ""],
	"passive:mirage/decoy_feedback": ["CC9CFF", "FFE8C0", "haze", "cracks", "burst", ""],

	# Tachyon: amber clockwork, ticks and crosshairs that hang in the air.
	"tachyon:Q": ["FFA040", "FFF0D0", "chrono", "", "burst", ""],
	"tachyon:W": ["FF8C2A", "FFE2A0", "chrono", "reticle", "sigil", ""],
	"tachyon:E": ["FFB45A", "FFFFFF", "chrono", "chevrons", "wings", ""],
	"tachyon:R": ["FF9E3D", "FFD9A0", "chrono", "spiral", "spiral", ""],
	"passive:tachyon": ["FFC070", "FFFFFF", "chrono", "", "ring", ""],

	# Quasar: violet jets from a white-hot core.
	"quasar:Q": ["8A78FF", "E6E0FF", "jets", "", "burst", ""],
	"quasar:W": ["6E5CFF", "C8F0FF", "jets", "rings", "ring", ""],
	"quasar:E": ["9C8CFF", "FFFFFF", "jets", "vortex", "implode", ""],
	"quasar:R": ["7D6BFF", "F0E8FF", "jets", "spokes", "pillar", ""],
	"passive:quasar": ["A496FF", "FFFFFF", "jets", "", "crown", ""],

	# Solstice: sky blue with sun gold by Day, deep moon blue by Night
	# ("/night" recipes), both together in her dual stance ("/dual").
	"solstice:Q": ["7FB8FF", "FFD27A", "solar", "", "burst", "star"],
	"solstice:Q/night": ["5F7BFF", "D8E4FF", "solar", "", "spiral", "disc"],
	"solstice:Q/dual": ["9FC8FF", "FFC860", "solar", "", "nova", "star"],
	"solstice:W": ["8FC4FF", "FFB84A", "solar", "petals", "pillar", ""],
	"solstice:W/night": ["4F6CE0", "BFD0FF", "solar", "dots", "sigil", ""],
	"solstice:E": ["A8D0FF", "FFE0A0", "solar", "chevrons", "wings", ""],
	"solstice:R": ["7FB8FF", "FFD060", "solar", "sigil", "crown", ""],
	"passive:solstice": ["B0D4FF", "FFE6A0", "solar", "", "crown", ""],

	# Summit (DEV): Home climber's warm gold with glacier white and rope red
	# on the "scree" motif (rock chunks and snow). Rockfall's rings, Axe
	# Drop's crack, Bound's chevrons, Peak Drop's beacon reticle; Second
	# Wind's gold shell with a green-white regen mist (AbilityFx summit_*).
	"summit:Q": ["F2B544", "E8F4FF", "scree", "rings", "burst", ""],
	"summit:W": ["FFD27A", "E8F4FF", "scree", "cracks", "implode", ""],
	"summit:E": ["E8C06A", "FFFFFF", "scree", "chevrons", "wings", ""],
	"summit:R": ["FFC85A", "D9443A", "scree", "reticle", "pillar", ""],
	"passive:summit": ["FFE0A0", "E8F4FF", "scree", "", "crown", ""],
	"passive:summit/second_wind": ["FFD27A", "C8FFE0", "scree", "hex", "nova", ""],
	# Avalanche talent: Peak Drop's landing leaves a snowy slow field.
	"summit:R/well": ["E0B860", "E8F4FF", "scree", "dots", "sigil", ""],
	# Strafe (DEV): hot gunmetal orange, twin SMGs. The Right gun's tracers
	# are hot orange, the Left gun's pale cyan, so the alternation reads at a
	# glance; "tracers" are short streaks with brass casings dropping out.
	# Umbra: a living eclipse. Black-violet "dusk" haze with molten gold
	# corona light (his own gold, apart from Corona's flame orange).
	"umbra:Q": ["F2B640", "2A2238", "dusk", "", "wings", ""],
	"umbra:W": ["FFD27A", "1C1828", "dusk", "", "crown", ""],
	"umbra:E": ["E0A030", "FFF0C0", "dusk", "", "implode", ""],
	"umbra:R": ["FFC857", "15101F", "dusk", "rings", "pillar", ""],
	"passive:umbra": ["D9A441", "3A3050", "dusk", "", "ring", ""],
	# Kessler: orbital debris. Cyan magnetic glow on bare-titanium "debris".
	"kessler:Q": ["39D0FF", "D8E4EC", "debris", "cracks", "burst", ""],
	"kessler:W": ["2AA8D8", "9FE8FF", "debris", "spiral", "spiral", ""],
	"kessler:E": ["7FE6FF", "FFFFFF", "debris", "", "ring", ""],
	"kessler:R": ["00C2FF", "E6FBFF", "debris", "", "nova", "star"],
	"passive:kessler": ["4FC8F0", "B8C8D2", "debris", "", "crown", ""],
	"strafe:Q": ["F27333", "A8ECFF", "tracers", "chevrons", "wings", ""],
	"strafe:W": ["FF8A3A", "FFE0A0", "tracers", "", "spiral", ""],
	"strafe:E": ["FF5A1A", "FFFFFF", "tracers", "cracks", "burst", "bolt"],
	"strafe:R": ["F27333", "A8ECFF", "tracers", "chevrons", "nova", ""],
	"passive:strafe": ["F27333", "FFD0A0", "tracers", "", "crown", ""],
	"passive:strafe/right_shot": ["FF6A1A", "FFC080", "tracers", "", "burst", "bolt"],
	"passive:strafe/left_shot": ["A8ECFF", "E8FAFF", "tracers", "", "burst", "bolt"],
	"passive:strafe/both_shot": ["FF6A1A", "A8ECFF", "tracers", "", "burst", "bolt"],
	"passive:strafe/tally": ["F27333", "FFFFFF", "tracers", "", "ring", ""],
	"passive:strafe/true_shot": ["FFFFFF", "FF6A1A", "tracers", "", "burst", "bolt"],
	# Roche (DEV): pale moon silver-teal on the "moonchips" motif (chips of
	# a torn moon ring drawn inward like a tide). Theft streams are silver;
	# Roche Limit is a wide ring of debris with an inward pull.
	"roche:Q": ["9FD4CF", "E8F0F2", "moonchips", "cracks", "burst", "knife"],
	"roche:W": ["B8E6E1", "FFFFFF", "moonchips", "waves", "wings", ""],
	"roche:E": ["7FC4BE", "E8F0F2", "moonchips", "", "implode", ""],
	"roche:R": ["9FD4CF", "E8F0F2", "moonchips", "vortex", "nova", ""],
	"passive:roche": ["9FD4CF", "E8F0F2", "moonchips", "", "ring", ""],
	"passive:roche/steal": ["E8F0F2", "9FD4CF", "moonchips", "", "spiral", ""],
	"passive:roche/shatter": ["FFFFFF", "9FD4CF", "moonchips", "", "burst", "bolt"],
	"passive:roche/tether": ["7FC4BE", "FFFFFF", "moonchips", "", "sigil", ""],
	# Vela (DEV): pale solar blue with sun-gold seams, on the "sails" motif
	# (foil scraps streaming off on the solar wind). Sail Shot is a long
	# pale lance with gold sparks at each unit it pierces; Solar Sail lights
	# her up gold.
	"vela:Q": ["A6E4FF", "F2C14E", "sails", "", "burst", "lance"],
	"vela:W": ["BDEBFF", "F2C14E", "sails", "", "wings", ""],
	"vela:E": ["8FD8FF", "FFFFFF", "sails", "chevrons", "ring", ""],
	"vela:R": ["F2C14E", "A6E4FF", "sails", "rings", "crown", ""],
	"passive:vela": ["A6E4FF", "E8F8FF", "sails", "", "ring", ""],
	"passive:vela/full_sail": ["F2C14E", "FFFFFF", "sails", "", "burst", "bolt"],
	"passive:vela/solar_stack": ["FFD878", "A6E4FF", "sails", "", "spiral", ""],
	# Zerus: deep Shroud violet on the "shroud" dust motif. Shroud Form
	# (Q/W/E) is soft violet haze with lilac light; Condensed Form (CQ/CW/CE)
	# is black glass with hot violet in the cracks. The kit sets zerus_form,
	# and key_for picks the CQ/CW/CE recipe for a Condensed cast.
	"zerus:Q": ["6A3AB8", "C8B0F0", "shroud", "spiral", "burst", ""],
	"zerus:W": ["7E4AD0", "E0D0FF", "shroud", "dots", "ring", ""],
	"zerus:E": ["4E2A96", "B89CF0", "shroud", "vortex", "implode", ""],
	"zerus:CQ": ["9050F0", "1C1230", "shroud", "", "spiral", ""],
	"zerus:CW": ["5A2EA8", "D8C8FF", "shroud", "chevrons", "wings", ""],
	"zerus:CE": ["9A5CFF", "140C24", "shroud", "cracks", "nova", ""],
	"zerus:R": ["6C38C8", "F0E8FF", "shroud", "sigil", "sigil", ""],
	"passive:zerus": ["7442C8", "D8C8FF", "shroud", "", "ring", ""],
	# Residue motes (1 to 6, glowing from 2, a chime flash at 6), Crystallize's glass shell and
	# shatter, the execute flash, and the two Phase Change bursts.
	"passive:zerus/residue": ["8E5AE0", "E8DCFF", "shroud", "dots", "ring", ""],
	"passive:zerus/residue_full": ["A070F0", "FFFFFF", "shroud", "dots", "crown", ""],
	"passive:zerus/crystallize": ["B080FF", "1A1028", "shroud", "cracks", "implode", ""],
	"passive:zerus/execute": ["E0C8FF", "7A2AFF", "shroud", "cracks", "nova", ""],
	"passive:zerus/form_shroud": ["7A50D0", "C8B8F0", "shroud", "", "burst", ""],
	"passive:zerus/form_condensed": ["2A1840", "9A5CFF", "shroud", "", "implode", ""],

	"item:amplifier_array": ["FF5AD8", "FFE070", "hexes", "sigil", "crown", ""],
	"item:burst_capacitor": ["FFE84A", "FFFFFF", "arcs", "chevrons", "wings", ""],
	"item:grapnel_launcher": ["B0B8C8", "FFC040", "scrap", "", "burst", "claw"],
	"item:hardlight_cocoon": ["FFD870", "FFFFFF", "hexes", "hex", "nova", ""],
	"item:interceptor_harness": ["4AC0FF", "FFFFFF", "rails", "", "wings", ""],
	"item:ion_lance": ["7A9AFF", "E0F0FF", "arcs", "", "burst", "lance"],
	"item:stasis_projector": ["FFC850", "FFF4D0", "hexes", "sigil", "pillar", ""],
	"item:survey_drone": ["7AFFD8", "FFFFFF", "drones", "reticle", "ring", ""],
	"item:quarantine_field": ["FF5D7A", "FFE0E6", "nanites", "grid", "ring", ""],
	"item:razorwire_plating": ["4FE07A", "FF5D4A", "scrap", "", "burst", ""],
	# Item pool update: actives and passive procs.
	"item:charge_beacon": ["FFE45C", "FFFFFF", "wake", "chevrons", "wings", ""],
	"item:clarity_relay": ["FF8CC6", "E8FFFF", "prism", "rings", "nova", ""],
	"item:mender_pylon": ["7AFFB0", "FF8CC6", "nanites", "petals", "pillar", ""],
	"item:phase_blinker": ["9C7BFF", "E0D8FF", "void", "", "implode", ""],
	"item:charged_rounds": ["C4F25A", "8AE8FF", "static", "", "burst", ""],
	"item:grinder_rounds": ["C4F25A", "FF9A40", "grit", "", "burst", ""],
	"item:arc_cartridge": ["E36BFF", "8AE8FF", "arcs", "", "burst", ""],
	"item:spin_up_barrel": ["C4F25A", "FFFFFF", "rivets", "", "spiral", ""],
	"item:primer_gauntlet": ["5FF0D2", "FFFFFF", "shards", "", "burst", ""],
	"item:static_primer": ["FFE45C", "B48CFF", "static", "", "nova", ""],
	"item:igniter_cell": ["FF8A3A", "FFD040", "embers", "", "ring", ""],
	"item:thermite_codex": ["FF5A10", "FFF0A0", "cinders", "", "burst", ""],
	"item:pyre_matrix": ["FF7A2A", "E36BFF", "embers", "", "crown", ""],
	"item:scorch_mantle": ["FF6A20", "FFE0A0", "molten", "rings", "ring", ""],
	"item:leech_furnace": ["4FE07A", "FF4A6A", "slag", "rings", "ring", ""],
	"item:strider_optics": ["C4F25A", "E8FFFF", "wake", "", "wings", ""],
	"item:ricochet_coilgun": ["C4F25A", "FFE070", "scope", "", "burst", "bolt"],
	"item:lifeline_tracer": ["C4F25A", "FF5D7A", "nanites", "", "crown", ""],
	"item:censer_heal": ["FF8CC6", "FFF4C0", "stars", "", "ring", ""],
	"item:starlight_censer": ["FF8CC6", "FFE6A0", "stars", "", "burst", ""],
	"item:anchor_bond": ["DCE3F2", "FF8CC6", "moorings", "", "ring", ""],
	"item:frostbound_hull": ["9FE8FF", "4FE07A", "frost", "", "burst", ""],
	"item:gravlock_bulwark": ["4FE07A", "B0B8C8", "gravity", "", "implode", ""],
	"item:unyielding_core": ["4FE07A", "FFFFFF", "crystal", "", "crown", ""],
	"item:reactive_ablative": ["4FE07A", "FFE070", "blast", "spokes", "nova", ""],
	"item:inertia_plating": ["4FE07A", "C8F0FF", "comet", "", "burst", ""],
	"item:cutthroat_edge": ["9C7BFF", "FFFFFF", "nightblade", "", "burst", ""],
	"item:reaper_coil": ["9C7BFF", "C8FF8A", "dusk", "", "spiral", ""],
	"item:nightfall_shard": ["7A5CFF", "E36BFF", "void", "", "burst", ""],
	"item:bailout_harness": ["9C7BFF", "FFE070", "jets", "", "wings", ""],
	"item:dielectric_scope": ["C4F25A", "8AE8FF", "static", "", "ring", ""],
	"item:slipguard_blade": ["9C7BFF", "C8F0FF", "haze", "", "ring", ""],
	"item:arcguard_blade": ["9C7BFF", "8AE8FF", "arcs", "", "ring", ""],
	"item:ghost_vane": ["9C7BFF", "E8ECF4", "haze", "", "wings", ""],

	"spell:barrier_pulse": ["8AD8FF", "FFFFFF", "hexes", "rings", "ring", ""],
	"spell:field_medkit": ["5AFF8A", "FFFFFF", "nanites", "sigil", "crown", ""],
	"spell:jammer": ["E04AFF", "5AFFEA", "arcs", "grid", "burst", ""],
	"spell:jump_drive": ["6A9AFF", "E0E8FF", "rails", "", "implode", ""],
	"spell:relay_transit": ["7A5CC2", "4FC3F7", "gravity", "sigil", "pillar", ""],
	"spell:revive": ["FFF0B0", "8AE0FF", "stars", "sigil", "pillar", ""],
	"spell:salvage_claw": ["FFB040", "A0FF70", "scrap", "", "burst", "claw"],
	"spell:sprint_jets": ["6AF0FF", "FFFFFF", "wake", "chevrons", "wings", ""],
	"spell:system_purge": ["FFFFFF", "8AE8FF", "nanites", "rings", "nova", ""],
	"spell:thermite_tag": ["FF5A10", "FFD040", "embers", "", "burst", ""],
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
	var forms: Array = AbilityFx.FORMS
	var shapes: Array = AbilityFx.SHAPES.filter(func(x: String) -> bool: return x != "front")
	var c := Color.from_hsv(float(h % 360) / 360.0, 0.6, 1.0)
	return {"key": key, "color": c, "accent": c.lightened(0.5), "motif": motifs[h % motifs.size()],
		"ground": grounds[(h / 7) % grounds.size()], "form": forms[(h / 13) % forms.size()],
		"shape": shapes[(h / 17) % shapes.size()] if kind in ["skillshot", "hook", "grapple"] else ("front" if kind == "wave" else "")}
