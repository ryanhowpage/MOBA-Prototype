"""Umbra: a shadow that stood up. Everything in him is low and muffled, and
the covered sun burns around his edge like a bowed gong."""
from build import sound
from studio import *


def gong(r, f=98, d=2.0, ring=0.8):
    """His signature: the covered sun."""
    return mix(strike(r, "bell", f * 2, d, 0.25, ring, 0.01), strike(r, "plate", f * 2.6, d, 0.3, ring * 1.2, 0.02) * 0.5, tone(np.full(n_of(d), float(f))) * decay(d, 0.5 * ring, 0.02) * 0.4)


def rim(r, d, f=392, amp=None):
    """The thin gold edge: a gong's lip bowed."""
    x = sum(tone(np.full(n_of(d), f * q) * slow(r, d, 4, 0.997, 1.003)) * slow(r, d, 6, 0.2, 1.0) * a for q, a in ((1, 0.4), (1.52, 0.3), (2.43, 0.2), (3.9, 0.1)))
    return x * 0.7 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def shadow(r, d, f=300, amp=None):
    """Dark that has weight: a breath too low for a wind."""
    x = sweep_filter(pink(r, d), f * slow(r, d, 5, 0.6, 1.6), 1.1) * 2.0 + bp(pink(r, d), 90, 260) * 1.2 * slow(r, d, 8, 0.4, 1.0)
    return x * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


@sound("attacks/umbra", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.12, 180, 800, 0.7) * 0.6, at(mix(strike(r, "stone", 210, 0.2, 0.7, 1.6), thud(0.26, 150, 54, 0.07) * 1.1, smack(r, 0.05, 300, 2800, 0.012), shadow(r, 0.24, 420) * 0.6, gong(r, 110, 0.35, 0.15) * 0.4), 0.03)), "deck")


@sound("champions/umbra_q")
def crescent_snap(r):
    # Both gauntlets clap together and the crescent flies off them.
    return room(r, mix(strike(r, "stone", 240, 0.25, 0.9, 1.6), smack(r, 0.06, 350, 4500, 0.013), thud(0.35, 155, 50, 0.09) * 1.1, at(whoosh(r, 0.42, 320, 2000, 0.25, 1.3, 0.8), 0.02) * 1.2, at(rim(r, 0.55, 587, [(0, 0), (0.05, 1), (0.55, 0)]), 0.03) * 0.8, shadow(r, 0.5, 350, [(0, 1), (0.5, 0)]) * 0.8), "deck")


@sound("champions/umbra_w")
def totality(r):
    # The disc slides over the sun and shuts: everything goes quiet but the ring.
    d = 1.0
    slide = groan(r, 0.2, glide(0.2, 60, 110), 0.5, [(0, 0.7), (0.2, 1)], (240, 560, 1150))
    return room(r, mix(strike(r, "stone", 420, 0.12, 0.9, 1.2) * 0.9, slide * 1.3, suck(r, 0.17, 260, 1500, 0.8) * 1.3, at(mix(thud(0.3, 130, 55, 0.07) * 0.7, strike(r, "stone", 230, 0.25, 0.8, 2.0) * 0.8, gong(r, 147, 1.0, 0.45) * 0.8, rim(r, d, 440, [(0, 0), (0.06, 1), (d, 0)]) * 1.3, rim(r, d, 659, [(0, 0), (0.12, 0.7), (d, 0)]) * 0.7, shadow(r, 0.7, 380, [(0, 1), (0.7, 0)]) * 0.7), 0.15)), "deck")


@sound("champions/umbra_e")
def eclipse_step(r):
    # One long stride as a rolling shadow.
    return room(r, mix(thud(0.3, 130, 48, 0.09), shadow(r, 0.55, line(0.55, (0, 200), (0.12, 620), (0.55, 180)), [(0, 0.3), (0.12, 1), (0.55, 0)]) * 1.5, whoosh(r, 0.45, 160, 950, 0.3, 0.9, 0.9), rim(r, 0.45, 440, [(0, 0), (0.1, 0.8), (0.45, 0)]) * 0.5), "deck")


@sound("champions/umbra_e_stun", "hit")
def eclipse_step_hit(r):
    # He comes up under them: spikes of solid shadow.
    return room(r, mix(burst(r, 0.55, 150, 46, 0.12), strike(r, "stone", 190, 0.3, 0.9, 1.8), scatter(r, 0.2, [(0, 60), (0.2, 12)], lambda q: strike(q, "stone", q.uniform(260, 800), 0.12, 0.9, 1.5)) * 0.8, gong(r, 131, 0.7, 0.3) * 0.5), "deck")


@sound("champions/umbra_r", "ult")
def full_eclipse(r):
    # Fist up, and night goes up around the edge like a wall.
    d = 2.4
    wall = shadow(r, d, line(d, (0, 160), (0.4, 520), (d, 200)), [(0, 0.2), (0.35, 1), (1.2, 0.6), (d, 0)]) * 0.8
    slabs = mix(*[at(mix(strike(r, "stone", f, 0.3, 0.9, 2.2), thud(0.2, 140, 60, 0.05) * 0.6), t) for f, t in ((230, 0.0), (260, 0.14), (290, 0.26), (330, 0.36), (380, 0.44))])  # the dome shutting, piece by piece
    return room(r, mix(burst(r, 0.7, 120, 38, 0.16) * 0.7, slabs, wall, at(gong(r, 73.4, 2.2, 1.0), 0.10) * 1.2, at(rim(r, 2.3, 294, [(0, 0), (0.35, 1), (1.4, 0.6), (2.3, 0)]), 0.2) * 1.5, at(rim(r, 2.1, 587, [(0, 0), (0.6, 0.6), (2.1, 0)]), 0.3) * 1.3), "hangar", 0.22)


@sound("champions/umbra_passive", "soft")
def penumbra(r):
    return room(r, mix(shadow(r, 0.7, 330) * 0.9, gong(r, 131, 0.7, 0.25) * 0.6, rim(r, 0.6, 440) * 0.4), "deck")


@sound("bodies/umbra_loop", "loop", 1, True)
def eclipse_hum(r):
    d = 6.6
    return mix(shadow(r, d, 230, [(0, 1), (d, 1)]) * 0.5, rim(r, d, 196, [(0, 1), (d, 1)]) * 0.35, tone(np.full(n_of(d), 98.0)) * 0.10 * slow(r, d, 0.8, 0.5, 1.0))


@sound("champions/umbra_fall", "land")
def fall(r):
    # Down on both knees at 0.55 s, the sun flickers out, and he folds into the floor at 1.35 s.
    flick = rim(r, 1.2, 392, [(0, 1), (1.2, 0)]) * (np.sin(2 * math.pi * 9 * tt(1.2) / 1.6) > -0.2)
    return room(r, mix(lp(flick, 3000) * 0.8, at(mix(burst(r, 0.6, 120, 42, 0.13), strike(r, "stone", 170, 0.35, 0.8, 1.8)), 0.55), at(mix(thud(0.5, 100, 38, 0.14), strike(r, "stone", 140, 0.4, 0.6, 2.0), shadow(r, 0.8, line(0.8, (0, 500), (0.8, 130)), [(0, 1), (0.8, 0)]) * 1.2, gong(r, 65, 0.8, 0.3) * 0.6), 1.33)), "deck", 0.2)
