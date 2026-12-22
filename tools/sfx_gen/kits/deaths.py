"""The two beats of every Voyager's death (visuals/voyager_moments.gd DEATHS).

"fall" plays as the Voyager is struck down, "gone" 1.35 s later as the body
vanishes. A Voyager's own body and gear hitting the deck is champions/<id>_fall.
Every fall starts with the same blow and the same suit losing power, so a
death is known at once; what follows is the way this one dies."""
from build import sound
from studio import *

G = 1.35  # VoyagerMoments.BODY_GONE


def struck(r, x, low=1.0):
    """The blow every death shares: a deep hit on armor, and the suit's fans
    and pumps running down behind it."""
    d = 0.75
    down = motor(r, d, line(d, (0, 62), (0.15, 40), (d, 9)), 3, 0.35, [(0, 0), (0.03, 1), (0.3, 0.7), (d, 0)])
    blow = mix(thump(0.45, 135, 46, 0.12), strike(r, "plate", 205, 0.4, 0.55, 0.5) * 0.5, smack(r, 0.05, 350, 3600, 0.01) * 0.7)
    return room(r, mix(blow * 0.95 * low, at(lp(down, 1800) * 0.5, 0.03), x * 1.5), "deck", 0.12)


def pieces(r, d, f=700, rate=None, amp=None):
    """Armor coming apart and landing around the body."""
    return scatter(r, d, rate or [(0, 34), (0.2, 16), (d, 4)], lambda q: strike(q, q.choice(["plate", "steel"]), f * q.uniform(0.6, 2.6), 0.2, 0.8, 0.22),
                   amp or [(0, 1), (d, 0.3)], 0.5) * 0.6


@sound("moments/death_shatter_fall", -11.5)
def shatter_fall(r):  # cracks run through the hull
    return struck(r, mix(at(ice_crack(r, 0.3, 1100, 1.2, 9), 0.05) * 0.6, at(strike(r, "glass", 1350, 0.5, 0.8, 0.4), 0.09) * 0.25))


@sound("moments/death_shatter_gone", -11.5)
def shatter_gone(r):  # it bursts, and the pieces rain down
    return room(r, mix(smack(r, 0.08, 400, 8000, 0.015), thump(0.3, 150, 55, 0.08) * 0.8, strike(r, "glass", 820, 0.6, 0.95, 0.5) * 0.6,
                       at(shards(r, 0.75, [(0, 80), (0.75, 8)], 1700, None, 0.9, "glass"), 0.03) * 1.3, at(pieces(r, 0.5, 900), 0.12) * 0.7), "deck")


@sound("moments/death_implode_fall", -11.5)
def implode_fall(r):  # the hull starts to buckle inward
    return struck(r, at(mix(groan(r, 0.8, glide(0.8, 34, 60), 0.7, [(0, 0.2), (0.3, 1), (0.8, 0.1)], (120, 290, 610)) * 0.6, gravity(r, 0.8, 44) * 0.3), 0.1))


@sound("moments/death_implode_gone", -11.5)
def implode_gone(r):  # pulled into one point, crushed at 0.4 s
    crush = mix(thump(0.4, 170, 38, 0.1), strike(r, "iron", 160, 0.5, 0.9, 0.3), smack(r, 0.05, 300, 5000, 0.01), pieces(r, 0.16, 500, 90) * 0.7)
    return room(r, mix(suck(r, 0.4, 130, 1700, 2.2) * 1.4, at(crush, 0.395)), "deck")


@sound("moments/death_burnout_fall", -11.5)
def burnout_fall(r):  # flame gutters out of the joints
    return struck(r, at(fire(r, 1.0, 0.6, [(0, 0), (0.08, 1), (0.5, 0.6), (0.62, 0.9), (1.0, 0)], 2.2), 0.06) * 0.75)


@sound("moments/death_burnout_gone", -12.0)
def burnout_gone(r):  # the last fuel catches, then only cinders and smoke
    return room(r, mix(ignite(r, 0.6, 0.9) * 1.1, at(fire(r, 1.2, 0.5, [(0, 0.8), (0.3, 0.4), (1.2, 0)], 3.0), 0.05) * 0.7,
                       at(gas(r, 1.0, 1500, 0.6, [(0, 0), (0.15, 0.5), (1.0, 0)], 0.6), 0.2) * 0.22), "deck")


@sound("moments/death_short_fall", -12.0)
def short_fall(r):  # wiring sputters the whole way down
    amp = [(0, 1), (0.2, 0.3), (0.32, 0.9), (0.5, 0.15), (0.75, 0.8), (0.85, 0.1), (1.15, 0.6), (G - 0.05, 0)]
    return struck(r, at(arc(r, G - 0.05, 0.8, amp), 0.03) * 0.6)


@sound("moments/death_short_gone", -11.5)
def short_gone(r):  # the main bus blows
    return room(r, mix(smack(r, 0.06, 700, 9000, 0.012), arc(r, 0.4, 1.4, [(0, 1), (0.12, 0.7), (0.4, 0)]), thump(0.25, 160, 60, 0.06),
                       at(pieces(r, 0.4, 1300, [(0, 40), (0.4, 6)]), 0.08) * 0.4, at(gas(r, 0.8, 2100, 0.6, [(0, 0.7), (0.8, 0)]), 0.1) * 0.2), "deck")


@sound("moments/death_ascend_fall", -12.0)
def ascend_fall(r):  # three bells, far off
    return struck(r, mix(*[at(strike(r, "bell", f, 0.9, 0.25, 0.4), 0.15 + 0.22 * i) * 0.4 for i, f in enumerate((392, 494, 587))]))


@sound("moments/death_ascend_gone", -12.0)
def ascend_gone(r):  # a light lifts off the body and climbs away
    d = 1.3
    air = whoosh(r, d, 260, 1500, 0.55, 1.4, 0.4, 1.2) * 0.45
    choir = swell(r, d, (392, 587, 784), [(0, 0), (0.25, 1), (0.8, 0.7), (d, 0)], 1700)
    return room(r, mix(air, choir * 0.8, shimmer(r, d, (1175, 1568, 1976), [(0, 0.4), (0.6, 1), (d, 0)], 20, "bell") * 0.6, strike(r, "bell", 784, 1.2, 0.3, 0.5) * 0.35), "hangar")


@sound("moments/death_freeze_fall", -11.5)
def freeze_fall(r):  # frost creeps over the armor and tightens
    creep = scatter(r, 1.0, [(0, 30), (0.6, 110), (1.0, 40)], lambda q: strike(q, "ice", q.uniform(1300, 5200), 0.06, 0.9, 0.35), [(0, 0.4), (0.7, 1), (1.0, 0.4)], 0.5)
    return struck(r, mix(at(creep, 0.08) * 0.55, at(groan(r, 0.9, 46, 0.7, None, (240, 560, 1300)), 0.2) * 0.35))


@sound("moments/death_freeze_gone", -11.5)
def freeze_gone(r):  # the frozen body breaks
    return room(r, mix(ice_crack(r, 0.3, 700, 1.4, 16) * 1.1, thump(0.3, 140, 50, 0.08) * 0.8, ice_chirp(r, 0.3, 6000, 380, 0.09) * 0.35,
                       at(shards(r, 0.9, [(0, 60), (0.9, 6)], 2300), 0.05)), "cave", 0.16)


@sound("moments/death_scatter_fall", -11.5)
def scatter_fall(r):  # the first few pieces come loose
    return struck(r, at(pieces(r, 0.55, 1000, [(0, 16), (0.55, 6)]), 0.1) * 0.8)


@sound("moments/death_scatter_gone", -11.5)
def scatter_gone(r):  # everything it was carrying flies off to both sides
    return room(r, mix(whoosh(r, 0.45, 300, 1700, 0.25, 1.0, 0.6), at(whoosh(r, 0.5, 260, 1300, 0.3, 1.0, 0.6), 0.07) * 0.8, thump(0.2, 150, 70, 0.05) * 0.7,
                       at(pieces(r, 0.6, 1100, [(0, 70), (0.6, 8)]), 0.03) * 0.9), "deck")


@sound("moments/death_spiral_fall", -12.0)
def spiral_fall(r):  # air starts to turn around the body
    d = 1.15
    turn = sweep_filter(pink(r, d), 300 + 700 * (0.5 + 0.5 * np.sin(np.cumsum(glide(d, 2.5, 8)) / SR * 2 * np.pi)), 1.6) * line(d, (0, 0), (0.6, 1), (d, 0.2)) * 2.2
    return struck(r, at(turn, 0.1) * 0.7)


@sound("moments/death_spiral_gone", -11.5)
def spiral_gone(r):  # a whirlwind takes it, and a bell rings at the top (0.75 s)
    d = 0.95
    f = glide(d, 330, 1300) * (1 + 0.55 * np.sin(np.cumsum(glide(d, 7, 16)) / SR * 2 * np.pi))
    wind = sweep_filter(pink(r, d), f, 1.7) * line(d, (0, 0.2), (0.1, 0.8), (0.75, 1), (d, 0)) * 2.4
    top = mix(strike(r, "bell", 659, 0.9, 0.5, 0.35), strike(r, "bell", 988, 0.7, 0.4, 0.3) * 0.6)
    return room(r, mix(wind, bp(pink(r, d), 90, 260) * bell(d, 0.6) * 1.2, at(top, 0.75) * 0.55), "deck")


@sound("moments/death_crater_fall", -11.0)
def crater_fall(r):  # it goes down like a dropped engine
    return struck(r, mix(thump(0.7, 105, 34, 0.24, 2.0) * 1.1, strike(r, "iron", 92, 0.7, 0.7, 0.35) * 0.6, at(rubble(r, 0.6, 330), 0.03)), 0.6)


@sound("moments/death_crater_gone", -12.0)
def crater_gone(r):  # the deck gives way and settles
    d = 1.4
    return room(r, mix(groan(r, d, glide(d, 44, 22), 0.8, [(0, 0.4), (0.2, 1), (d, 0)], (95, 230, 480)) * 0.8, lp(pink(r, d), 190, 3) * line(d, (0, 0), (0.12, 1), (d, 0)) * 2.2,
                       thump(0.5, 90, 36, 0.15) * 0.8, at(rubble(r, 0.9, 380, [(0, 40), (0.9, 4)]), 0.05) * 0.7), "deck")


@sound("moments/death_detonate_fall", -12.0)
def detonate_fall(r):  # the core runs away: a clicking counter that speeds up
    ticks, t, gap = [], 0.12, 0.27
    while t < G - 0.08:
        ticks.append(at(mix(strike(r, "steel", 1500 + 500 * t, 0.07, 0.9, 0.05), strike(r, "plate", 700, 0.06, 0.8, 0.1) * 0.6) * (0.5 + 0.4 * t), t))
        t, gap = t + gap, max(0.055, gap * 0.8)
    run = motor(r, 1.2, glide(1.2, 16, 95, 1.6), 3.5, 0.6, [(0, 0), (0.4, 0.3), (1.1, 1), (1.2, 0.7)])
    return cut(struck(r, mix(at(run, 0.12) * 0.55, *ticks)), G + 0.1, 0.05)


@sound("moments/death_detonate_gone", -10.5)
def detonate_gone(r):  # and it goes
    return room(r, mix(smack(r, 0.06, 300, 7000, 0.014) * 0.9, boom(r, 1.1, 110, 32, 0.32) * 1.1, fire(r, 0.7, 1.6, [(0, 1), (0.15, 0.7), (0.7, 0)], 1.5) * 0.7,
                       at(pieces(r, 0.8, 620, [(0, 50), (0.8, 6)]), 0.08) * 0.6), "hangar", 0.18)


@sound("moments/death_glitch_fall", -12.0)
def glitch_fall(r):  # the suit's systems stutter and drop out
    out = []
    for _ in range(6):
        w = r.uniform(0.03, 0.08)
        b = np.sign(tone(r.uniform(140, 620), w)) * 0.35 + arc(r, w, 0.5, [(0, 1), (w, 1)]) * 0.5
        out.append(at(cut(lp(b, 3200), w, 0.003), r.uniform(0.05, 0.75)))
    return struck(r, mix(*out) * 0.8)


@sound("moments/death_glitch_gone", -12.0)
def glitch_gone(r):  # torn away in slices
    out, t = [thump(0.18, 150, 65, 0.04) * 0.7], 0.0
    while t < 0.42:
        w = r.uniform(0.015, 0.05)
        s = bp(white(r, w), 500 + 2500 * t, 5200) * 1.1 + np.sign(tone(r.uniform(90, 900), w)) * 0.3
        out.append(at(cut(lp(s, 5200), w, 0.002) * (1 - 1.6 * t), t))
        t += w + r.uniform(0.004, 0.03)
    return room(r, mix(*out, at(strike(r, "steel", 1900, 0.2, 0.7, 0.08), 0.4) * 0.3), "tight")


@sound("moments/death_dissolve_fall", -12.0)
def dissolve_fall(r):  # it blows away like sand on a wind, all the way down
    d = 1.25
    sand = scatter(r, d, 240, lambda q: bp(white(q, 0.012), 1400, 6500) * decay(0.012, 0.003), [(0, 0.2), (0.6, 1), (d, 0.5)], 0.4)[:n_of(d)]
    wind = sweep_filter(pink(r, d), 420 * slow(r, d, 3, 0.7, 1.9), 1.0) * line(d, (0, 0), (0.5, 1), (d, 0.4)) * 1.7
    return struck(r, at(mix(sand * 0.45, wind), 0.08) * 0.75)


@sound("moments/death_dissolve_gone", -12.0)
def dissolve_gone(r):  # the last of it goes in one gust
    d = 0.85
    sand = scatter(r, d, [(0, 420), (d, 60)], lambda q: bp(white(q, 0.012), 1200, 6000) * decay(0.012, 0.003), [(0, 1), (d, 0)], 0.4)[:n_of(d)]
    return room(r, mix(whoosh(r, d, 280, 1200, 0.22, 0.9, 0.7, 1.3) * 1.1, sand * 0.55, cloth(r, 0.4, 0.9) * 0.6), "deck")


@sound("moments/death_eclipse_fall", -12.0)
def eclipse_fall(r):  # the light drains out: everything sinks toward the dark
    d = G - 0.02
    drain = sweep_filter(pink(r, d), glide(d, 1500, 110), 1.8) * line(d, (0, 0.25), (1.0, 1), (d, 0.9)) * 2.0
    low = gravity(r, d, 41, [(0, 0), (0.9, 1), (d, 0.8)]) * 0.55
    return struck(r, cut(mix(drain, low), d, 0.12) * 0.75)


@sound("moments/death_eclipse_gone", -11.5)
def eclipse_gone(r):  # the dark closes, one cold bell
    return room(r, mix(thump(0.6, 100, 36, 0.2), strike(r, "bell", 233, 1.1, 0.5, 0.3) * 0.7, suck(r, 0.09, 200, 2200, 1.0) * 0.6,
                       at(whoosh(r, 0.5, 240, 1000, 0.2, 1.1, 0.5), 0.06) * 0.6), "hangar")


@sound("moments/death_beacon_fall", -12.0)
def beacon_fall(r):  # the suit's distress beacon: two real pips
    pip = lambda: lp(np.sign(tone(780, 0.11)) * 0.5 + tone(1560, 0.11) * 0.3, 2600) * line(0.11, (0, 0), (0.006, 1), (0.095, 1), (0.11, 0))
    return struck(r, mix(at(pip(), 0.3) * 0.55, at(pip(), 0.72) * 0.55, at(bp(white(r, 0.75), 900, 3000) * line(0.75, (0, 0.6), (0.75, 0.2)), 0.18) * 0.08))


@sound("moments/death_beacon_gone", -11.5)
def beacon_gone(r):  # a flare goes up
    d = 0.9
    return room(r, mix(ignite(r, 0.35, 0.5), at(gas(r, d, glide(d, 1500, 4200), 0.9, [(0, 1), (0.3, 0.6), (d, 0)], 0.5), 0.03) * 0.5, whoosh(r, 0.7, 300, 1900, 0.35, 1.3, 0.5) * 0.7,
                       at(fire(r, 0.7, 0.3, [(0, 0.6), (0.7, 0)], 3.0), 0.1) * 0.5), "hangar")
