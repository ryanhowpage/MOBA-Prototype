"""Item passives going off (Audio.play_item_proc), one file per item, matched to
visuals/item_proc_fx.gd. They fire inside fights, so they are short and sit
under the abilities; the once-a-minute lifesavers are louder. The items'
active abilities use the shared cast sounds (casts.py)."""
from build import sound
from studio import *

OFTEN, PROC, BIG = -16.0, -14.5, -13.0


# ------------------------------------------------------------------ on hit

@sound("items/razorwire_plating", OFTEN, 2)
def razorwire(r):  # barbed loops whip in and bite
    return room(r, mix(whoosh(r, 0.13, 900, 3000, 0.7, 1.4, 0.1) * 0.5, at(chain(r, 0.12, 70, 2600, 0.6, [(0, 1), (0.12, 0.2)]), 0.08) * 0.8, at(strike(r, "steel", 1600, 0.12, 0.95, 0.05), 0.11) * 0.6), "tight")


@sound("items/frostbound_hull", OFTEN, 2)
def frostbound(r):  # frost cracks up the arm that hit it
    return room(r, mix(ice_crack(r, 0.14, 1700, 0.6, 7) * 0.8, at(strike(r, "ice", 780, 0.2, 0.5, 0.6), 0.05) * 0.4), "tight")


@sound("items/igniter_cell", OFTEN, 2)
def igniter(r):  # a lighter wheel, and it catches
    return room(r, mix(strike(r, "steel", 2300, 0.05, 0.9, 0.04) * 0.4, at(ignite(r, 0.25, 0.35), 0.03), at(fire(r, 0.3, 0.3, [(0, 1), (0.3, 0)]), 0.05) * 0.6), "tight")


@sound("items/thermite_codex", OFTEN, 2)
def thermite(r):  # white-hot metal spits and spatters
    return room(r, mix(ignite(r, 0.3, 0.6) * 0.8, hp(white(r, 0.4), 2500) * slow(r, 0.4, 35, 0, 1) ** 2 * line(0.4, (0, 1), (0.4, 0)) * 0.6, at(scatter(r, 0.3, 40, lambda q: smack(q, 0.03, 800, 5000, 0.005)), 0.05) * 0.4), "deck")


@sound("items/pyre_matrix", OFTEN, 2)
def pyre(r):  # two tongues of fire wind up the body
    return room(r, mix(whoosh(r, 0.4, 260, 1100, 0.6, 0.9, 0.5) * 0.6, fire(r, 0.45, 0.7, [(0, 0.2), (0.25, 1), (0.45, 0)])), "deck")


@sound("items/primer_gauntlet", PROC, 2)
def primer(r):  # a ram inside the glove fires on contact
    return room(r, mix(strike(r, "steel", 900, 0.08, 0.95, 0.06) * 0.6, at(mix(thump(0.2, 175, 60, 0.055, 2.0), strike(r, "iron", 280, 0.25, 0.9, 0.13), gas(r, 0.18, 2400, 0.8, [(0, 1), (0.18, 0)]) * 0.35), 0.025)), "deck")


@sound("items/static_primer", PROC, 2)
def static_primer(r):  # a stored charge jumps
    return room(r, mix(smack(r, 0.03, 1500, 9000, 0.005), arc(r, 0.26, 1.0, [(0, 1), (0.08, 0.6), (0.26, 0)]), thump(0.12, 190, 90, 0.035) * 0.5), "tight")


@sound("items/inertia_plating", PROC, 2)
def inertia(r):  # a full-speed body goes through the deck plates
    return room(r, mix(thump(0.35, 120, 42, 0.11, 2.0), strike(r, "plate", 170, 0.4, 0.8, 0.45) * 0.8, rubble(r, 0.3, 420) * 0.6, whoosh(r, 0.2, 300, 900, 0.2, 0.9, 0.8) * 0.4), "deck")


@sound("items/spin_up_barrel", OFTEN, 3)
def spin_up(r):  # a heavier round and brass on the floor; every shot, so tiny
    f = r.uniform(0.94, 1.06)
    return room(r, mix(smack(r, 0.035, 700, 5000, 0.007) * 0.8, strike(r, "plate", 520 * f, 0.07, 0.9, 0.15) * 0.5, *[at(strike(r, "steel", 2300 * f * q, 0.09, 0.8, 0.07) * 0.3, t) for q, t in ((1, 0.09), (1.2, 0.14))]), "tight")


@sound("items/ricochet_coilgun", PROC, 2)
def ricochet(r):  # the slug skips off plate and whines away
    f = r.uniform(0.94, 1.06)
    whine = tone(glide(0.28, 2300 * f, 1250 * f) * slow(r, 0.28, 18, 0.98, 1.02)) * line(0.28, (0, 0), (0.02, 1), (0.28, 0)) * 0.22
    return room(r, mix(strike(r, "plate", 640 * f, 0.14, 0.95, 0.2), smack(r, 0.03, 1500, 8000, 0.005) * 0.7, at(whine, 0.02)), "deck")


@sound("items/cutthroat_edge", PROC, 2)
def cutthroat(r):  # one clean first cut
    return room(r, mix(whoosh(r, 0.13, 1000, 4200, 0.6, 1.6, 0.15) * 0.8, at(mix(strike(r, "steel", 1080 * r.uniform(0.96, 1.04), 0.25, 0.95, 0.08) * 0.7, cloth(r, 0.12, 0.8) * 0.7, smack(r, 0.04, 500, 4000, 0.01) * 0.6), 0.07)), "tight")


@sound("items/nightfall_shard", PROC, 2)
def nightfall(r):  # shards fall in from all sides, meet and burst (0.24 s in)
    return room(r, mix(suck(r, 0.24, 300, 1700, 1.6) * 0.6, *[at(strike(r, "glass", 700 + 130 * k, 0.12, 0.7, 0.12) * 0.25, 0.05 * k) for k in range(5)], at(mix(strike(r, "glass", 420, 0.35, 0.9, 0.2), shards(r, 0.2, [(0, 80), (0.2, 10)], 1900, None, 0.5, "glass"), thump(0.18, 165, 65, 0.05)), 0.24)), "deck")


@sound("items/hairtrigger_carbine", OFTEN, 2)
def hairtrigger(r):  # corner brackets snap shut on the target
    return room(r, mix(*[at(strike(r, "steel", 1350 + 160 * k, 0.05, 0.85, 0.05) * 0.6, 0.028 * k) for k in range(4)], at(strike(r, "plate", 560, 0.12, 0.8, 0.2), 0.12) * 0.8), "tight")


@sound("items/gravlock_bulwark", PROC)
def gravlock(r):  # steel jaws come up through the deck and hold both feet
    jaw = lambda f: mix(strike(r, "iron", f, 0.25, 0.9, 0.13), thump(0.12, 150, 70, 0.04) * 0.7)
    return room(r, mix(groan(r, 0.12, 140, 0.6) * 0.4, at(jaw(290), 0.1), at(jaw(245), 0.17)), "deck")


@sound("items/starlight_censer", OFTEN, 2)
def starlight(r):  # a censer swings on its chain, small bright sparks fall
    return room(r, mix(chain(r, 0.14, 30, 2700, 0.5, [(0, 1), (0.14, 0)]) * 0.35, at(shimmer(r, 0.35, (880, 1175, 1320), [(0, 1), (0.35, 0.1)], 30), 0.03)), "deck")


@sound("items/censer_heal", OFTEN, 2)
def censer_heal(r):  # warm incense smoke, winding up
    return room(r, mix(gas(r, 0.45, glide(0.45, 700, 1500), 0.9, [(0, 0), (0.15, 1), (0.45, 0)]) * 0.5, swell(r, 0.5, (330, 494), [(0, 0), (0.12, 1), (0.5, 0)], 1300) * 0.7), "deck")


@sound("items/anchor_bond", PROC)
def anchor_bond(r):  # a ship's anchor bites into the deck behind the ally
    return room(r, mix(chain(r, 0.2, 40, 1500, 1.4, [(0, 0.4), (0.2, 1)]) * 0.6, at(mix(strike(r, "iron", 175, 0.5, 0.85, 0.16), thump(0.25, 125, 50, 0.08)), 0.19)), "deck")


# ------------------------------------------------------------------ on the holder

@sound("items/dielectric_scope", BIG)
def dielectric(r):  # hex glass closes over the body and the charge runs off it
    return room(r, mix(*[at(strike(r, "glass", 520 + 70 * k, 0.4, 0.5, 0.22) * 0.5, 0.035 * k) for k in range(4)], at(arc(r, 0.4, 0.7, [(0, 1), (0.4, 0)]), 0.12) * 0.6, at(thump(0.2, 140, 65, 0.06), 0.12) * 0.6), "deck")


@sound("items/lifeline_tracer", BIG)
def lifeline(r):  # a heart that nearly stopped: one slow beat, then it races
    beat = lambda g: mix(thump(0.16, 105, 52, 0.05, 1.8), bp(pink(r, 0.1), 250, 1100) * decay(0.1, 0.03) * 2.2) * g
    beats = [at(beat(g), t) for t, g in ((0.0, 1.0), (0.12, 0.7), (0.5, 1.0), (0.6, 0.7), (0.78, 1.0), (0.87, 0.7))]
    return room(r, mix(*beats, at(strike(r, "glass", 660, 0.5, 0.35, 0.2), 0.5) * 0.4, at(gas(r, 0.3, 1900, 0.8, [(0, 1), (0.3, 0)]), 0.02) * 0.25), "deck")


@sound("items/bailout_harness", BIG)
def bailout(r):  # straps let go and two jets fire under the arms
    return room(r, mix(strike(r, "steel", 1250, 0.07, 0.9, 0.06) * 0.6, at(strike(r, "steel", 1450, 0.07, 0.9, 0.06), 0.05) * 0.6, at(mix(ignite(r, 0.45, 0.9), gas(r, 0.45, glide(0.45, 3200, 1100), 0.7, [(0, 1), (0.45, 0)]) * 0.5, thump(0.2, 150, 60, 0.06)), 0.07), cloth(r, 0.2, 0.9) * 0.4), "deck")


@sound("items/reactive_ablative", BIG)
def reactive(r):  # every plate of the hull blown outward at once
    return room(r, mix(smack(r, 0.05, 500, 7000, 0.01), boom(r, 0.5, 125, 45, 0.13) * 0.9, at(scatter(r, 0.35, [(0, 60), (0.35, 6)], lambda q: strike(q, "plate", q.uniform(280, 800), 0.16, 0.9, 0.3)), 0.02) * 0.6), "deck")


@sound("items/unyielding_core", PROC)
def unyielding(r):  # tall plates slide in and lock round the body
    return room(r, mix(motor(r, 0.18, glide(0.18, 28, 48), 3, 0.6, [(0, 0.4), (0.14, 1), (0.18, 0)]) * 0.4, at(strike(r, "plate", 205, 0.3, 0.85, 0.4), 0.15), at(strike(r, "iron", 300, 0.2, 0.8, 0.12), 0.18) * 0.6, at(thump(0.16, 150, 70, 0.05), 0.15) * 0.7), "deck")


@sound("items/ghost_vane", PROC)
def ghost_vane(r):  # sails snap open and fill
    return room(r, mix(cloth(r, 0.12, 0.9), at(smack(r, 0.05, 300, 2600, 0.014), 0.05) * 0.5, at(whoosh(r, 0.5, 300, 1300, 0.35, 0.9, 0.6), 0.05), at(strike(r, "glass", 740, 0.35, 0.3, 0.2), 0.06) * 0.25), "deck")


@sound("items/reaper_coil", PROC)
def reaper(r):  # two scythes come round once, and a coil fills
    return room(r, mix(whoosh(r, 0.3, 500, 2300, 0.5, 1.3, 0.4), at(strike(r, "steel", 760, 0.35, 0.8, 0.09), 0.16) * 0.5, at(plasma(r, 0.4, glide(0.4, 90, 190), 0.25, [(0, 0), (0.32, 1), (0.4, 0)]), 0.2) * 0.6, at(strike(r, "plate", 450, 0.12, 0.8, 0.2), 0.58) * 0.5), "deck")


@sound("items/slipguard_blade", PROC)
def slipguard(r):  # five fins fan out of the hilt
    return room(r, mix(*[at(strike(r, "steel", 960 + 110 * k, 0.16, 0.85, 0.06) * 0.5, 0.03 * k) for k in range(5)], whoosh(r, 0.24, 700, 2600, 0.5, 1.3, 0.2) * 0.5), "tight")


@sound("items/arcguard_blade", PROC)
def arcguard(r):  # blades stand in the deck with lightning strung between them
    return room(r, mix(*[at(mix(strike(r, "steel", 640 + 80 * k, 0.16, 0.9, 0.08), thump(0.06, 200, 120, 0.018) * 0.5) * 0.5, 0.03 * k) for k in range(4)], at(arc(r, 0.35, 0.9, [(0, 1), (0.35, 0)]), 0.1) * 0.7), "tight")


@sound("items/scorch_mantle", OFTEN, 2)
def scorch(r):  # a ring of flame rolls out along the floor
    return room(r, mix(ignite(r, 0.35, 1.0) * 0.6, fire(r, 0.55, 1.0, [(0, 0), (0.12, 1), (0.55, 0)])), "deck")


@sound("items/leech_furnace", OFTEN, 2)
def leech(r):  # the same fire, breathing in
    return room(r, mix(fire(r, 0.5, 1.2, [(0, 0), (0.1, 1), (0.5, 0)]) * 0.9, at(suck(r, 0.35, 180, 700, 1.4), 0.12) * 0.7), "deck")
