"""Mother Lode (Spall): a pick on stone, a crystal chime and rock splitting.
Each form he carries more crystal: one chip rings, then a cluster, and in the
end the whole vein sings when he fires."""
from kits.spall import bolt, rifle
from kits.skins._engines import *

each = forms_of("skins/spall_mother_lode")

SIZE = {1: 0.8, 2: 1.05, 3: 1.4}
## The vein's notes: every form adds some.
VEIN = {1: (1175,), 2: (880, 1319), 3: (659, 988, 1319, 1760)}


def pick(r, size=1.0, d=0.3):
    """A steel point biting stone."""
    return mix(strike(r, "steel", 1050 / size, d, 0.95, 0.12) * 0.6, strike(r, "stone", 330 / size, 0.2, 0.95, 1.3), smack(r, 0.03, 1200, 8000, 0.005) * 0.8, thud(0.16, 190, 70, 0.04 * size) * 0.7)


@each("attack", "attack", 2)
def attack(r, form):
    f = r.uniform(0.97, 1.04)
    return room(r, mix(rifle(r, 0.65 + 0.08 * form), pick(r, 0.9) * 0.6, at(chime(r, [n * f for n in VEIN[form][-2:]], 0.03, 0.3, ring=0.18), 0.02) * (0.35 + 0.1 * form)), "deck", 0.2)


@each("q")
def crystal_shot(r, form):
    # The pipe goes off like a split rock and the crystal sings away down the lane.
    return room(r, mix(rifle(r, 0.95 + 0.12 * form) * 1.05, split(r, 0.16, 560, SIZE[form]) * 0.6, at(whoosh(r, 0.36, 600, 3400, 0.14, 2.0, 0.3), 0.02) * 0.8, at(chime(r, VEIN[form], 0.035, 0.5, ring=0.3), 0.03) * 0.75), "hangar", 0.14)


@each("q_impact", "hit", 1, (1, 3))
def crystal_shot_hit(r, form):
    return room(r, mix(pick(r, SIZE[form]), strike(r, "plate", 380, 0.22, 0.95, 0.25) * 0.7, thud(0.22, 175, 60, 0.055), at(shards(r, 0.25, None, 2300, None, 0.8, "glass"), 0.02) * 0.6), "deck")


@each("w")
def kickback(r, form):
    # The drill let off into the floor; he rides it back over broken rock.
    d = 0.42
    plough = scatter(r, d, [(0, 120), (d, 20)], lambda q: strike(q, "stone", q.uniform(350, 1300), 0.07, 0.9, 0.9), [(0, 1), (d, 0.2)], 0.5) * 0.7
    return room(r, mix(rifle(r, 0.9) * 0.7, rock(r, SIZE[form], 180), drill(r, 0.35, glide(0.35, 38, 18), 0.9, [(0, 1), (0.35, 0)]) * 0.6, at(plough, 0.05), at(chime(r, VEIN[form], 0.03, 0.35, ring=0.2), 0.06) * 0.4), "deck")


@each("e")
def hot_seam(r, form):
    # The drill bites, the seam cracks open at 0.18 s and the crystals in it ring up one by one.
    n = VEIN[form]
    rise = [f * q for q in (0.5, 0.75, 1.0) for f in n[:2]][:3 + form]
    return room(r, mix(bolt(r, 480) * 0.4, drill(r, 0.6, line(0.6, (0, 10), (0.25, 34), (0.6, 22)), 0.7, [(0, 0.4), (0.2, 1), (0.6, 0)]) * 0.8, at(split(r, 0.3, 470, SIZE[form]), 0.18), at(chime(r, rise, 0.05, 0.45, ring=0.3), 0.22) * 0.8), "deck")


@each("r", "ult", 1, (2, 3))
def mother_lode(r, form):
    # The pick goes in at 0.07 s, and the ground groans and cracks until the vein comes up at 0.8 s.
    d = 0.8
    shake = groan(r, d, line(d, (0, 28), (d, 66)), 0.7, [(0, 0.2), (0.72, 1), (d, 0.3)], (150, 330, 700)) * 1.1
    cracks = scatter(r, d, [(0, 8), (d, 60)], lambda q: strike(q, "stone", q.uniform(380, 1400), 0.08, 0.95, 0.9), [(0, 0.4), (d, 1)], 0.5)[:n_of(d)] * 0.8
    hum = mix(*[tone(np.full(n_of(d), f / 2.0)) for f in VEIN[form]]) * line(d, (0, 0), (0.7, 0.35), (d, 0)) / len(VEIN[form])
    return room(r, mix(at(mix(pick(r, 1.4, 0.45), burst(r, 0.5, 115, 38, 0.12)), 0.07), shake, cracks, hum), "hangar", 0.14)


@each("r_land", "ult_land", 1, (2, 3))
def mother_lode_land(r, form):
    # The floor splits and the whole vein stands up and rings.
    notes = (330, 494, 659, 988) if form == 2 else (294, 440, 587, 880, 1175, 1760)
    up = mix(*[at(mix(strike(r, "glass", f, 0.8, 0.9, 0.4, 0.01), strike(r, "stone", f * 0.6, 0.25, 0.9, 1.4) * 0.7), 0.028 * i) for i, f in enumerate(notes)])
    return room(r, mix(burst(r, 1.0, 126, 33, 0.26) * 1.1, split(r, 0.3, 430, 2.0) * 1.1, smack(r, 0.09, 300, 6500, 0.018), up * 0.8, at(rubble(r, 0.8, 380), 0.08) * 0.5, at(shards(r, 0.7, None, 1900, None, 0.8, "glass"), 0.12) * 0.6), "hangar", 0.16)


@each("fall", "land", 1, (1, 3))
def fall(r, form):
    # A crack runs through him until 0.37 s, he holds on and lets go at 0.74 s, the rock shuts at 0.95 s,
    # falls open in two halves by 1.39 s, and rocks once more at 1.57 s.
    last = VEIN[form][::-1]
    halves = mix(rock(r, 1.1, 165), at(rock(r, 0.9, 190), 0.04) * 0.8)
    return room(r, mix(at(split(r, 0.34, 560, 0.9), 0.03) * 0.55, at(mix(cloth(r, 0.18, 1.0), strike(r, "glass", last[0], 0.3, 0.6, 0.2) * 0.4), 0.7) * 0.7, at(rock(r, 0.7, 240), 0.93) * 0.7,
                       at(split(r, 0.24, 430, 1.1), 1.0) * 0.7, at(halves, 1.36) * 1.1, at(chime(r, [f * 0.75 for f in last] + [last[-1] * 0.5], 0.06, 0.5, ring=0.4), 1.2) * 0.8, at(rock(r, 0.5, 260), 1.56) * 0.4), "deck")


@sound("skin_cues/spall_mother_lode_kill", "soft")
def kill(r):
    # The pick finds it: a knock, and three crystals ring.
    return room(r, mix(pick(r, 1.0) * 0.8, at(chime(r, (880, 1319, 1760), 0.07, 0.55, ring=0.35), 0.06)), "deck", 0.12)
