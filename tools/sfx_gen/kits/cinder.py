"""Cinder: forearm blades hot enough to sing, embers, and a capsule coming in
too steep."""
from build import sound
from studio import *


def hot_blade(r, f=1480, d=0.55, ring=1.0):
    """White-hot steel drawn through air: it sings, and the note sags as the
    metal cools. Her signature."""
    t = tt(d)
    bend = 1 - 0.13 * (1 - np.exp(-t / 0.16))
    sing = sum(tone(f * m * bend, ph=r.uniform(0, 6)) * a * np.exp(-t / (0.16 * ring * m ** -0.5)) for m, a in ((1, 0.6), (1.006, 0.4), (2.76, 0.35), (5.4, 0.12)))
    hiss = sweep_filter(white(r, d), f * 2.6 * bend, 1.0) * np.exp(-t / 0.07) * 1.1
    return (sing * 0.6 + hiss) * np.minimum(1.0, t / 0.004)


def embers(r, d, rate=60, amp=None):
    """Sparks spitting."""
    def pop(q):
        f = q.uniform(1500, 6500)
        return bp(white(q, 0.02), f * 0.6, min(f * 1.6, 15000)) * decay(0.02, q.uniform(0.002, 0.006), 0.0002) * 2.6
    return scatter(r, d, rate, pop, amp or [(0, 1), (d, 0.1)], 0.6) * 0.6


def slash(r, d=0.16, lo=700, hi=3600, peak=0.45):
    return whoosh(r, d, lo, hi, peak, 1.5, 0.25)


@sound("attacks/cinder", "attack", 3)
def attack(r):
    f = 1480 * r.uniform(0.94, 1.08)
    cut_ = mix(smack(r, 0.05, 1500, 9000, 0.008), thud(0.16, 200, 90, 0.04) * 0.6)
    return room(r, mix(slash(r, 0.13), at(hot_blade(r, f, 0.35, 0.6), 0.02) * 0.9, at(cut_, 0.035), at(embers(r, 0.22, 70), 0.04) * 0.5), "tight")


@sound("champions/cinder_q")
def ember_slash(r):
    # Both blades in one flat sweep: 0.03 to 0.085 s.
    pair = mix(hot_blade(r, 1318, 0.8, 1.4), at(hot_blade(r, 1760, 0.7, 1.2), 0.03) * 0.8)
    arc = mix(slash(r, 0.24, 420, 2600, 0.35) * 1.2, at(ignite(r, 0.35, 0.7), 0.03))
    return room(r, mix(arc, at(pair, 0.03) * 0.9, at(embers(r, 0.7, 90), 0.06) * 0.8, at(fire(r, 0.6, 0.4, [(0, 1), (0.6, 0)]), 0.05) * 0.6), "deck")


@sound("champions/cinder_q_impact", "hit", 2)
def ember_slash_hit(r):
    return room(r, mix(smack(r, 0.06, 1300, 9000, 0.009), thud(0.2, 185, 74, 0.05) * 0.8, hot_blade(r, 990, 0.3, 0.5) * 0.6, at(embers(r, 0.45, 110), 0.02), at(fire(r, 0.45, 0.35, [(0, 0.9), (0.45, 0)]), 0.02) * 0.7), "tight")


@sound("champions/cinder_w")
def flashover(r):
    # Every trail goes up at once: the room's air catches, first in, then out.
    gulp = sweep_filter(pink(r, 0.09), glide(0.09, 400, 2600), 1.0) * line(0.09, (0, 0.2), (0.075, 1), (0.09, 0)) * 1.6
    blast = mix(ignite(r, 0.8, 1.7) * 1.4, smack(r, 0.1, 500, 7500, 0.02), burst(r, 0.6, 135, 48, 0.13) * 0.7)
    race = mix(*[at(ignite(r, 0.28, 0.5), 0.05 + 0.055 * i) * (0.85 - 0.09 * i) for i in range(6)])
    return room(r, mix(gulp, at(blast, 0.045), at(race, 0.05) * 0.8, at(fire(r, 1.1, 0.9, [(0, 1), (0.3, 0.7), (1.1, 0)], 2.2), 0.06) * 0.9, at(hot_blade(r, 2200, 0.8, 1.5), 0.05) * 0.35), "deck")


@sound("champions/cinder_e")
def re_entry(r):
    # Tucked into a ball: air tearing round something blunt, gone in 0.25 s.
    d = 0.62
    f = line(d, (0, 700), (0.1, 2500), (d, 420))
    tear = sweep_filter(white(r, d), f * slow(r, d, 38, 0.6, 1.4), 1.0) * slow(r, d, 45, 0.35, 1.0) * line(d, (0, 0), (0.05, 1), (0.25, 0.8), (d, 0)) * 1.8
    jets = mix(ignite(r, 0.22, 0.6), at(ignite(r, 0.2, 0.5), 0.03) * 0.7)
    return room(r, mix(jets, tear, fire(r, d, 0.5, [(0, 0.4), (0.1, 1), (d, 0)], 1.5) * 0.6, at(embers(r, 0.45, 60), 0.12) * 0.7), "deck")


@sound("champions/cinder_r", "ult")
def burnout(r):
    # Lifts off on her heels at 0.09 s and crosses twelve meters by 0.45 s; the deck burns behind her.
    light = mix(ignite(r, 0.35, 1.0) * 1.1, smack(r, 0.06, 700, 8000, 0.012) * 0.8, thud(0.3, 170, 56, 0.08))
    d = 0.8
    t = tt(d)
    f = glide(d, 330, 1250, 0.7)
    jet = (sweep_filter(white(r, d), f * 2.4 * slow(r, d, 30, 0.8, 1.2), 1.1) * 1.6 + drive(tone(f * slow(r, d, 24, 0.97, 1.03), shape="saw"), 2.0) * 0.35) * line(d, (0, 0), (0.09, 0.8), (0.4, 1), (d, 0))
    sing = mix(hot_blade(r, 1318, 1.4, 3.0), hot_blade(r, 1975, 1.3, 2.6) * 0.7)
    wake = fire(r, 1.8, 1.1, [(0, 0), (0.3, 0.7), (0.5, 1), (1.8, 0)], 2.0)
    return room(r, mix(light, jet, at(sing, 0.36) * 0.75, wake * 0.9, at(embers(r, 1.4, [(0, 110), (1.4, 12)]), 0.3) * 0.7), "hangar", 0.16)


@sound("champions/cinder_r_impact", "hit", 2)
def burnout_hit(r):
    return room(r, mix(hot_blade(r, 1108, 0.7, 1.3), smack(r, 0.08, 900, 9000, 0.013), burst(r, 0.5, 155, 50, 0.11) * 0.8, at(ignite(r, 0.45, 1.0), 0.015) * 0.9, at(embers(r, 0.7, 120), 0.02) * 0.8), "deck")


@sound("bodies/cinder_loop", "loop", 1, True)
def ember_loop(r):
    # The crest down her back: small quick flames and spitting sparks.
    d = 6.6
    return mix(fire(r, d, 0.25, None, 1.6) * 0.9, embers(r, d, 9, [(0, 0.5), (d, 0.5)])[:n_of(d)] * 0.3, tone(np.full(n_of(d), 740.0) * slow(r, d, 2, 0.996, 1.004)) * slow(r, d, 1, 0.0, 0.035))


@sound("champions/cinder_fall", "land")
def fall(r):
    # The crest snaps off shard by shard, she falls at 1 s, and the heat goes out of her.
    shards_ = mix(*[at(mix(strike(r, "glass", 1500 * 0.88 ** i, 0.3, 0.8, 0.2), embers(r, 0.1, 80) * 0.6), 0.16 + 0.13 * i) * 0.4 for i in range(5)])
    down = mix(thud(0.35, 145, 58, 0.09) * 1.2, strike(r, "plate", 310, 0.4, 0.7, 0.4) * 0.6, hot_blade(r, 990, 0.8, 1.6) * 0.5, cloth(r, 0.2, 0.4) * 0.5)
    quench = (gas(r, 1.1, 3600, 0.8, [(0, 1), (0.3, 0.5), (1.1, 0)], 0.6) * 0.45 + fire(r, 1.1, 0.4, [(0, 0.8), (1.1, 0)], 2.0) * 0.6)
    ticks = scatter(r, 0.7, [(0, 26), (0.7, 5)], lambda q: strike(q, "steel", q.uniform(1800, 3200), 0.05, 0.7, 0.05), None, 0.4) * 0.35
    return room(r, mix(shards_, at(down, 1.02), at(quench, 1.02), at(ticks, 1.15)), "deck")
