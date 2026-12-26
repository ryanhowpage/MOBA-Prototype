"""Crystal Stag (Spall's Deep Space skin): hooves on moss and glass chimes. The
antlers ring whenever he fires, always on the same five notes."""
from build import sound
from kits.skins._wild import *
from studio import *

ID = "skins/spall_crystal_stag_"
ANTLERS = [740.0, 880.0, 1108.7, 1318.5, 1480.0]


def shot(r, big=1.0):
    """The rifle on this skin: a crystal snapped off clean, with a soft push under it."""
    return mix(smack(r, 0.05, 800, 9000, 0.007) * 0.9, strike(r, "ice", 820 / big, 0.18, 1.0, 0.7) * 0.8, thud(0.24 * big, 190 / big, 60, 0.055 * big), strike(r, "glass", 1480 / big, 0.3, 1.0, 0.12, 0.01) * 0.7)


def canter(r, times, size=1.0):
    return mix(*[at(hoof(r, size * r.uniform(0.92, 1.08)) * a, t) for t, a in times])


@sound(ID + "attack", "attack", 3)
def attack(r):
    return room(r, mix(shot(r, 0.85), at(strike(r, "glass", float(r.choice(ANTLERS)), 0.3, 0.6, 0.14, 0.004), 0.02) * 0.45), "tight")


@sound(ID + "q")
def crystal_shot(r):
    # One stamp, the shot, and it whistles away with the antlers ringing after it.
    fly = whoosh(r, 0.4, 900, 4200, 0.12, 2.4, 0.2)
    return room(r, mix(hoof(r) * 0.6, at(shot(r, 1.25), 0.03) * 1.1, at(fly, 0.04) * 0.8, at(chimes(r, ANTLERS[1:4], 0.055, 0.6, 0.22), 0.07) * 0.5), "deck")


@sound(ID + "q_impact", "hit", 2)
def crystal_shot_hit(r):
    return room(r, mix(ice_crack(r, 0.16, 1300, 1.1, 9), smack(r, 0.05, 700, 8000, 0.009), thud(0.2, 180, 65, 0.05), strike(r, "glass", 1108.7 * r.uniform(0.98, 1.02), 0.3, 0.9, 0.14) * 0.6, cut(shards(r, 0.25, [(0, 70), (0.25, 8)], 2100, None, 0.4, "glass"), 0.35) * 0.5), "tight")


@sound(ID + "w")
def kickback(r):
    # Both back hooves at once, a leap through leaves, and two hooves down.
    return room(r, mix(canter(r, [(0.0, 1.0), (0.02, 0.9)], 0.85), at(shot(r, 1.0), 0.03) * 0.7, at(mix(whoosh(r, 0.36, 350, 2000, 0.3, 1.0, 0.6), leaves(r, 0.36) * 0.7), 0.05), canter(r, [(0.36, 0.7), (0.43, 0.6)])), "deck")


@sound(ID + "e")
def hot_seam(r):
    # He paws the ground, then breaks into a run while the antlers fill with light.
    run = canter(r, [(0.0, 0.7), (0.17, 0.8), (0.36, 1.0), (0.44, 0.7), (0.57, 1.0), (0.65, 0.7), (0.78, 0.8), (0.86, 0.5)])
    return room(r, mix(run, at(chimes(r, ANTLERS, 0.085, 0.7, 0.26), 0.12) * 0.6, leaves(r, 0.6) * 0.3), "deck")


@sound(ID + "r", "ult")
def mother_lode(r):
    # He rears, stamps at 0.07 s, and crystal climbs through the ground until 0.8 s.
    d = 0.8
    climb = cut(scatter(r, d, [(0, 8), (d, 75)], lambda q: strike(q, "glass", float(q.choice(ANTLERS)) * float(q.choice([0.5, 1, 1])), 0.14, 0.8, 0.12, 0.01), [(0, 0.3), (d, 1)], 0.5), d + 0.05)
    under = groan(r, d, glide(d, 36, 100), 0.8, [(0, 0.3), (0.75, 1), (d, 0)], (190, 430, 940))
    return room(r, mix(leaves(r, 0.25) * 0.5, at(mix(canter(r, [(0, 1.2), (0.025, 1.1)], 1.3), shot(r, 1.4) * 0.9), 0.06), at(climb * 0.8, 0.08), at(under * 0.9, 0.08)), "deck")


@sound(ID + "r_land", "ult_land")
def mother_lode_land(r):
    # A whole grove of crystal stands up at once and rings on.
    up = mix(*[at(mix(strike(r, "glass", f, 1.1, 0.9, 0.42, 0.004), strike(r, "ice", f * 0.7, 0.25, 0.95, 0.7) * 0.6), t) for f, t in ((370.0, 0.0), (554.4, 0.03), (740.0, 0.065), (880.0, 0.1), (1108.7, 0.14))])
    return room(r, mix(boom(r, 0.8, 128, 36, 0.2) * 1.1, smack(r, 0.08, 350, 6500, 0.016), ice_crack(r, 0.25, 650, 1.6, 16), up * 0.75, at(leaves(r, 0.9, [(0, 1), (0.9, 0)]), 0.1) * 0.5), "deck", 0.2)


@sound(ID + "fall", "land")
def fall(r):
    # His front legs fold at 0.35 s, the rifle drops at 0.5, his head is down at 1.0; the antlers crack loose at 0.9, drop at 1.26 and 1.35, and flowers open by 1.5.
    rifle = mix(strike(r, "iron", 280, 0.3, 0.9, 0.25), strike(r, "wood", 420, 0.1, 0.8, 0.8) * 0.5, thud(0.12, 170, 85, 0.03) * 0.6)
    horn = lambda i: mix(strike(r, "glass", ANTLERS[4 - 2 * i], 0.6, 0.8, 0.22, 0.004), strike(r, "glass", ANTLERS[3 - 2 * i], 0.5, 0.7, 0.18, 0.004) * 0.6, thud(0.1, 210, 110, 0.025) * 0.5)
    return room(r, mix(canter(r, [(0.2, 0.7), (0.38, 0.8)], 1.1), leaves(r, 0.8, [(0, 0.2), (0.8, 0.7)]) * 0.4, at(rifle, 0.5) * 0.6, at(ice_crack(r, 0.16, 1200, 1.1, 8), 0.88) * 0.6,
                       at(mix(thud(0.4, 125, 46, 0.1) * 1.2, cloth(r, 0.25, 1.0), leaves(r, 0.3)), 1.0), at(horn(0), 1.26) * 0.7, at(horn(1), 1.35) * 0.6, at(chimes(r, ANTLERS[2:], 0.05, 0.4, 0.15), 1.5) * 0.2), "deck")
