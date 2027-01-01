"""Bivouac: an inflated canvas suit, a rubber mallet, foam and a tent that opens like an airbag."""
from build import sound
from studio import *


def canvas(r, d=0.2, snap=1.0):
    """Heavy cloth pulled tight all at once."""
    return mix(cloth(r, d, 1.6), bp(white(r, 0.05), 300, 3200) * decay(0.05, 0.012, 0.001) * 2.2 * snap, thump(0.18, 170, 72, 0.045) * snap)


def rubber(r, f=120, d=0.35):
    """An air cushion taking a hit: a soft thump whose note bounces back up."""
    t = tt(d)
    return mix(tone(f * (1 + 0.5 * np.exp(-t / 0.025) + 0.12 * np.sin(2 * math.pi * 11 * t) * np.exp(-t / 0.12))) * decay(d, 0.1, 0.002), bp(pink(r, d), 200, 1300) * decay(d, 0.03) * 1.2)


def puff(r, d=0.4, f=900, amp=None):
    return gas(r, d, f, 0.6, amp or [(0, 0), (0.03, 1), (d, 0)], 0.3)


@sound("attacks/bivouac", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.12, 160, 700, 0.75) * 0.5, at(mix(rubber(r, r.uniform(108, 126)) * 1.2, strike(r, "wood", 230, 0.12, 0.7, 0.4) * 0.5, canvas(r, 0.12, 0.5) * 0.6), 0.03)), "tight")


@sound("champions/bivouac_q")
def burst_seal(r):
    # A two-handed spray from the foam gun: clunk, then a thick, wet rush.
    d = 0.75
    foam = bp(white(r, d), 350, 2800) * slow(r, d, 38, 0.2, 1.0) * line(d, (0, 0), (0.04, 1), (0.4, 0.8), (d, 0))
    bubbles = scatter(r, d, 70, lambda q: tone(glide(0.03, q.uniform(300, 900), q.uniform(700, 1800))) * decay(0.03, 0.01, 0.003), [(0, 0.4), (0.3, 1), (d, 0.3)]) * 0.4
    return room(r, mix(strike(r, "plate", 480, 0.12, 0.8, 0.2) * 0.5, thump(0.2, 150, 70, 0.05), at(foam * 1.2, 0.05), at(puff(r, d, 1500), 0.05) * 0.6, at(bubbles, 0.08)), "deck")


@sound("champions/bivouac_q_impact", "hit", 2)
def seal_hit(r):
    d = 0.5
    return room(r, mix(rubber(r, 140, 0.3) * 0.8, bp(white(r, d), 300, 2200) * slow(r, d, 40, 0.1, 1.0) * decay(d, 0.12, 0.004) * 1.4, groan(r, 0.35, 95, 0.8, None, (420, 900, 1500)) * 0.3), "tight")


@sound("champions/bivouac_w")
def patch(r):
    # Peeled off the forearm, slapped on the ally at 0.17 s, and it puffs up.
    peel = scatter(r, 0.16, [(0, 120), (0.16, 320)], lambda q: bp(white(q, 0.012), 900, 6500) * decay(0.012, 0.002) * 1.6) * 0.8
    return room(r, mix(peel, at(canvas(r, 0.16), 0.17), at(rubber(r, 165, 0.4), 0.18) * 0.8, at(puff(r, 0.5, 700, [(0, 0), (0.2, 1), (0.5, 0)]), 0.18) * 0.7, at(swell(r, 0.7, [262, 392], None, 900), 0.22) * 0.4), "tight")


@sound("champions/bivouac_bubble_pop")
def bubble_pop(r):
    # The skin tears: one round pop, a flap of canvas, and the air goes out.
    pop = mix(tone(glide(0.09, 520, 140, 0.5)) * decay(0.09, 0.025, 0.001), bp(white(r, 0.06), 500, 5000) * decay(0.06, 0.01, 0.001) * 1.6)
    return room(r, mix(pop, at(canvas(r, 0.16, 0.6), 0.02) * 0.7, at(puff(r, 0.4, 1100), 0.03) * 0.8), "tight")


@sound("champions/bivouac_e")
def bounce(r):
    # Crouch, puff, up in the air, and down again on the cushion at 0.62 s.
    boing = tone(glide(0.3, 90, 230, 0.7) * (1 + 0.06 * np.sin(2 * math.pi * 16 * tt(0.3)))) * decay(0.3, 0.13, 0.01)
    return room(r, mix(puff(r, 0.3, 700) * 0.9, boing * 0.9, canvas(r, 0.15, 0.6) * 0.6, at(whoosh(r, 0.45, 140, 720, 0.5), 0.12) * 0.8, at(mix(rubber(r, 92, 0.5) * 1.4, canvas(r, 0.2), puff(r, 0.35, 600)), 0.62)), "deck")


@sound("champions/bivouac_e_impact", "hit", 2)
def bounce_hit(r):
    return room(r, mix(rubber(r, 104, 0.45) * 1.3, canvas(r, 0.18), puff(r, 0.25, 800) * 0.6), "tight")


@sound("champions/bivouac_r", "ult")
def inflate(r):
    # The ripcord yanks, the canister bursts at 0.25 s and the dome snaps tight.
    d = 1.3
    fill = sweep_filter(pink(r, d), line(d, (0, 300), (0.3, 1300), (d, 420)), 0.8) * line(d, (0, 0), (0.08, 1), (0.6, 0.6), (d, 0)) * 2.4
    ribs = mix(*[at(canvas(r, 0.16, 0.8), 0.45 + 0.085 * i) * (0.6 + 0.08 * i) for i in range(5)])
    return room(r, mix(strike(r, "steel", 1400, 0.1, 0.9, 0.1) * 0.4, scatter(r, 0.14, 190, lambda q: bp(white(q, 0.01), 1200, 7000) * decay(0.01, 0.002)) * 0.9,
                       at(mix(boom(r, 0.7, 120, 46, 0.16), smack(r, 0.12, 300, 3000, 0.03)), 0.25), at(fill, 0.25), ribs, at(rubber(r, 74, 0.7), 0.92) * 1.2), "hangar", 0.14)


@sound("champions/bivouac_r_pop", "land")
def dome_pop(r):
    return room(r, mix(smack(r, 0.1, 300, 7000, 0.016) * 1.5, boom(r, 0.6, 140, 50, 0.13), canvas(r, 0.35, 1.2), at(puff(r, 0.8, 1100), 0.02), at(cloth(r, 0.5, 1.6), 0.2) * 0.7), "hangar", 0.14)


@sound("champions/bivouac_r_deflate", "soft")
def dome_down(r):
    # Its time is up: a long sigh, and the cloth settles.
    d = 1.4
    return room(r, mix(gas(r, d, line(d, (0, 1200), (d, 350)), 0.7, [(0, 0), (0.08, 1), (0.8, 0.5), (d, 0)], 0.5), at(cloth(r, 0.7, 1.7), 0.5) * 0.7, at(rubber(r, 80, 0.4), 1.05) * 0.4), "deck")


@sound("champions/bivouac_passive_off", -15.5)
def pressure_lost(r):
    return room(r, mix(puff(r, 0.45, 1700, [(0, 1), (0.45, 0)]), rubber(r, 150, 0.2) * 0.4), "tight")


@sound("champions/bivouac_fall", "land")
def fall(r):
    # The seams let go and the suit sits down empty: knees at 0.5 s, seat at 0.8 s.
    d = 1.5
    sigh = gas(r, d, line(d, (0, 2100), (0.4, 1300), (d, 320)), 0.7, [(0, 0), (0.05, 1), (0.8, 0.6), (d, 0)], 0.6)
    return room(r, mix(smack(r, 0.05, 700, 6000, 0.01) * 0.7, sigh, at(rubber(r, 110, 0.4), 0.5) * 0.9, at(mix(rubber(r, 84, 0.6) * 1.4, canvas(r, 0.4, 0.8)), 0.8), at(strike(r, "wood", 210, 0.2, 0.7, 0.5), 1.05) * 0.6), "deck")
