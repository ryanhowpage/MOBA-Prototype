"""Strafe: two guns that don't agree. The right one burns: a dull, wide bark
with flame in it. The left one is electric: a thin, dry snap with an arc on
it. Brass falls after both."""
from build import sound
from studio import *
from kits._pilots import *


def burning(r, k=1.0):
    """One round from the right gun."""
    f = r.uniform(0.94, 1.06)
    return mix(thud(0.17, 230 * f, 78, 0.04, 2.4) * 0.8, smack(r, 0.07, 300, 3200, 0.014) * 1.4, ignite(r, 0.2, 0.45) * 0.9, fire(r, 0.22, 0.4, [(0, 1), (0.22, 0)], 1.2) * 0.8) * k


def volt(r, k=1.0):
    """One round from the left gun."""
    f = r.uniform(0.94, 1.06)
    zap = tone(glide(0.09, 4800 * f, 900 * f, 0.6)) * decay(0.09, 0.022) * 0.7
    tear = np.sign(tone(np.full(n_of(0.15), 120.0 * f))) * bp(white(r, 0.15), 2200, 9500) * decay(0.15, 0.045) * 1.6
    return mix(hp(smack(r, 0.04, 2400, 11000, 0.005), 1200) * 1.4, zap, tear, strike(r, "steel", 1900 * f, 0.1, 0.9, 0.12) * 0.3) * k


def burst(r, round_, n=3, gap=0.062):
    return mix(*[at(round_(r, 1.0 - 0.1 * i), gap * i) for i in range(n)])


def mag(r, f=560):
    """A magazine slapped home."""
    return mix(strike(r, "plate", f, 0.14, 0.8, 0.25), at(strike(r, "steel", f * 2.7, 0.1, 0.9, 0.12), 0.035) * 0.6, thud(0.1, 190, 90, 0.025) * 0.7, smack(r, 0.03, 600, 5000, 0.006) * 0.6)


@sound("champions/strafe_attack", "attack", 3)
def right_gun(r):
    flame = fire(r, 0.34, 0.5, [(0, 0.3), (0.13, 1), (0.34, 0)], 1.4) * 0.9
    return room(r, mix(burst(r, burning), at(flame, 0.06), brass(r, 2, 0.24, 0.1) * 0.12), "tight")


@sound("champions/strafe_attack_left", "attack", 3)
def left_gun(r):
    crawl = hp(arc(r, 0.26, 0.2, [(0, 0.4), (0.12, 1), (0.26, 0)]), 700) * 0.8
    return room(r, mix(burst(r, volt), at(crawl, 0.12), brass(r, 2, 0.24, 0.1) * 0.12), "tight")


@sound("champions/strafe_attack_both", "attack", 3)
def both_guns(r):
    # Rounds taken in turn: bark, snap, bark, snap.
    r_, l_ = burst(r, burning), burst(r, volt)
    return room(r, mix(r_, at(l_, 0.031) * 0.9, at(fire(r, 0.3, 0.5, [(0, 1), (0.3, 0)], 1.0), 0.13) * 0.6, at(arc(r, 0.25, 0.5), 0.16) * 0.5, brass(r, 3, 0.26, 0.14) * 0.15), "tight")


@sound("champions/strafe_q")
def slide_step(r):
    # Boots grinding across the deck for 0.16 s; both mags drop and fresh ones go in.
    d = 0.42
    grind = mix(bp(white(r, d), 900, 5200) * slow(r, d, 60, 0.3, 1.0), bp(pink(r, d), 180, 900) * 1.4) * line(d, (0, 0), (0.02, 1), (0.18, 0.8), (d, 0))
    sparks = scatter(r, 0.3, [(0, 90), (0.3, 20)], lambda q: strike(q, "steel", q.uniform(2600, 6200), 0.04, 0.95, 0.05)) * 0.3
    return room(r, mix(grind * 1.1, sparks, fire(r, d, 0.4, [(0, 0.5), (0.1, 1), (d, 0)], 1.0) * 0.6, arc(r, 0.3, 0.4) * 0.35, whoosh(r, 0.3, 300, 1500, 0.3) * 0.7,
                       at(mag(r, 520), 0.2) * 0.8, at(mag(r, 640), 0.29) * 0.8), "deck")


@sound("champions/strafe_w")
def hot_mags(r):
    # Mags out at 0.03 s, new ones slam home at 0.2 s, then one gun lights and the other sparks.
    out = mix(strike(r, "steel", 1300, 0.1, 0.8, 0.12), at(strike(r, "plate", 700, 0.18, 0.6, 0.3), 0.12) * 0.5, at(strike(r, "plate", 760, 0.18, 0.6, 0.3), 0.16) * 0.4)
    light = mix(ignite(r, 0.4, 0.8) * 1.2, fire(r, 0.75, 0.7, [(0, 0.3), (0.08, 1), (0.75, 0)], 1.3))
    spark = arc(r, 0.6, 0.7, [(0, 1), (0.6, 0)]) * 0.8
    return room(r, mix(out * 0.8, at(mag(r, 430), 0.19) * 1.2, at(mag(r, 540), 0.23), at(light, 0.25), at(spark, 0.3), brass(r, 4, 0.35, 0.3) * 0.12), "deck")


@sound("champions/strafe_e")
def pin_down(r):
    # Braced, both guns together at 0.05 s: one heavy round of each kind.
    slug = mix(burning(r, 1.3), at(volt(r, 1.1), 0.012), blast(r, 0.6, 130, 44, 0.12) * 0.8, strike(r, "iron", 210, 0.3, 0.8, 0.35) * 0.5)
    chase = mix(burning(r, 0.7), at(volt(r, 0.7), 0.05), at(burning(r, 0.5), 0.1), at(volt(r, 0.5), 0.15))
    return room(r, mix(mag(r, 700) * 0.35, at(slug, 0.045) * 1.2, at(chase, 0.12) * 0.7, at(whoosh(r, 0.35, 1800, 500, 0.12), 0.06) * 0.5, brass(r, 5, 0.32, 0.4) * 0.16), "deck")


@sound("champions/strafe_e_impact", "hit", 2)
def pin_down_hit(r):
    # Fire on one side, a shock on the other, and heels plowing back.
    skid = bp(white(r, 0.3), 500, 3200) * slow(r, 0.3, 50, 0.3, 1.0) * line(0.3, (0, 1), (0.1, 0.8), (0.3, 0)) * 0.7
    return room(r, mix(smack(r, 0.08, 400, 7000, 0.013), thud(0.3, 170, 50, 0.08) * 1.1, ignite(r, 0.3, 0.6), arc(r, 0.32, 0.8) * 0.8, strike(r, "plate", 380, 0.2, 0.9, 0.3) * 0.5, at(skid, 0.04)), "deck")


@sound("champions/strafe_r", "ult")
def overclock(r):
    # Guns crossed until 0.19 s, flung wide by 0.3 s, and both let go: fire one side, lightning the other.
    wind = mix(motor(r, 0.32, glide(0.32, 30, 150), 3, 0.7, [(0, 0.3), (0.3, 1), (0.32, 0)]), arc(r, 0.3, 0.6, [(0, 0.1), (0.3, 1)]) * 0.5, fire(r, 0.32, 0.6, [(0, 0.1), (0.32, 1)]) * 0.6)
    turns = []
    for i in range(12):
        turns.append(at((burning if i % 2 == 0 else volt)(r, 1.0 - 0.04 * i), 0.3 + 0.055 * i))
    roar = fire(r, 1.3, 1.4, [(0, 0), (0.05, 1), (0.7, 0.7), (1.3, 0)], 1.3) * 0.8
    storm = arc(r, 1.1, 1.0, [(0, 1), (0.7, 0.6), (1.1, 0)]) * 0.55
    return room(r, mix(mag(r, 480), at(mag(r, 600), 0.06), wind, *turns, at(blast(r, 1.0, 110, 36, 0.25), 0.29), at(roar, 0.3), at(storm, 0.32), brass(r, 9, 0.6, 0.9) * 0.2), "hangar", 0.16)


@sound("champions/strafe_passive_tally", "soft")
def tally(r):
    # One round flicked up off the belt, and a notch scratched in the grip.
    scratch = sweep_filter(white(r, 0.09), glide(0.09, 2300, 4600), 2.0) * bell(0.09, 0.6) * 1.6
    return room(r, mix(strike(r, "steel", 3700, 0.3, 0.8, 0.35), at(scratch, 0.07), at(strike(r, "steel", 4400, 0.2, 0.8, 0.2), 0.17) * 0.6), "tight")


@sound("champions/strafe_passive_true_shot", "soft")
def true_shot(r):
    # Sixty on the grip: from now on the right gun goes through armor.
    return room(r, mix(mag(r, 460), at(ignite(r, 0.35, 0.7), 0.05), at(mix(strike(r, "bell", 660, 1.0, 0.8, 0.35), strike(r, "steel", 1980, 0.6, 0.9, 0.3) * 0.5), 0.06) * 0.7, at(fire(r, 0.6, 0.6, [(0, 1), (0.6, 0)]), 0.08) * 0.7), "deck")


@sound("champions/strafe_fall", "land")
def fall(r):
    # Both guns leave her hands and skid off from 0.3 s; one still burns, one still spits. She lands at 1.1 s.
    skid = bp(white(r, 0.6), 700, 3400) * slow(r, 0.6, 40, 0.2, 1.0) * line(0.6, (0, 0.8), (0.6, 0)) * 0.4
    guns = mix(mix(strike(r, "plate", 430, 0.3, 0.8, 0.35), strike(r, "steel", 1150, 0.2, 0.8, 0.2) * 0.5), at(mix(strike(r, "plate", 520, 0.3, 0.8, 0.3), strike(r, "steel", 1400, 0.2, 0.8, 0.2) * 0.5), 0.13), at(skid, 0.08))
    spit = arc(r, 0.8, 0.5, [(0, 1), (0.8, 0)]) * slow(r, 0.8, 9, 0, 1) * 0.6
    body = mix(thud(0.35, 130, 50, 0.08), cloth(r, 0.3, 0.9), strike(r, "plate", 300, 0.2, 0.5, 0.25) * 0.4)
    return room(r, mix(at(guns, 0.02), at(guns * 0.7, 0.42), at(spit, 0.45), at(fire(r, 0.8, 0.4, [(0, 0.8), (0.8, 0)], 1.4), 0.4) * 0.7, at(body, 1.08) * 1.2, brass(r, 5, 0.5, 0.8) * 0.2), "deck")
