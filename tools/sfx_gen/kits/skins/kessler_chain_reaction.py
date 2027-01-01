"""Chain Reaction (Kessler's Flagship skin): one loose bolt. Form one pings
once, form two pings ten times, and form three is hail on a tin roof. The
slots and their timing are Kessler's own (kits/kessler.py)."""
from build import sound
from studio import *
from kits.skins._orbits import room

ID = "skins/kessler_chain_reaction_"


def ping(r, f=1850.0, d=0.5, ring=0.32):
    """The signature: one steel bolt struck clean, and the tin under it."""
    return mix(strike(r, "steel", f, d, 0.95, ring, 0.004), strike(r, "steel", f * 1.5, d * 0.6, 0.9, ring * 0.4, 0.004) * 0.3,
               strike(r, "plate", f * 0.31, 0.12, 0.8, 0.25) * 0.5, smack(r, 0.03, 1600, 9000, 0.004) * 0.6)


def pings(r, n, d, f=1700.0):
    """`n` bolts, each knocking loose the next, closer and closer together."""
    return mix(*[at(ping(r, f * r.uniform(0.72, 1.5), 0.3, 0.14) * r.uniform(0.35, 0.85), d * (1 - (1 - i / n) ** 1.8)) for i in range(n)])


def hail(r, d, rate=70, amp=None):
    """Small hard things coming down on a tin roof."""
    def grain(q):
        return mix(strike(q, "plate", 360 * q.uniform(0.7, 2.2), 0.10, 0.9, 0.28), smack(q, 0.02, 1800, 9000, 0.003) * 0.5)
    return cut(scatter(r, d, rate, grain, amp, 0.5), d + 0.12, 0.1) * 0.55


def scrap(r, form, d, amp=None):
    """What one hit sets off, by form."""
    if form == 1:
        return ping(r, 1850 * r.uniform(0.94, 1.06), min(d, 0.6))
    if form == 2:
        return pings(r, 10, d * 0.8)
    return mix(pings(r, 6, d * 0.4) * 0.7, hail(r, d, [(0, 40), (d * 0.3, 110), (d, 12)], amp or [(0, 1), (d, 0.15)]))


def sheet(r, f=120.0, d=0.5):
    """A big plate taking the weight."""
    return mix(strike(r, "plate", f, d, 0.6, 0.7) * 0.9, thud(min(d, 0.35), 160, 50, 0.08))


def _attack(form):
    def make(r):
        f = r.uniform(0.92, 1.08)
        more = [ping(r, 1700 * f, 0.28, 0.12), mix(ping(r, 1500 * f, 0.26, 0.1), at(ping(r, 2100 * f, 0.22, 0.08) * 0.5, 0.05)), mix(ping(r, 1300 * f, 0.26, 0.1), at(hail(r, 0.16, 60) * 0.8, 0.03))][form - 1]
        return room(r, mix(whoosh(r, 0.12, 500 * f, 2900 * f, 0.3, 1.4, 0.3) * 0.8, more * 0.7, thud(0.12, 200, 90, 0.03) * 0.6), "tight")
    return make


for _k, _tail, _n in ((1, "", 3), (2, "_2", 2), (3, "_3", 2)):
    sound(ID + "attack" + _tail, "attack", _n)(_attack(_k))


@sound(ID + "hit", "hit", 2)
def hit(r):
    return room(r, mix(ping(r, 2050 * r.uniform(0.9, 1.1), 0.28, 0.12) * 0.8, thud(0.14, 190, 76, 0.035), smack(r, 0.04, 700, 6000, 0.007)), "tight")


@sound(ID + "q")
def shrapnel(r):
    # A bolt let go: it whistles down and is there at 0.4 s.
    d = 0.42
    fall = tone(glide(d, 2500, 900, 1.6)) * line(d, (0, 0.1), (0.36, 1), (d, 0)) * 0.22
    return room(r, mix(ping(r, 1850, 0.35, 0.16) * 0.8, whoosh(r, d, 300, 2600, 0.85, 1.4, 0.5) * 1.1, fall, at(pings(r, 3, 0.2) * 0.4, 0.1)), "deck")


def _q_land(form):
    def make(r):
        d = (0.5, 0.65, 0.8)[form - 1]
        return room(r, mix(smack(r, 0.06, 500, 7000, 0.011), burst(r, 0.55, 150, 46, 0.13), sheet(r, 135, 0.4) * 0.6, at(scrap(r, form, d) * (0.9 if form < 3 else 1.2), 0.03)), "deck")
    return make


for _k, _tail in ((1, ""), (2, "_2"), (3, "_3")):
    sound(ID + "q_land" + _tail, "land")(_q_land(_k))


@sound(ID + "w")
def scrap_field(r):
    # A loose belt starts to turn: plates scrape past, one after the other.
    d = 1.15
    pass_by = mix(*[at(mix(whoosh(r, 0.3, 240, 1200 + 90 * i, 0.5, 1.5, 0.5) * 0.7, at(ping(r, 1100 * 1.12 ** i, 0.25, 0.1) * 0.4, 0.13)), 0.19 * i) for i in range(5)])
    return room(r, mix(sheet(r, 110, 0.5) * 0.8, pass_by, chain(r, d, 16, 1500, 1.0, [(0, 0.8), (d, 0.1)]) * 0.5), "deck")


@sound(ID + "e")
def clear_orbit(r):
    # The pieces swing in close and shut round her, one, two, three, six.
    clank = mix(*[at(mix(strike(r, "plate", 300 * 1.1 ** i, 0.22, 0.85, 0.4), ping(r, 1500 * 1.09 ** i, 0.2, 0.08) * 0.35) * (0.5 + 0.08 * i), 0.36 * (1 - (1 - i / 6) ** 1.5)) for i in range(6)])
    return room(r, mix(suck(r, 0.3, 250, 2600, 1.6) * 0.7, clank, at(mix(sheet(r, 165, 0.45), ping(r, 1850, 0.4, 0.2) * 0.4), 0.38)), "deck")


def _syndrome(form):
    def make(r):
        # The first hit is one bolt. What comes after it depends on how far this has gone.
        d = (1.0, 1.35, 1.7)[form - 1]
        run = [mix(ping(r, 1850, 0.8, 0.45), at(ping(r, 1385, 0.5, 0.2) * 0.5, 0.22)), pings(r, 10, 0.8), mix(pings(r, 10, 0.5), at(hail(r, d - 0.15, [(0, 20), (0.6, 130), (d, 20)], [(0, 0.3), (0.5, 1), (d, 0.1)]) * 1.3, 0.12))][form - 1]
        big = mix(burst(r, 1.0, 125, 34, 0.24) * 1.1, smack(r, 0.07, 350, 6500, 0.014), sheet(r, 82, 0.8))
        return room(r, mix(ping(r, 1850, 0.4, 0.3) * 0.9, at(big, 0.16), at(run, 0.18), at(whoosh(r, d * 0.7, 200, 1700, 0.4, 1.1, 0.7) * 0.8, 0.14)), "hangar", 0.14)
    return make


for _k, _tail in ((1, ""), (2, "_2"), (3, "_3")):
    sound(ID + "r" + _tail, "ult")(_syndrome(_k))


@sound(ID + "r_impact", "hit", 2)
def syndrome_hit(r):
    return room(r, mix(sheet(r, 150, 0.3), smack(r, 0.05, 500, 7000, 0.009), at(pings(r, 4, 0.16) * 0.8, 0.02)), "deck")


@sound(ID + "passive", "soft")
def shard(r):
    return room(r, ping(r, 2200, 0.3, 0.16), "tight")


@sound(ID + "passive_cascade_spend", "soft")
def cascade(r):
    return room(r, mix(pings(r, 6, 0.24, 2000), at(thud(0.16, 190, 80, 0.04), 0.2)), "deck")


@sound(ID + "fall", "land")
def fall(r):
    # Hit at 0.45 s; the scrap knocks on, one by one, until she is down at 1.0 s. Quiet. Then the bolt: 1.27, 1.41, 1.5.
    bolt = mix(*[at(ping(r, 1850, 0.4, 0.26) * a, t) for t, a in ((1.27, 0.95), (1.41, 0.5), (1.5, 0.3))], at(cut(chain(r, 0.2, 22, 2600, 0.6, [(0, 0.6), (0.2, 0.1)], 0.3), 0.4, 0.15) * 0.25, 1.52))
    return room(r, mix(at(mix(sheet(r, 170, 0.25) * 0.5, ping(r, 1500, 0.25, 0.12) * 0.5), 0.45), *[at(ping(r, 1150 * r.uniform(0.85, 1.35), 0.2, 0.1) * 0.4, 0.53 + 0.083 * i) for i in range(7)], at(mix(thud(0.3, 130, 46, 0.08) * 1.2, sheet(r, 105, 0.22) * 0.8, cloth(r, 0.2) * 0.7), 0.98), bolt), "cave", 0.12)
