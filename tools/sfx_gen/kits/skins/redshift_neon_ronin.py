"""Neon Ronin (Redshift's Deep Space skin): a blade leaving its case, and a deep
synth note under the cut, with tube light buzzing behind it."""
from build import sound
from studio import *
from studio import cut as trim

ID = "skins/redshift_neon_ronin_"
## The sword's own ring, and the bass under it.
RING, BASS = 2217.5, 69.3


def draw(r, d=0.22, up=True):
    """Steel along the mouth of its case: a rising scrape that opens into a ring."""
    f = glide(d, 1700, 5200) if up else glide(d, 5000, 1700)
    grit = 0.6 + 0.4 * np.sign(np.sin(2 * math.pi * np.cumsum(glide(d, 130, 260)) / SR))
    return sweep_filter(white(r, d), f, 2.4) * grit * bell(d, 0.75 if up else 0.3, 1.2) * 1.5


def ring(r, d=0.7, f=RING, a=1.0):
    """The blade singing afterwards."""
    return mix(strike(r, "steel", f, d, 0.7, 0.30 * a), tone(np.full(n_of(d), f * 1.503)) * decay(d, 0.14 * a, 0.004) * 0.18)


def cut(r, size=1.0):
    """The cut itself: thin, hot and over at once."""
    d = 0.12 * size
    return mix(sweep_filter(white(r, d), glide(d, 7800, 2400), 1.5) * bell(d, 0.3, 1.6) * 2.4, smack(r, 0.03, 1100, 9000, 0.004) * 0.8)


def synth(r, d=0.9, f=BASS, bright=1.0, hold=0.22):
    """The deep synth hit: three fat saws closing like a door."""
    n = np.full(n_of(d), f)
    x = tone(n, shape="saw") + tone(n * 1.007, shape="saw") * 0.8 + tone(n * 0.5) * 0.9 + tone(n * 2.004, shape="saw") * 0.35
    cut_ = 180 + 2600 * bright * np.exp(-tt(d) / hold)
    return drive(sweep_filter(x, cut_, 0.9, "lp") * 0.8, 1.5) * decay(d, hold * 1.5, 0.003)


def tube(r, d, f=120.0, amp=None):
    """Tube light: mains buzz that stutters as it catches."""
    b = bp(tone(np.full(n_of(d), f), shape="saw"), 400, 3800) + bp(white(r, d), 3000, 8000) * 0.12
    return b * (slow(r, d, 24, 0, 1) > 0.35) * line(d, *(amp or [(0, 1), (d, 0)]))


def click(r):
    """The guard meeting the case. Small, exact."""
    return mix(strike(r, "wood", 1150, 0.09, 0.95, 0.6), strike(r, "steel", 3100, 0.1, 0.9, 0.06) * 0.5, smack(r, 0.012, 1200, 8000, 0.002) * 0.7)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.uniform(0.96, 1.05)
    return room(r, mix(draw(r, 0.05) * 0.4, at(cut(r), 0.02), at(ring(r, 0.35, RING * f, 0.5), 0.045) * 0.4, at(synth(r, 0.3, BASS * 2 * f, 0.5, 0.07), 0.045) * 0.7), "tight")


@sound(ID + "q")
def slip(r):
    # Drawn and through them in 0.16 s; the note lands behind her.
    return trim(room(r, mix(draw(r, 0.11) * 1.1, at(cut(r, 1.5), 0.08) * 1.1, whoosh(r, 0.4, 700, 3600, 0.3) * 0.7, at(synth(r, 0.75, BASS, 0.9, 0.2), 0.10), at(ring(r, 0.7), 0.15) * 0.5, at(tube(r, 0.4), 0.18) * 0.25), "deck"), 0.9, 0.25)


@sound(ID + "q_impact", "hit", 2)
def slip_hit(r):
    return room(r, mix(cut(r, 1.2) * 1.2, strike(r, "plate", 430, 0.18, 0.9, 0.25) * 0.5, synth(r, 0.35, BASS * 1.5, 0.7, 0.08) * 0.9, at(ring(r, 0.3, RING * 1.2, 0.4), 0.02) * 0.35), "tight")


@sound(ID + "w")
def blur(r):
    # Signs light up round her: four notes of a synth line over the bass, and rain.
    line_ = mix(*[at(synth(r, 0.28, f, 1.3, 0.07), 0.10 * i) * (0.55 + 0.1 * i) for i, f in enumerate((138.6, 207.7, 277.2, 415.3))])
    rain = scatter(r, 0.9, [(0, 60), (0.9, 25)], lambda q: strike(q, "glass", q.uniform(2600, 5200), 0.05, 0.6, 0.08), [(0, 0.5), (0.3, 1), (0.9, 0.2)], 0.4) * 0.35
    return room(r, mix(synth(r, 0.9, BASS, 0.6, 0.25) * 0.8, line_ * 0.9, tube(r, 0.5, 120, [(0, 0.3), (0.3, 1), (0.5, 0)]) * 0.3, rain, whoosh(r, 0.7, 400, 2600, 0.6) * 0.5), "deck")


@sound(ID + "e")
def recall_image(r):
    # Put away here (the click), drawn again there.
    return room(r, mix(draw(r, 0.10, False) * 0.9, at(click(r), 0.10) * 1.1, suck(r, 0.14, 400, 3000, 1.6) * 0.8, at(mix(draw(r, 0.13), at(ring(r, 0.6), 0.10) * 0.6, synth(r, 0.6, BASS * 1.5, 0.9, 0.15)), 0.15)), "deck")


@sound(ID + "r", "ult")
def light_delay(r):
    # The throw at 0.09 s, a note that hangs, then the sign's buzz pulses closer and closer.
    pad = sweep_filter(tone(np.full(n_of(1.35), BASS), shape="saw") + tone(np.full(n_of(1.35), BASS * 1.498), shape="saw") * 0.6, glide(1.35, 160, 1500, 1.6), 1.3, "lp") * line(1.35, (0, 0), (0.2, 0.5), (1.3, 1), (1.35, 0)) * 0.6
    beats, t, gap = [], 0.42, 0.24
    while t < 1.25:
        beats.append(at(mix(tube(r, 0.07, 240, [(0, 1), (0.07, 0)]), thud(0.1, 150, 75, 0.025) * 0.8), t) * (0.45 + 0.5 * (t - 0.42)))
        t += gap
        gap = max(gap * 0.8, 0.1)
    go = mix(cut(r, 1.8) * 1.1, synth(r, 1.0, BASS, 1.2, 0.28) * 1.2, ring(r, 0.9) * 0.5, whoosh(r, 0.5, 500, 3000, 0.25) * 0.6)
    return trim(room(r, mix(draw(r, 0.10) * 0.9, at(go, 0.08), at(pad, 0.1), *beats), "hangar", 0.16), 1.9, 0.25)


@sound(ID + "r_impact", "hit", 2)
def late_strike(r):
    # Five cuts nearly at once, and the sign comes down.
    cuts = mix(*[at(cut(r, 1.0) * (0.75 + 0.08 * i), 0.045 * i) for i in range(5)])
    sign = shards(r, 0.45, [(0, 80), (0.45, 8)], 2300, None, 0.6, "glass")
    return trim(room(r, mix(cuts, synth(r, 0.7, BASS, 1.1, 0.16) * 1.2, thud(0.35, 160, 48, 0.09) * 0.9, at(sign, 0.18) * 0.6, at(ring(r, 0.5), 0.2) * 0.4), "deck"), 0.75, 0.25)


@sound(ID + "passive_afterimage", "soft")
def lag(r):
    return room(r, mix(tube(r, 0.22, 180) * 0.6, synth(r, 0.3, BASS * 3, 0.6, 0.07) * 0.6, ring(r, 0.35, RING * 0.75, 0.4) * 0.3), "tight")


@sound(ID + "passive_image_swap", "soft")
def lag_swap(r):
    return room(r, mix(click(r) * 0.8, at(draw(r, 0.12), 0.03) * 0.8, at(synth(r, 0.35, BASS * 2, 0.9, 0.09), 0.11) * 0.8), "tight")


@sound(ID + "passive_image_pop", "soft", 2)
def lag_pop(r):
    # A neon tube breaking.
    return room(r, mix(smack(r, 0.03, 1500, 9000, 0.005), shards(r, 0.4, [(0, 120), (0.4, 10)], 2600, None, 0.6, "glass") * 1.2, tube(r, 0.2, 120) * 0.6, thud(0.1, 210, 110, 0.025) * 0.5), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # The sword drops, she falls forward at 1.1 s, the hat rolls on its brim, and the neon flickers.
    steel = mix(strike(r, "steel", 1100, 0.7, 0.9, 0.35), strike(r, "plate", 620, 0.2, 0.8, 0.2) * 0.5)
    body = mix(thud(0.35, 125, 48, 0.09) * 1.3, cloth(r, 0.3, 0.7), smack(r, 0.04, 400, 4000, 0.008) * 0.5)
    hat = mix(*[at(mix(strike(r, "wood", 480 + 30 * i, 0.08, 0.5, 0.5), bp(white(r, 0.06), 900, 3500) * decay(0.06, 0.012) * 0.8), 1.25 + 0.12 * i - 0.009 * i * i) * (0.4 - 0.05 * i) for i in range(6)])
    return trim(room(r, mix(synth(r, 1.1, BASS, 0.5, 0.35) * 0.5, at(steel, 0.55) * 0.55, at(body, 1.08), hat, tube(r, 1.7, 120, [(0, 0.1), (1.0, 0.6), (1.7, 0)]) * 0.35), "deck"), 1.8, 0.25)


@sound(ID + "death")
def ends(r):
    # On, off, on, off; and the click of a sword put away.
    lit = mix(tube(r, 0.30, 120, [(0, 1), (0.3, 0.8)]), at(tube(r, 0.09, 120, [(0, 1), (0.09, 0.9)]), 0.42), at(tube(r, 0.20, 120, [(0, 0.8), (0.2, 0)]), 0.60))
    return trim(room(r, mix(lit * 0.7, synth(r, 1.1, BASS * 0.75, 0.5, 0.3) * 0.8, at(click(r), 0.85) * 1.1), "hangar", 0.26), 1.4, 0.25)
