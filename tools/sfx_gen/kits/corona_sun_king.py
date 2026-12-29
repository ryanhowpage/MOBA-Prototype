"""Sun Eater (Corona's Flagship skin): the hum of a star, lower each time she
changes, light bending and falling, and silence just before the blast."""
from build import sound
from studio import *

# The hum's note by form: yellow sun, red giant, black hole.
NOTES = (196.0, 131.0, 87.0)


def hum(r, d, f=98.0, amp=None, breath=0.5):
    """The Sun Eater's own sound: a whole star ringing. Low notes a hair
    apart beat slowly, and the gas over them breathes."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    x = sum(tone(f * q) * a for q, a in ((1, 0.5), (1.007, 0.45), (1.5, 0.22), (2.004, 0.34), (3.011, 0.20), (4.02, 0.14), (6.03, 0.07)))
    air = sweep_filter(pink(r, d), np.clip(f * 5.0, 200, 3000) * slow(r, d, 1.2, 0.7, 1.4), 1.3) * 1.6
    x = x * slow(r, d, 0.8, 0.75, 1.1) + air * breath
    return x * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


def fall_in(r, d, f0=900.0, f1=90.0, peak=0.9):
    """Light falling past the edge: it slides down in pitch as it goes."""
    f = glide(d, f0, f1, 0.7)
    x = tone(f) * 0.35 + tone(f * 1.498) * 0.2 + sweep_filter(white(r, d), np.clip(f * 3, 80, 9000), 2.2) * 0.9
    return x * bell(d, peak, 1.2)


def gong(r, d=1.6, f=110.0, hard=0.35):
    """A great bronze disc: the court of the Sun Eater."""
    return mix(strike(r, "iron", f, d, hard, 1.6) * 0.8, strike(r, "iron", f * 1.51, d * 0.8, hard, 1.2) * 0.4)


@sound("skins/corona_sun_king_attack", "attack")
def attack(r):
    return room(r, mix(ignite(r, 0.18, 0.5) * 0.8, hum(r, 0.34, glide(0.34, 330, 147), [(0, 0), (0.02, 1), (0.34, 0)]) * 1.0, thud(0.16, 170, 75, 0.04) * 0.8,
                       whoosh(r, 0.2, 500, 2800, 0.3, 1.2, 0.3) * 0.5), "tight")


@sound("skins/corona_sun_king_q")
def sunspot(r):
    # The floor opens at 0.4 s: heat goes out of it, then the rim boils.
    down = mix(hum(r, 0.45, glide(0.45, 247, 98), [(0, 0.5), (0.06, 1), (0.45, 0.4)]), fall_in(r, 0.42, 1500, 180) * 0.7)
    boil = scatter(r, 0.8, [(0, 34), (0.8, 10)], lambda q: bp(white(q, 0.09), q.uniform(220, 600), q.uniform(900, 2200)) * decay(0.09, 0.03, 0.006) * 1.8, None, 0.5)
    return room(r, mix(down, at(mix(thud(0.45, 105, 40, 0.13) * 1.1, fire(r, 0.9, 1.0, [(0, 1), (0.9, 0)], 0.5) * 0.9, boil * 0.9, hum(r, 0.9, 73, [(0, 1), (0.9, 0)]) * 0.8), 0.4)), "deck")


@sound("skins/corona_sun_king_w")
def coronal_drop(r):
    # The rope of fire climbs, rounds the top at 0.5 s and comes down at 1.0 s.
    d = 0.98
    way = line(d, (0, 147), (0.45, 330), (d, 98))
    rope = mix(hum(r, d, way, [(0, 0.5), (0.45, 0.8), (d - 0.02, 1), (d, 0)]) * 0.9, sweep_filter(pink(r, d), way * 6, 1.1) * line(d, (0, 0.4), (0.45, 0.7), (d - 0.02, 1.4), (d, 0)) * 2.2)
    return cut(room(r, mix(ignite(r, 0.4, 1.1), rope, fire(r, d, 0.8, [(0, 0.4), (d, 1)], 0.6) * 0.5), "hangar", 0.12), 1.3, 0.3)


@sound("skins/corona_sun_king_w_land", "land")
def coronal_drop_land(r):
    return room(r, mix(burst(r, 1.0, 125, 38, 0.24), smack(r, 0.09, 350, 5200, 0.018), fire(r, 1.0, 1.7, [(0, 1.2), (0.3, 0.8), (1.0, 0)], 1.3), gong(r, 1.2, 98) * 0.45,
                       hum(r, 0.9, glide(0.9, 196, 73), [(0, 1), (0.9, 0)]) * 0.6), "hangar", 0.16)


@sound("skins/corona_sun_king_w_stun", "soft")
def coronal_drop_hold(r):
    # The arches close and hold: the star's note, pulled tight.
    return room(r, mix(hum(r, 0.9, line(0.9, (0, 98), (0.12, 220), (0.9, 208)), [(0, 0), (0.06, 1), (0.9, 0)], 0.3), gong(r, 0.7, 220, 0.5) * 0.4), "deck")


@sound("skins/corona_sun_king_e")
def flux_shield(r):
    # Bars of light close round her one after the other, and hold.
    bars = mix(*[at(mix(strike(r, "iron", f, 0.7, 0.45, 0.9) * 0.5, hum(r, 0.7, f, [(0, 0), (0.04, 1), (0.7, 0)], 0.2) * 0.35), 0.055 * i) for i, f in enumerate((110, 165, 220, 294, 330, 440))])
    return room(r, mix(fall_in(r, 0.22, 700, 220) * 0.6, bars * 1.1, at(mix(hum(r, 1.0, 110, [(0, 0), (0.06, 1), (1.0, 0)]), thud(0.25, 130, 60, 0.07) * 0.7), 0.3)), "deck")


@sound("skins/corona_sun_king_r", "ult", silent_tail=0.1)
def supernova(r):
    # Light falls into her for 1.1 s; the last tenth of a second is silent.
    d = 1.1
    note = line(d, (0, 220), (0.5, 147), (d, 41))
    falls = mix(*[at(fall_in(r, min(0.5, d - t), 1900 - 160 * i, 110) * (0.4 + 0.1 * i), t) for i, t in enumerate((0.0, 0.18, 0.34, 0.48, 0.60, 0.70))])
    core = mix(hum(r, d, note, [(0, 0.5), (0.8, 1), (d, 1.2)]), suck(r, d, 140, 3400, 1.8) * 1.6, gravity(r, d, 41, [(0, 0.2), (d, 1)]) * 0.8)
    beat = mix(*[at(thud(0.2, 110, 45, 0.06), t) * (0.5 + 0.1 * i) for i, t in enumerate((0.0, 0.36, 0.62, 0.80, 0.92))])
    x = room(r, mix(ignite(r, 0.45, 1.3) * 0.8, core, falls, beat), "hangar", 0.12)
    # Not even the room answers: everything stops at once.
    x = x[:n_of(d)]
    return np.concatenate([x * line(len(x) / SR, (0, 1), (d - 0.012, 1), (d, 0))[:len(x)], np.zeros(n_of(0.1))])


@sound("skins/corona_sun_king_r_land", "ult_land")
def supernova_land(r):
    d = 2.3
    out = sweep_filter(pink(r, d), glide(d, 4200, 140, 0.45), 0.7, "lp") * decay(d, 0.5, 0.003) * 2.6
    # The ring it leaves hangs in the air for a second.
    ring = mix(gong(r, 1.9, 82, 0.6) * 0.9, hum(r, 1.7, 82, [(0, 0), (0.15, 1), (1.1, 0.8), (1.7, 0)], 0.25) * 0.7)
    return room(r, mix(smack(r, 0.12, 250, 9000, 0.025) * 1.2, burst(r, 1.7, 125, 26, 0.5) * 1.5, out, fire(r, 1.2, 2.0, [(0, 1), (1.2, 0)], 1.0) * 0.6, at(ring, 0.08)), "hangar", 0.24)


@sound("skins/corona_sun_king_passive", "soft")
def afterglow(r):
    return room(r, mix(ignite(r, 0.3, 0.6) * 0.7, hum(r, 0.55, glide(0.55, 294, 147), [(0, 0), (0.04, 1), (0.55, 0)], 0.4), strike(r, "iron", 294, 0.5, 0.5, 0.5) * 0.35), "deck")


@sound("skins/corona_sun_king_fall", "land")
def fall(r):
    # She folds into herself, and at 0.9 s a marble hits the deck, bounces,
    # rolls and goes out.
    d = 0.85
    fold = mix(hum(r, d, glide(d, 196, 45), [(0, 1), (0.7, 0.9), (d, 0)]), fall_in(r, d, 1200, 70) * 0.9)
    hops = (0.0, 0.16, 0.27, 0.34, 0.39)
    marble = mix(*[at(mix(strike(r, "glass", 1250, 0.25, 0.8, 0.3) * 0.7, strike(r, "stone", 420, 0.1, 0.7, 0.3) * 0.5) * 0.72 ** i, t) for i, t in enumerate(hops)])
    roll = bp(white(r, 0.5), 500, 2400) * tone(np.full(n_of(0.5), 0.5)) * line(0.5, (0, 0.25), (0.5, 0)) * (0.6 + 0.4 * tone(glide(0.5, 26, 9)))
    return room(r, mix(fold, at(mix(marble, at(roll, 0.4), at(gas(r, 0.35, 3000, 0.8, [(0, 1), (0.35, 0)]) * 0.25, 0.75)), 0.82)), "cave", 0.16)


def star(form):
    d = 7.0

    @sound("skins/corona_sun_king_loop" + ("" if form == 1 else "_%d" % form), "loop", 1, True)
    def loop(r):
        f = NOTES[form - 1]
        x = hum(r, d, f, [(0, 1), (d, 1)], 0.45)
        # Its overtones carry it on small speakers, which play nothing this low.
        x = mix(x, bp(drive(x, 3.0), 260, 1100) * (0.25, 0.7, 1.2)[form - 1])
        if form == 2:
            # Red Giant: the shoulders burn.
            x = mix(x, fire(r, d, 0.7, None, 0.4) * 0.45)
        if form == 3:
            # Black Hole: things keep falling past the edge.
            x = mix(x, gravity(r, d, 41) * 0.35, scatter(r, d - 1.0, 1.1, lambda q: fall_in(q, 0.9, q.uniform(700, 1300), 90) * 0.35, None, 0.6))
        return x
    return loop


for _form in (1, 2, 3):
    star(_form)
