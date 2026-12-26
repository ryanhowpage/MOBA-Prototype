"""Faster Than Light (Redshift): there is no sound in front of her. Everything
starts at its loudest, already past you, and falls in pitch. From level 6 a
second voice runs beside the first; at level 12 they split into a high one
going away and a low one still coming. Slots and timing are Redshift's own
(kits/redshift.py)."""
from build import sound
from studio import *
from kits.skins._burning import *

ID = "skins/redshift_faster_than_light"


def pass_(r, d, f=1400, low=0.3, voices=1, amp=None):
    """She has gone by: a bright note that falls to `low` of itself. Each extra
    voice is the same note a half step apart and a hair later."""
    out = []
    for i in range(voices):
        g = f * (1.0, 0.944, 1.0595)[i]
        c = g * low + g * (1 - low) * np.exp(-tt(d) / (d * 0.28))
        x = lp(tone(c, shape="saw"), 4200) * 0.26 + tone(c * 1.5) * 0.2 + tone(c * 3.0) * 0.07
        out.append(at(x + sweep_filter(white(r, d), c * 3.0, 1.5) * 1.1, 0.018 * i) * 0.85 ** i)
    x = mix(*out)
    e = line(len(x) / SR, *(amp or [(0, 0), (0.004, 1), (d * 0.3, 0.55), (d, 0)]))
    return x[:min(len(x), len(e))] * e[:min(len(x), len(e))]


def split(r, d, f=700):
    """Two lights parting: one note climbs, the other sinks."""
    e = line(d, (0, 0), (0.01, 1), (d * 0.5, 0.5), (d, 0))
    up, dn = glide(d, f, f * 2.4, 0.7), glide(d, f, f * 0.36, 0.7)
    return (lp(tone(up, shape="saw"), 5000) * 0.16 + tone(up) * 0.22 + lp(tone(dn, shape="saw"), 1800) * 0.3 + tone(dn) * 0.3) * e


def crack(r, k=1.0):
    """The air shutting behind her."""
    return mix(smack(r, 0.05, 700, 9000, 0.007), thud(0.2, 210, 62, 0.05) * 1.1) * k


def edge(r, d=0.11):
    return sweep_filter(white(r, d), glide(d, 5200, 1900), 2.0) * decay(d, d * 0.35, 0.002) * 1.6


@sound(ID + "_attack", "attack", 3)
def attack(r):
    f = r.uniform(0.94, 1.07)
    return fit(room(r, mix(edge(r), at(crack(r, 0.8), 0.03), at(pass_(r, 0.22, 1500 * f, 0.35), 0.03) * 0.8), "tight"), 0.28)


@sound(ID + "_attack_3", "attack", 2)
def attack_two(r):
    f = r.uniform(0.96, 1.05)
    return fit(room(r, mix(edge(r) * 1.1, at(crack(r), 0.03), at(split(r, 0.28, 800 * f), 0.03) * 1.2, at(edge(r, 0.08), 0.09) * 0.6), "tight"), 0.36)


def _slip(r, f, voices):
    # Loudest in its first instant: she was here before it was.
    return mix(crack(r), pass_(r, 0.5, f, 0.25, voices) * 1.2, whoosh(r, 0.32, 900, 3600, 0.08) * 0.7, at(edge(r, 0.13), 0.07) * 0.8)


@sound(ID + "_q")
def slip(r):
    return fit(room(r, _slip(r, 1700, 1), "deck"), 0.6)


@sound(ID + "_q_2")
def slip_three(r):
    return fit(room(r, mix(_slip(r, 1700, 3), at(pass_(r, 0.35, 900, 0.3), 0.16) * 0.5), "deck"), 0.68)


@sound(ID + "_q_3")
def slip_two(r):
    return fit(room(r, mix(_slip(r, 1500, 2) * 0.8, at(split(r, 0.6, 760), 0.03) * 1.2, at(crack(r, 0.6), 0.16)), "deck"), 0.78)


@sound(ID + "_q_impact", "hit", 2)
def slip_hit(r):
    return fit(room(r, mix(edge(r) * 1.1, crack(r, 1.1), strike(r, "plate", 430, 0.16, 0.9, 0.2) * 0.4, at(pass_(r, 0.2, 1100, 0.3), 0.01) * 0.5), "tight"), 0.31)


def _laps(r, voices):
    """Laps round one spot, closer together, and then she is off."""
    out, t, gap = [], 0.0, 0.16
    for i in range(7):
        out.append(at(pass_(r, 0.16, 800 * 1.12 ** i, 0.5, 1), t) * (0.4 + 0.08 * i))
        if voices > 1:
            out.append(at(pass_(r, 0.14, 420 * 1.06 ** i, 0.5, 1), t + gap * 0.5) * (0.3 + 0.07 * i))
        t += gap
        gap *= 0.8
    return mix(*out), t


@sound(ID + "_w")
def blur(r):
    laps, t = _laps(r, 1)
    return fit(room(r, mix(laps, at(mix(crack(r, 0.8), pass_(r, 0.42, 1900, 0.35, 2)), t)), "deck"), 1.15)


@sound(ID + "_w_3")
def blur_two(r):
    laps, t = _laps(r, 2)
    return fit(room(r, mix(laps, at(mix(crack(r), split(r, 0.5, 900) * 1.3), t)), "deck"), 1.22)


@sound(ID + "_e")
def recall_image(r):
    # Gone from here; 0.14 s of nothing; and there already.
    return fit(room(r, mix(edge(r, 0.05) * 0.7, at(mix(crack(r), pass_(r, 0.42, 1300, 0.3, 2), strike(r, "glass", 1250, 0.4, 0.6, 0.35) * 0.5), 0.14)), "deck"), 0.68)


def _delay(r, voices):
    # The lunge at 0.09 s; then its light comes in late, in beats, faster each time.
    go = mix(crack(r, 1.2), pass_(r, 0.65, 1500, 0.2, voices) * 1.1, thud(0.36, 150, 44, 0.1), edge(r, 0.16))
    beats, t, gap = [], 0.44, 0.24
    while t < 1.25:
        k = (t - 0.44) / 0.8
        beats.append(at(mix(thud(0.12, 130, 60, 0.03), pass_(r, 0.1, 520 + 380 * k, 0.6) * 0.7), t) * (0.4 + 0.4 * k))
        t += gap
        gap = max(gap * 0.8, 0.1)
    return mix(at(go, 0.08), *beats)


@sound(ID + "_r", "ult")
def light_delay(r):
    return fit(room(r, _delay(r, 3), "deck", 0.14), 1.55)


@sound(ID + "_r_3", "ult")
def light_delay_two(r):
    return fit(room(r, mix(_delay(r, 2), at(split(r, 1.25, 520), 0.08) * 1.3, at(drop(0.7, 120, 38, 0.22), 0.08) * 0.7), "hangar", 0.16), 1.75)


@sound(ID + "_r_impact", "hit", 2)
def late_strike(r):
    # The cut, and then the sight of it.
    late = mix(strike(r, "glass", 980, 0.4, 0.8, 0.4), pass_(r, 0.4, 1000, 0.3, 2) * 0.8)
    return fit(room(r, mix(edge(r, 0.15) * 1.1, crack(r, 1.2), thud(0.32, 165, 48, 0.08), at(late, 0.07) * 0.7), "deck"), 0.58)


@sound(ID + "_passive_afterimage", "soft")
def lag(r):
    return fit(room(r, mix(pass_(r, 0.3, 760, 0.45, 2) * 0.9, thud(0.1, 200, 110, 0.025) * 0.4), "tight"), 0.36)


@sound(ID + "_passive_image_swap", "soft")
def lag_swap(r):
    return fit(room(r, mix(crack(r, 0.5), split(r, 0.36, 620) * 1.1), "tight"), 0.44)


@sound(ID + "_passive_image_pop", "soft", 2)
def lag_pop(r):
    return fit(room(r, mix(smack(r, 0.04, 1500, 9000, 0.006), shards(r, 0.36, [(0, 110), (0.36, 10)], 1900, None, 0.8, "glass") * 1.1, pass_(r, 0.26, 950, 0.35) * 0.6), "tight"), 0.44)


@sound(ID + "_fall", "land")
def fall(r):
    # She is down at 0.6 s. Her images run in late, from 0.53 and 0.83 s, and lie down in the
    # same place at 1.26 and 1.58 s, each a little softer.
    body = mix(crack(r, 0.7), thud(0.35, 125, 46, 0.08) * 1.2, strike(r, "plate", 330, 0.25, 0.7, 0.3) * 0.7, cloth(r, 0.25, 0.5))
    def late(f, d):
        return mix(pass_(r, d, f, 0.35) * 0.8, at(mix(thud(0.2, 145, 74, 0.05), strike(r, "glass", f * 0.8, 0.3, 0.4, 0.3) * 0.25), d))
    return fit(room(r, mix(pass_(r, 0.55, 1300, 0.3) * 0.7, at(body, 0.6), at(late(900, 0.73), 0.53) * 0.75, at(late(640, 0.75), 0.83) * 0.6), "deck"), 1.95)
