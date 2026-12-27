"""Oort: an ice hauler. Boulders of old comet ice knocking together, packed snow, skate blades and a frozen tow chain."""
from build import sound
from studio import *


def lump(r, f=250, d=0.4):
    """Two boulders of old ice touching: dense and hollow, hardly a ring."""
    return mix(strike(r, "stone", f, d, 0.7, 2.4), strike(r, "ice", f * 1.4, d, 0.6, 0.5) * 0.6, thump(0.14, 170, 80, 0.04) * 0.7, bp(white(r, 0.02), 1500, 7000) * decay(0.02, 0.003, 0.0003) * 0.7)


def snow(r, d, amp=None, rate=150, f=900):
    """Packed snow giving way: hundreds of dull little crunches."""
    grains = scatter(r, d, rate, lambda q: bp(white(q, 0.03), f * q.uniform(0.3, 0.8), f * q.uniform(1.6, 3.6)) * decay(0.03, 0.008, 0.002) * 1.5, None, 0.6)[:n_of(d)]
    return (grains * 0.6 + bp(pink(r, d), 150, 1100) * slow(r, d, 26, 0.1, 0.8)) * line(d, *(amp or [(0, 0), (0.02, 1), (d, 0)]))


def blade(r, d, amp=None):
    """A skate cutting a long line: a bright scrape with the hollow ice singing under it."""
    cut_ = sweep_filter(white(r, d), line(d, (0, 2400), (d * 0.3, 3800), (d, 1900)) * slow(r, d, 22, 0.9, 1.1), 2.0) * slow(r, d, 34, 0.5, 1.0) * 1.5
    sing = sum(tone(np.full(n_of(d), f) * slow(r, d, 4, 0.985, 1.015)) for f in (311.0, 508.0, 747.0)) * 0.13
    return (cut_ + sing) * line(d, *(amp or [(0, 0), (d * 0.15, 1), (d, 0)]))


def tow(r, d, rate=40, amp=None):
    """The tow chain, stiff with frost."""
    return chain(r, d, rate, 1350, 1.5, amp, 0.25)


def cold(r, d, amp=None):
    """The wind at the edge of the system: low, wide, empty."""
    x = sweep_filter(pink(r, d), slow(r, d, 1.2, 180, 520), 2.2) * 1.6 + lp(pink(r, d), 140) * 1.4
    return x * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


@sound("attacks/oort", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.18, 220, 950, 0.45, 1.0, 0.6) * 0.8, lump(r, 300, 0.25) * 0.9, snow(r, 0.12) * 0.6), "deck")


@sound("attacks/hit_oort", "hit", 2)
def hit(r):
    return room(r, mix(lump(r, 340, 0.2), snow(r, 0.16, None, 220) * 0.9), "tight")


@sound("champions/oort_q")
def fling_shard(r):
    # Whipped flat from behind her hip, let go at 0.045 s, and it tumbles away.
    d = 0.6
    tumble = whoosh(r, d, 260, 1150, 0.22, 1.5, 0.8) * (0.55 + 0.45 * tone(np.full(n_of(d), 11.0)))
    return room(r, mix(snow(r, 0.14) * 0.8, at(mix(lump(r, 215, 0.4) * 1.1, ice_crack(r, 0.05, 700, 1.5, 4) * 1.0), 0.04), at(tumble, 0.03) * 1.1, at(snow(r, 0.4, [(0, 0.8), (0.4, 0)], 90), 0.08) * 0.5), "deck")


@sound("champions/oort_q_impact", "hit", 2)
def shard_hit(r):
    return room(r, mix(lump(r, 185, 0.5) * 1.2, snow(r, 0.35, None, 240, 1100) * 1.0, thump(0.32, 145, 46, 0.09), at(mix(lump(r, 330, 0.2), at(lump(r, 390, 0.2), 0.06) * 0.7), 0.09) * 0.4), "deck")


@sound("champions/oort_w")
def lend_belt(r):
    # Both hands offered out; three boulders swing off her orbit, one after another, on the tow chain.
    go = mix(*[at(mix(lump(r, 230 * 1.14 ** i, 0.3), whoosh(r, 0.28, 220, 800, 0.4, 1.2, 0.7) * 0.7), 0.05 + 0.11 * i) * (1.0 - 0.13 * i) for i in range(3)])
    return room(r, mix(tow(r, 0.55, [(0, 50), (0.55, 25)], [(0, 0.4), (0.2, 1), (0.55, 0.2)]) * 0.7, go, at(blade(r, 0.4, [(0, 0), (0.2, 1), (0.4, 0)]), 0.12) * 0.7, at(strike(r, "iron", 200, 0.5, 0.7, 0.3), 0.42) * 0.8, cloth(r, 0.25, 1.0) * 0.5), "deck")


@sound("champions/oort_e")
def glide_(r):
    # One push off the left blade, a long stroke, and the deck freezing behind her.
    crust = scatter(r, 0.8, [(0, 20), (0.25, 60), (0.8, 10)], lambda q: strike(q, "ice", q.uniform(900, 2400), 0.09, 0.9, 0.3), [(0, 0.3), (0.3, 1), (0.8, 0.2)], 0.5) * 0.35
    return room(r, mix(snow(r, 0.16, None, 260, 1200) * 1.1, thump(0.2, 150, 62, 0.06) * 0.8, blade(r, 0.62) * 1.2, at(blade(r, 0.35), 0.34) * 0.5, crust, whoosh(r, 0.5, 200, 850, 0.35) * 0.6), "deck")


@sound("champions/oort_r", "ult")
def heliopause(r):
    # Arms thrown wide; tall ice comes up, a wave of snow rolls out, and eight boulders take their places round the ring.
    d = 2.4
    up = mix(thump(0.4, 130, 44, 0.11) * 0.8, ice_crack(r, 0.25, 420, 2.0, 12) * 0.7, lump(r, 130, 0.7) * 1.0)
    ring = mix(*[at(lump(r, 165 * 1.075 ** i, 0.4), 0.24 + 0.085 * i) * (1.5 - 0.06 * i) for i in range(8)])
    wave = snow(r, 1.1, [(0, 0), (0.12, 1), (1.1, 0)], 260, 800) * 1.0
    pull = groan(r, 0.9, glide(0.9, 30, 58), 0.7, [(0, 0), (0.2, 1), (0.9, 0)], (130, 280, 610)) * 0.7
    return room(r, mix(whoosh(r, 0.12, 120, 520, 0.8) * 0.5, at(up, 0.08), ring, at(wave, 0.1), pull, at(cold(r, d - 0.1, [(0, 0), (0.9, 1), (1.4, 0.8), (d - 0.1, 0)]), 0.1) * 0.6, tow(r, 0.5, 40) * 0.4), "hangar", 0.2)


@sound("champions/oort_passive_belt_break", "soft", 2)
def belt_break(r):
    # A shard takes the shot for somebody and is gone.
    return room(r, mix(lump(r, 260, 0.4) * 1.1, ice_crack(r, 0.14, 850, 1.5, 9) * 0.8, at(shards(r, 0.35, [(0, 60), (0.35, 6)], 1500), 0.03) * 0.6), "deck")


@sound("champions/oort_passive_belt_grow", "soft")
def belt_grow(r):
    return room(r, mix(*[at(mix(lump(r, 280 * 1.09 ** i, 0.25), strike(r, "ice", 520 * 1.09 ** i, 0.3, 0.6, 0.8) * 0.4), 0.05 * i) * (0.6 + 0.07 * i) for i in range(6)], snow(r, 0.3) * 0.4), "deck")


@sound("champions/oort_passive_belt_lend", "soft")
def belt_lend(r):
    # They arrive round the ally and settle.
    return room(r, mix(*[at(lump(r, f, 0.3), 0.08 * i) for i, f in enumerate((330, 294, 262))], at(tow(r, 0.25, 40, [(0, 1), (0.25, 0.1)]), 0.12) * 0.5, at(strike(r, "ice", 440, 0.6, 0.5, 1.0), 0.17) * 0.4), "deck")


@sound("champions/oort_fall", "land")
def fall(r):
    # The crest icicles snap off (from 0.25 s), then she goes straight down in a heap at 0.7 s and the ice fist lands at 1.05 s.
    crest = mix(*[at(mix(ice_crack(r, 0.03, 1500 + 250 * i, 1.0, 3), at(strike(r, "ice", 1300 + 200 * i, 0.3, 0.9, 0.8), 0.22) * 0.8), 0.2 + 0.15 * i) * 0.35 for i in range(4)])
    return room(r, mix(crest, tow(r, 0.9, [(0, 8), (0.7, 45), (0.9, 10)]) * 0.6, at(mix(snow(r, 0.35, None, 240) * 1.0, thump(0.42, 125, 44, 0.12), cloth(r, 0.35, 1.0) * 0.9), 0.68), at(mix(lump(r, 140, 0.8) * 1.2, thump(0.35, 130, 46, 0.1), ice_crack(r, 0.1, 620, 1.5, 6) * 0.5), 1.03), at(lump(r, 175, 0.4), 1.2) * 0.4, at(cold(r, 0.9), 0.6) * 0.4), "cave", 0.15)
