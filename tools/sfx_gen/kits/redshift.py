"""Redshift: she outruns her own light. Everything of hers passes you and
drops in pitch, like a racer going by, with glass in the light she leaves."""
from build import sound
from studio import *
from kits._pilots import *


def passby(r, d, f0=1150, f1=520, peak=0.4, shine=0.5):
    """The pitch of something bright bending down as it goes by."""
    x = np.linspace(-1, 1, n_of(d)) + (0.5 - peak) * 2
    f = f1 + (f0 - f1) / (1 + np.exp(x * 9))
    y = lp(tone(f, shape="saw"), 3600) * 0.28 + tone(f * 2.76) * 0.2 * shine + tone(f * 5.4) * 0.08 * shine + tone(f * 1.006) * 0.25
    air = sweep_filter(white(r, d), f * 3.4, 1.4) * 1.3
    return (y + air) * bell(d, peak, 1.7)


def blade(r, d=0.12):
    """The light blade: a hot, thin cut."""
    return mix(slice_(r, d, 2200, 7200, 3500), plasma(r, d, glide(d, 420, 210), 0.35, [(0, 0.7), (d, 0)], 14) * 0.35)


def fold(r, d=0.25):
    """Light run backwards: a glass ring that swells up and stops."""
    g = mix(strike(r, "glass", 1250, d, 0.6, 0.5), strike(r, "glass", 1870, d, 0.6, 0.4) * 0.6)
    return g[::-1] * (tt(d) / d) ** 1.5


@sound("attacks/redshift", "attack", 3)
def attack(r):
    return room(r, mix(blade(r, 0.12), passby(r, 0.24, 1300, 600, 0.3) * 0.5, at(smack(r, 0.04, 600, 6000, 0.007), 0.045) * 0.6, at(thud(0.12, 190, 80, 0.03), 0.045) * 0.5), "tight")


@sound("champions/redshift_q")
def slip(r):
    # Gone at once: 4 m in 0.16 s, and her light trailing after.
    d = 0.6
    late = at(passby(r, 0.34, 820, 360, 0.3, 1.0), 0.14) * 0.45
    return room(r, mix(passby(r, 0.4, 1500, 480, 0.22) * 1.2, whoosh(r, 0.36, 700, 3400, 0.25) * 0.8, at(blade(r, 0.14), 0.07) * 0.7, thud(0.2, 160, 60, 0.05) * 0.7, late,
                       at(shards(r, d - 0.15, [(0, 34), (0.4, 6)], 2400, None, 0.7, "glass"), 0.12) * 0.4), "deck")


@sound("champions/redshift_q_impact", "hit", 2)
def slip_hit(r):
    return room(r, mix(blade(r, 0.11) * 1.1, smack(r, 0.05, 500, 6500, 0.009), strike(r, "plate", 430, 0.18, 0.9, 0.25) * 0.5, thud(0.2, 180, 66, 0.045), at(passby(r, 0.24, 1000, 430, 0.15), 0.02) * 0.45), "tight")


@sound("champions/redshift_w")
def blur(r):
    # She winds up on the spot: laps of light going round her, closer and closer together.
    laps, t, gap = [], 0.0, 0.16
    for i in range(7):
        laps.append(at(passby(r, 0.2, 760 * 1.1 ** i, 420 * 1.1 ** i, 0.45), t) * (0.45 + 0.09 * i))
        t += gap
        gap *= 0.8
    away = passby(r, 0.5, 1700, 900, 0.3) * 0.7
    return room(r, mix(*laps, at(away, t - 0.05), thud(0.2, 140, 62, 0.05) * 0.6, whoosh(r, 0.8, 300, 1900, 0.75) * 0.5), "deck")


@sound("champions/redshift_e")
def recall_image(r):
    # She folds up into light here and opens out of it there.
    out = mix(strike(r, "glass", 1250, 0.6, 0.7, 0.45), strike(r, "glass", 1870, 0.5, 0.7, 0.35) * 0.6, smack(r, 0.04, 900, 8000, 0.007) * 0.8, thud(0.22, 190, 70, 0.05))
    return room(r, mix(fold(r, 0.14) * 0.9, suck(r, 0.14, 400, 3200, 1.6) * 1.3, at(out, 0.14) * 0.9, at(passby(r, 0.4, 1250, 480, 0.12), 0.14) * 0.7), "deck")


@sound("champions/redshift_r", "ult")
def light_delay(r):
    # The lunge at 0.09 s sends the light off; then beats of late light come in, faster each time.
    go = mix(passby(r, 0.7, 1300, 300, 0.18, 1.0) * 1.1, blade(r, 0.16), thud(0.4, 150, 46, 0.1), whoosh(r, 0.5, 500, 2600, 0.2) * 0.7)
    beats, t, gap = [], 0.42, 0.24
    while t < 1.2:
        k = (t - 0.42) / 0.8
        beats.append(at(mix(fold(r, 0.12), at(thud(0.12, 120, 60, 0.03), 0.11) * 0.8), t) * (0.35 + 0.3 * k))
        t += gap
        gap = max(gap * 0.8, 0.1)
    return room(r, mix(fold(r, 0.07) * 0.6, at(go, 0.05), *beats, tone(glide(1.25, 330, 165)) * line(1.25, (0, 0.05), (0.3, 0.16), (1.25, 0))), "hangar", 0.18)


@sound("champions/redshift_r_impact", "hit", 2)
def late_strike(r):
    # Played when the mark lands and again when she does: the cut comes first, its light after.
    late = mix(strike(r, "glass", 980, 0.5, 0.8, 0.5), shards(r, 0.4, [(0, 70), (0.4, 8)], 2100, None, 0.8, "glass"))
    return room(r, mix(blade(r, 0.15) * 1.2, smack(r, 0.08, 350, 7000, 0.014), thud(0.35, 165, 48, 0.08) * 1.1, at(late, 0.05) * 0.7, at(passby(r, 0.4, 1200, 340, 0.1), 0.03) * 0.6), "deck")


@sound("champions/redshift_passive_afterimage", "soft")
def lag(r):
    return room(r, mix(passby(r, 0.35, 700, 380, 0.2, 0.8) * 0.8, strike(r, "glass", 1560, 0.35, 0.4, 0.3) * 0.35), "tight")


@sound("champions/redshift_passive_image_swap", "soft")
def lag_swap(r):
    return room(r, mix(fold(r, 0.1), at(strike(r, "glass", 1100, 0.4, 0.6, 0.35), 0.1) * 0.7, at(passby(r, 0.26, 640, 1150, 0.4), 0.02) * 0.6), "tight")


@sound("champions/redshift_passive_image_pop", "soft", 2)
def lag_pop(r):
    # Somebody's shot, wasted on light: a thin pane going.
    return room(r, mix(smack(r, 0.04, 1500, 9000, 0.006), shards(r, 0.45, [(0, 130), (0.45, 10)], 1900, None, 0.9, "glass") * 1.3, passby(r, 0.3, 900, 350, 0.1) * 0.4), "tight")


@sound("champions/redshift_fall", "land")
def fall(r):
    # Her images catch up with her one after another, and she goes down at 1.1 s.
    gone = mix(*[at(passby(r, 0.4, 1000 * 0.72 ** i, 420 * 0.72 ** i, 0.25, 0.9), 0.24 * i) * (0.8 - 0.15 * i) for i in range(4)])
    body = mix(thud(0.35, 125, 48, 0.08), strike(r, "plate", 330, 0.25, 0.7, 0.35) * 0.7, cloth(r, 0.25, 0.5), smack(r, 0.04, 400, 4000, 0.008) * 0.6)
    blade_off = plasma(r, 0.7, glide(0.7, 330, 70), 0.3, [(0, 0.7), (0.7, 0)], 10) * 0.35
    return room(r, mix(gone, at(body, 1.08) * 1.1, at(strike(r, "glass", 620, 0.7, 0.4, 0.4), 1.12) * 0.35, at(blade_off, 0.5)), "deck")
