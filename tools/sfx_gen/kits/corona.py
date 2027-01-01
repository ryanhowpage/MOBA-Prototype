"""Corona: a piece of a dying star in a magnetic bottle. Plasma hums in its
field, arches and tears, and at the end the whole star goes."""
from build import sound
from studio import *


def loop(r, d, f=98, amp=None, tear=0.7):
    """A coronal loop: a humming field with fire running along it."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    x = mix(plasma(r, d, f, 0.35 * tear, None, 5) * 0.8, fire(r, d, 0.8, None, 0.3) * 0.7, sweep_filter(white(r, d), 1600 * slow(r, d, 7, 0.6, 1.6), 1.2) * 0.3)
    return x * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


def field(r, d, f=196, amp=None):
    """The bottle: two notes a hair apart, beating. Her signature."""
    x = sum(tone(np.full(n_of(d), f * q)) * a for q, a in ((1, 0.45), (1.012, 0.45), (2.005, 0.22), (3.02, 0.12)))
    return x * 0.6 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def splash(r, d=0.7):
    """Plasma thrown up and coming back down in gobs."""
    return mix(gas(r, d, 2300, 0.8, [(0, 1), (0.15, 0.6), (d, 0)], 0.6) * 0.5, scatter(r, d * 0.8, [(0, 60), (d * 0.8, 8)], lambda q: bp(white(q, 0.05), q.uniform(500, 1500), q.uniform(2500, 5000)) * decay(0.05, 0.014, 0.001) * 1.6, None, 0.5) * 0.7)


@sound("attacks/corona", "attack", 3)
def attack(r):
    return room(r, mix(ignite(r, 0.2, 0.4), loop(r, 0.26, glide(0.26, 260, 120), [(0, 1), (0.1, 0.5), (0.26, 0)]) * 0.9, thud(0.14, 190, 85, 0.035) * 0.7, whoosh(r, 0.18, 600, 2400, 0.3, 1.3, 0.3) * 0.5), "tight")


@sound("champions/corona_q")
def sunspot(r):
    # The lantern tips and pours; at 0.4 s the spot opens and the loops stand up.
    pour = mix(loop(r, 0.42, glide(0.42, 160, 82), [(0, 0.6), (0.3, 0.8), (0.42, 0.4)]) * 0.7, gas(r, 0.42, 1500, 0.8, [(0, 0.2), (0.3, 1), (0.42, 0)], 0.6) * 0.5)
    return room(r, mix(strike(r, "plate", 700, 0.15, 0.5, 0.2) * 0.35, pour, at(mix(ignite(r, 0.45, 1.3), thud(0.35, 130, 48, 0.1), splash(r, 0.7), loop(r, 0.95, 87, [(0, 1), (0.4, 0.7), (0.95, 0)]) * 0.9), 0.4)), "deck")


@sound("champions/corona_w")
def coronal_drop(r):
    # Thrown up at once, then it gathers high overhead and starts to fall.
    fall_ = mix(loop(r, 0.7, line(0.7, (0, 260), (0.7, 92)), [(0, 0.1), (0.68, 1), (0.7, 0)]), whoosh(r, 0.7, 260, 1700, 0.95, 1.1, 0.7) * 0.8)
    return room(r, mix(ignite(r, 0.35, 0.9), whoosh(r, 0.35, 300, 2600, 0.25, 1.1, 0.4) * 0.8, field(r, 0.9, 294, [(0, 0.8), (0.9, 0)]) * 0.5, at(fall_, 0.3) * 0.9), "hangar", 0.14)


@sound("champions/corona_w_land", "land")
def coronal_drop_land(r):
    return room(r, mix(burst(r, 0.9, 135, 40, 0.2), smack(r, 0.08, 400, 6000, 0.016), splash(r, 0.9) * 1.2, ignite(r, 0.5, 1.5) * 0.8, loop(r, 0.7, glide(0.7, 150, 70), [(0, 1), (0.7, 0)]) * 0.8), "hangar", 0.14)


@sound("champions/corona_w_stun", "soft")
def coronal_drop_hold(r):
    # The loops close over their head and the field takes hold.
    return room(r, mix(field(r, 0.8, 247, [(0, 0), (0.06, 1), (0.8, 0)]) * 1.2, arc(r, 0.4, 0.8) * 0.5, strike(r, "iron", 247, 0.6, 0.6, 0.5) * 0.4), "deck")


@sound("champions/corona_e")
def flux_shield(r):
    # The lantern hugged close, and the field opens out into a cage.
    d = 1.2
    lines = mix(*[at(field(r, 0.8, f, [(0, 0), (0.05, 1), (0.8, 0)]), 0.06 * i) for i, f in enumerate((147, 220, 294, 440))])
    return room(r, mix(suck(r, 0.1, 200, 1800, 1.0) * 0.5, lines * 1.3, loop(r, d, line(d, (0, 74), (0.2, 147), (d, 110)), [(0, 0.3), (0.15, 1), (d, 0)], 0.4) * 0.8, at(mix(thud(0.2, 160, 80, 0.05) * 0.6, strike(r, "iron", 294, 0.8, 0.5, 0.6) * 0.5), 0.08)), "deck")


@sound("champions/corona_flare", "land")
def shield_flares(r):
    # The cage lets go all at once: a crack, fire running out, the field ringing off.
    d = 0.8
    return room(r, mix(smack(r, 0.07, 400, 7000, 0.014), burst(r, 0.7, 150, 48, 0.16), ignite(r, 0.45, 1.6), loop(r, d, glide(d, 220, 80), [(0, 1), (0.25, 0.6), (d, 0)]) * 0.9, field(r, d, 294, [(0, 1), (d, 0)]) * 0.5), "deck")


@sound("champions/corona_glow", "soft")
def afterglow(r):
    # A small sun lights over their head.
    return room(r, mix(ignite(r, 0.3, 0.6), at(field(r, 0.7, 440, [(0, 0), (0.08, 1), (0.7, 0)]), 0.04) * 0.9, strike(r, "glass", 1175, 0.4, 0.5, 0.3) * 0.3), "deck")


@sound("champions/corona_r", "ult")
def supernova(r):
    # The star burns through its fuel and falls in on itself for 1.2 s.
    d = 1.22
    rise = line(d, (0, 62), (0.9, 185), (d, 370))
    core = mix(loop(r, d, rise, [(0, 0.5), (0.9, 0.9), (1.18, 1), (d, 0)]), suck(r, d, 160, 4200, 1.6) * 1.5, field(r, d, 147, [(0, 0.4), (1.0, 1), (1.18, 1), (d, 0)]) * 0.6)
    beat = mix(*[at(thud(0.25, 120 + 14 * i, 50, 0.07), t) * (0.55 + 0.1 * i) for i, t in enumerate((0.0, 0.42, 0.72, 0.92, 1.05))])
    return room(r, mix(ignite(r, 0.5, 1.6), core, beat), "hangar", 0.12)


@sound("champions/corona_r_land", "ult_land")
def supernova_land(r):
    d = 2.0
    out = sweep_filter(pink(r, d), glide(d, 3600, 160, 0.5), 0.7, "lp") * decay(d, 0.45, 0.004) * 2.6
    return room(r, mix(smack(r, 0.12, 250, 9000, 0.025) * 1.2, burst(r, 1.6, 130, 28, 0.45) * 1.4, out, at(loop(r, 1.5, glide(1.5, 130, 41), [(0, 1), (0.5, 0.5), (1.5, 0)]), 0.03) * 0.8, at(splash(r, 1.3), 0.08) * 0.8), "hangar", 0.24)


@sound("bodies/corona_loop", "loop", 1, True)
def lantern(r):
    # The star in her lantern: a small fire in a humming bottle.
    d = 6.6
    return mix(fire(r, d, 0.35, None, 0.35) * 0.7, plasma(r, d, 98, 0.10, None, 2) * 0.35, field(r, d, 196, [(0, 1), (d, 1)]) * 0.16)


@sound("champions/corona_fall", "land")
def fall(r):
    # The star shrinks to a spark, the coat folds at 0.55 s and the lantern hits the deck.
    d = 1.3
    dying = loop(r, d, glide(d, 120, 48), [(0, 1), (0.8, 0.4), (d, 0)]) * slow(r, d, 10, 0.2, 1.0)
    lamp = mix(strike(r, "iron", 330, 0.8, 0.8, 0.5), strike(r, "glass", 1250, 0.4, 0.8, 0.25) * 0.5, thud(0.15, 160, 80, 0.04))
    return room(r, mix(dying * 0.8, at(mix(thud(0.35, 125, 50, 0.09), cloth(r, 0.4, 1.3) * 1.2), 0.55), at(lamp, 0.8) * 0.8, at(lamp, 0.98) * 0.35, at(gas(r, 0.6, 2600, 0.7, [(0, 1), (0.6, 0)]), 1.15) * 0.3), "cave", 0.18)
