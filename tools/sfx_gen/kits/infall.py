"""Infall: a diver hung over a black hole. Hot gas that turns round her, and every note falling as it stretches."""
from build import sound
from studio import *


def disc_gas(r, d, turns=1.6, amp=None, hot=1.0):
    """Her disc: a low rush of gas that comes round brighter on one side."""
    t = tt(d)
    near = 0.5 + 0.5 * np.sin(2 * math.pi * turns * t - 0.6)
    low = bp(pink(r, d), 90, 420) * (0.6 + 0.4 * near)
    bright = bp(pink(r, d), 700, 3600) * near ** 2 * 0.55 * hot
    return mix(low * 1.3, bright, bp(white(r, d), 3000, 7000) * near ** 3 * 0.10 * hot) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def falling(r, d, f=392, to=0.4, amp=None, late=1.8):
    """Her own sound: a note leaving for the horizon, lower and slower all the way."""
    f = glide(d, f, f * to, late)
    beat = 0.75 + 0.25 * np.sin(2 * math.pi * np.cumsum(line(d, (0, 11), (d, 2.5))) / SR)
    x = tone(f) + 0.55 * tone(f * 1.504, ph=1.0) + 0.3 * tone(f * 2.01, ph=2.0)
    return x * beat * 0.5 * line(d, *(amp or [(0, 0), (0.02, 1), (d * 0.5, 0.6), (d, 0)]))


def rip(r, d, amp=None):
    """Heavy cloth torn along a seam: threads letting go faster and faster."""
    threads = scatter(r, d, [(0, 60), (d, 240)], lambda q: bp(white(q, 0.012), 900, 6500) * decay(0.012, 0.0025, 0.0003), None, 0.8)
    body = sweep_filter(pink(r, d), glide(d, 700, 3000), 1.4) * slow(r, d, 70, 0.1, 1.0)
    return mix(threads * 1.1, body * 0.9)[:n_of(d)] * line(d, *(amp or [(0, 1), (d * 0.8, 0.9), (d, 0)]))


@sound("champions/infall_attack", "attack")
@sound("attacks/infall", "attack", 3)
def attack(r):
    # A gloved fist with a wisp of the disc behind it.
    return room(r, mix(whoosh(r, 0.24, 280, 1500, 0.3, 1.1, 0.5) * 0.8, disc_gas(r, 0.34, 3.0, [(0, 0.2), (0.08, 1), (0.34, 0)]) * 1.1,
                       at(mix(thump(0.18, 165, 64, 0.05), falling(r, 0.22, r.choice([330, 349, 370]), 0.6) * 0.5), 0.06)), "tight")


@sound("champions/infall_q")
def tear_off(r):
    # The strip tears loose, sweeps across her, and hisses out.
    hiss = gas(r, 0.75, 3000, 0.6, [(0, 0), (0.05, 1), (0.75, 0)], 0.5)
    return room(r, mix(rip(r, 0.24) * 1.2, at(mix(whoosh(r, 0.32, 260, 2300, 0.4, 1.0, 0.7) * 1.2, thump(0.3, 150, 58, 0.08) * 0.8), 0.16), at(hiss * 0.7, 0.26), at(falling(r, 0.6, 330, 0.5), 0.2) * 0.4), "deck")


@sound("champions/infall_q_impact", "hit", 2)
def tear_hit(r):
    return room(r, mix(smack(r, 0.05, 700, 6000, 0.01), gas(r, 0.4, 2300, 0.7, [(0, 1), (0.4, 0)], 0.6) * 0.8, thump(0.22, 160, 62, 0.06), rip(r, 0.09) * 0.6), "deck")


@sound("champions/infall_w")
def slow_clock(r):
    # One tick of a brass clock, pulled out until you hear its teeth.
    d = 1.35
    tick = mix(strike(r, "steel", 1760, 0.12, 0.95, 0.3), strike(r, "wood", 520, 0.1, 0.9, 0.5))
    f = glide(d, 1180, 118, 0.55)
    teeth = np.sign(tone(glide(d, 95, 7, 0.6))) * 0.5 + 0.5
    long = (tone(f) + 0.5 * tone(f * 2.76) + bp(pink(r, d), 200, 1200) * 0.4) * (0.35 + 0.65 * lp(teeth, 900)) * line(d, (0, 1), (0.25, 0.7), (d, 0))
    return room(r, mix(tick * 1.4, at(long * 0.55, 0.02), at(disc_gas(r, 1.1, 0.7, [(0, 0.6), (1.1, 0)], 0.4), 0.05) * 0.7, at(thump(0.6, 92, 40, 0.18), 0.03) * 0.7), "cave", 0.2)


@sound("champions/infall_e")
def drop_in(r):
    # Tips over and goes: a whistle that falls with her.
    d = 0.5
    whistle = tone(glide(d, 1240, 310, 1.3)) * (0.8 + 0.2 * np.sin(2 * math.pi * 13 * tt(d))) * line(d, (0, 0), (0.03, 0.8), (0.4, 1), (d, 0))
    return room(r, mix(whistle * 0.6, sweep_filter(pink(r, d), glide(d, 2600, 500), 1.3) * line(d, (0, 0), (0.05, 0.6), (0.42, 1), (d, 0)) * 1.2, cloth(r, 0.25, 1.0) * 0.6, falling(r, d, 247, 0.4) * 0.6), "deck")


@sound("champions/infall_e_land", "land")
def drop_land(r):
    return room(r, mix(thump(0.6, 120, 36, 0.15) * 1.4, smack(r, 0.07, 300, 4200, 0.014), rubble(r, 0.6, 380) * 0.6, disc_gas(r, 0.7, 2.0, [(0, 1), (0.7, 0)]) * 0.8, at(gas(r, 0.4, 1700, 0.7, [(0, 1), (0.4, 0)]), 0.04) * 0.35), "deck")


@sound("champions/infall_r", "ult")
def point_of_no_return(r):
    # A boom that never lands: each low note slides under the next, still going down as it fades.
    d = 1.9
    t = tt(d)
    under = np.zeros(n_of(d))
    for i in range(5):
        p = (t / 3.4 + i / 5) % 1.0
        f = 330 * 2.0 ** (-2.6 * p)
        ph = 2 * math.pi * np.cumsum(f) / SR + i
        under += (np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.35 * np.sin(3 * ph)) * np.sin(math.pi * p) ** 1.5
    never = drive(under * 0.6, 1.8) * line(d, (0, 0), (0.05, 1), (1.4, 0.7), (d, 0))
    edge = at(mix(gas(r, 1.0, 2100, 0.8, [(0, 0), (0.12, 1), (1.0, 0)], 0.6), rip(r, 0.3) * 0.6), 0.34)
    return room(r, mix(suck(r, 0.36, 110, 2200, 2.0) * 1.2, disc_gas(r, 1.8, 1.4, [(0, 0.4), (0.4, 1), (1.8, 0)]) * 1.5, at(mix(boom(r, 1.0, 120, 40, 0.25) * 1.1, never * 1.0), 0.3), edge * 1.0), "hangar", 0.18)


@sound("champions/infall_r_cross", "land")
def crossed_out(r):
    # Someone left the ring: the edge snaps at them and takes its price.
    return room(r, mix(rip(r, 0.1) * 1.2, smack(r, 0.08, 500, 6500, 0.016), boom(r, 0.8, 135, 38, 0.2) * 1.1, at(falling(r, 0.8, 587, 0.25, None, 1.2), 0.03) * 0.9, at(gas(r, 0.5, 2600, 0.7, [(0, 1), (0.5, 0)], 0.6), 0.03) * 0.6), "hangar", 0.14)


@sound("champions/infall_death", "ult")
def death(r):
    # The burn goes out: the gas is let go and the falling note finally gets to the bottom.
    d = 1.3
    going = disc_gas(r, d, 2.6, [(0, 0.6), (0.12, 1), (d, 0)]) * slow(r, d, 7, 0.2, 1.0)
    return room(r, mix(suck(r, 0.25, 160, 1800, 1.6) * 0.7, at(boom(r, 0.9, 110, 34, 0.24), 0.2) * 1.1, going * 1.1, at(falling(r, 1.1, 392, 0.2, None, 1.4), 0.1) * 0.9), "cave", 0.18)


@sound("champions/infall_fall", "land")
def fall(r):
    # The gas gutters round her, she folds down out of the air, and the suit lands at 1.0 s.
    d = 1.1
    gutter = disc_gas(r, d, 2.2, [(0, 1), (0.7, 0.5), (d, 0)]) * slow(r, d, 10, 0.1, 1.0)
    suit = mix(thump(0.5, 118, 40, 0.13) * 1.3, strike(r, "plate", 235, 0.7, 0.4, 0.5) * 0.7, cloth(r, 0.35, 1.5), at(chain(r, 0.5, 26, 1500, 1.0, [(0, 1), (0.5, 0)], 0.5), 0.08) * 0.5)
    return room(r, mix(gutter * 0.8, falling(r, 1.0, 294, 0.3) * 0.7, at(suit, 1.0), at(strike(r, "iron", 330, 0.5, 0.5, 0.4) * 0.35, 1.2)), "cave", 0.16)


@sound("bodies/infall_loop", "loop", loop=True)
def hum(r):
    d = 6.6
    return mix(disc_gas(r, d, 0.5, [(0, 1), (d, 1)], 0.5), tone(np.full(n_of(d), 73.0) * slow(r, d, 0.6, 0.97, 1.03)) * 0.18)
