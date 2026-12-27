"""Silent Film, Hush's Flagship: a hand-cranked projector and the piano in
the pit. She makes no sound herself; the film and the pianist do."""
from kits.skins._glass_and_mirrors import *
from studio import *

ID = "skins/hush_silent_film"
C, EB, GB, A = 261.6, 311.1, 370.0, 440.0     # the chord for something behind you
LOW = 65.4


def reel(r, d, rate=22, amp=None):
    """The projector: a claw pulling film through a gate, `rate` frames a second."""
    rates = rate if isinstance(rate, list) else [(0, rate), (d, rate)]
    parts, t, k = [], 0.004, 0
    while t < d - 0.03:
        g = mix(strike(r, "wood", 1150 if k % 2 else 900, 0.035, 0.9, 0.4) * 0.7, bp(white(r, 0.02), 1500, 6000) * decay(0.02, 0.004, 0.0005) * 0.7)
        parts.append(at(g * r.uniform(0.75, 1.0), t))
        t += 1.0 / max(2.0, float(np.interp(t, [p[0] for p in rates], [p[1] for p in rates])))
        k += 1
    whir = bp(pink(r, d), 260, 1300) * slow(r, d, 12, 0.6, 1.0) * 0.5
    x = mix(*parts, whir)[:n_of(d)]
    return x * line(d, *(amp or [(0, 1), (d * 0.8, 0.8), (d, 0)]))[:len(x)]


def slip(r, d=0.2, up=True):
    """The film jumping off its sprockets."""
    return sweep_filter(white(r, d), glide(d, 700, 4200) if up else glide(d, 4200, 600), 2.5) * bell(d, 0.5, 1.2) * slow(r, d, 70, 0.3, 1.0) * 1.4


def scratch(r, d=0.4):
    """Dust and scratches on old film."""
    return scatter(r, d, 40, lambda q: bp(white(q, 0.006), 1500, 8000) * decay(0.006, 0.0014, 0.0002), None, 0.5) * 0.6


def tremolo(r, notes, d, gap=0.06, a0=0.3, a1=1.0):
    """Two hands shaking on the same keys, louder and louder."""
    k = max(2, int(d / gap))
    return mix(*[at(piano(r, notes[i % len(notes)], 0.3, 0.7), gap * i) * (a0 + (a1 - a0) * i / k) for i in range(k)])


def bang(r, form=1, d=0.8):
    """Both hands down."""
    low = [LOW * 2, LOW] if form == 3 else [LOW * 2]
    return mix(chord(r, [C / 2, EB / 2, GB / 2, C], d, 0.9) * 0.6, *[piano(r, f, d, 0.8) * 0.7 for f in low], thud(0.3, 140, 52, 0.08) * 0.8)


@forms(ID + "_attack", "attack", 0.33, 3, (1, 2, 3))
def attack(r, form):
    cut_ = lambda: mix(whoosh(r, 0.08, 900, 3800, 0.6, 1.8, 0.2) * 0.7, at(mix(strike(r, "steel", 1250, 0.1, 0.95, 0.06) * 0.6, thud(0.1, 200, 95, 0.025), smack(r, 0.03, 900, 7000, 0.006)), 0.02))
    keys = [at(piano(r, f, 0.25, 0.8) * 0.6, 0.02 + 0.045 * i) for i, f in enumerate([float(r.choice([C * 2, EB * 2, GB * 2])), A * 2, C * 4][:form])]
    return room(r, mix(cut_(), at(cut_(), 0.055) * 0.7, reel(r, 0.2, 40) * 0.5, *keys), "tight")


@forms(ID + "_q", "cast", 0.75)
def feedback_spike(r, form):
    # A stab from the pit as the beam leaves the lens.
    beam = mix(slip(r, 0.3), whoosh(r, 0.3, 600, 3200, 0.2, 1.6, 0.2) * 0.6)
    return room(r, mix(chord(r, [C, EB, GB, A] if form == 1 else [C, EB, GB, A, C * 2], 0.6, 0.9) * 0.7, beam, thud(0.2, 185, 70, 0.05) * 0.8, reel(r, 0.45, 30) * 0.6), "deck")


@forms(ID + "_q_impact", "hit", 0.33, 2)
def feedback_hit(r, form):
    return room(r, mix(thud(0.22, 180, 60, 0.055), smack(r, 0.05, 600, 7000, 0.01), scratch(r, 0.25), piano(r, C / 2, 0.3, 0.9) * 0.7, piano(r, GB / 2, 0.3, 0.9) * 0.5, slip(r, 0.15, False) * 0.2 * form), "tight")


@forms(ID + "_w", "cast", 0.3)
def dead_air(r, form):
    # The pianist's hands shake for a quarter of a second.
    return room(r, mix(tremolo(r, [C, GB, EB * 2] if form == 3 else [C, GB], 0.26, 0.036), reel(r, 0.27, [(0, 20), (0.25, 60)], [(0, 0.4), (0.25, 1), (0.27, 0)]) * 0.8), "tight")


@forms(ID + "_w_land", "land", 0.85)
def dead_air_land(r, form):
    # Both hands down, and the lid shut on them. Only the reel goes on.
    lid = mix(strike(r, "wood", 170, 0.2, 0.9, 1.5), thud(0.2, 160, 70, 0.05))
    return room(r, mix(cut(bang(r, form, 0.4), 0.2, 0.02), smack(r, 0.06, 500, 7000, 0.012) * 0.7, burst(r, 0.3, 150, 55, 0.08) * 0.8, at(lid, 0.17), at(reel(r, 0.6, 14), 0.24) * 0.55), "tight", 0.1)


@forms(ID + "_e", "cast", 0.65)
def signal_jump(r, form):
    # A jump cut: the film slips, some frames are missing, and she is over there.
    skip = mix(*[at(piano(r, f, 0.2, 0.7), 0.028 * i) * 0.6 for i, f in enumerate((C, EB, GB, A, C * 2, EB * 2, GB * 2)[:4 + form])])
    return room(r, mix(slip(r, 0.2), skip, whoosh(r, 0.3, 300, 2200, 0.4) * 0.7, reel(r, 0.22, 55) * 0.7, at(mix(thud(0.18, 170, 75, 0.045), strike(r, "wood", 800, 0.05, 0.9, 0.5)), 0.2)), "deck")


@forms(ID + "_e_hit", "hit", 0.3, 1, (1,))
def signal_jump_hit(r, form):
    return room(r, mix(smack(r, 0.05, 700, 8000, 0.009) * 1.1, strike(r, "steel", 1400, 0.2, 0.95, 0.10) * 0.5, thud(0.2, 185, 70, 0.045), chord(r, [GB * 2, A * 2, C * 4], 0.25, 0.9) * 0.4, scratch(r, 0.15) * 0.3 * form), "tight")


@forms(ID + "_r", "ult", 0.95)
def dropout(r, form):
    # The last reel: hands run up the whole keyboard while the crank goes round too fast.
    run = mix(*[at(piano(r, C / 2 * 2 ** (i * 3 / 12), 0.3, 0.8), 0.036 * i) * (0.5 + 0.05 * i) for i in range(12)])
    return room(r, mix(burst(r, 0.5, 150, 50, 0.11) * 0.8, run, reel(r, 0.6, [(0, 24), (0.45, 70)]) * 0.8, whoosh(r, 0.45, 350, 2600, 0.6) * 0.8, piano(r, LOW, 0.7, 0.8) * 0.35 * form), "deck", 0.2)


@forms(ID + "_r_land", "ult_land", 1.35)
def dropout_land(r, form):
    # The chord everyone was waiting for. The film runs out and its tail slaps round on the reel.
    slaps = mix(*[at(mix(strike(r, "wood", 700, 0.05, 0.9, 0.5), smack(r, 0.03, 600, 5000, 0.007)) * (0.6 - 0.1 * i), 0.13 * i) for i in range(5)])
    return room(r, mix(burst(r, 0.8, 140, 38, 0.2) * 1.1, smack(r, 0.08, 400, 8000, 0.016), bang(r, form, 1.1), slip(r, 0.35, False) * 0.7, at(slaps, 0.45)), "deck", 0.2)


@forms(ID + "_passive", "soft", 0.6)
def dead_signal(r, form):
    # Alone on the screen: two soft notes, a half step apart.
    return room(r, mix(piano(r, GB * 2, 0.4, 0.4), at(piano(r, 698.5, 0.45, 0.35), 0.11), reel(r, 0.3, 16) * 0.35, piano(r, C / 2, 0.5, 0.4) * (0.6 if form == 3 else 0.0)), "tight", 0.14)


@forms(ID + "_fall", "land", 2.05, 1, (1,))
def fall(r, form):
    # She staggers left and right, two wrong notes under her feet, spins as the reel races (0.62 to 1.09 s), drops flat
    # at 1.22 s on the last chord, and one leg falls after it.
    steps = [at(mix(thud(0.12, 190, 100, 0.03), strike(r, "wood", 500, 0.05, 0.8, 0.5) * 0.4, piano(r, f, 0.4, 0.6) * 0.6), t) for t, f in ((0.19, C * 2), (0.40, GB * 2))]
    whirl = mix(*[at(piano(r, C * 2 ** (i * 3 / 12), 0.2, 0.7), 0.055 * i) * 0.45 for i in range(9)], whoosh(r, 0.5, 260, 1500, 0.6) * 0.7)
    flat_ = mix(thud(0.4, 125, 48, 0.1), cloth(r, 0.35, 0.9), smack(r, 0.05, 400, 4000, 0.01) * 0.5, chord(r, [C / 2, EB / 2, GB / 2, C], 0.6, 0.8) * 0.7)
    leg = mix(thud(0.14, 170, 90, 0.035), strike(r, "wood", 620, 0.05, 0.9, 0.5) * 0.5)
    film = reel(r, 1.75, [(0, 20), (0.6, 24), (1.05, 55), (1.25, 16), (1.75, 4)], [(0, 0.7), (1.05, 1), (1.7, 0.5), (1.75, 0)])
    return room(r, mix(film * 0.5, *steps, at(whirl, 0.62), at(flat_, 1.22), at(leg, 1.57) * 0.7), "deck", 0.2)


@forms("skin_cues/hush_silent_film_kill", "soft", 1.2, 1, (1,))
def kill(r, _form):
    # The picture closes to a dot: the little phrase every pianist plays for The End.
    end = mix(*[at(chord(r, n, 0.6, 0.6), t) * 0.7 for n, t in (([C, 329.6, 392.0], 0), ([196.0, 293.7, 349.2], 0.22), ([C / 2, C, 329.6, 392.0, C * 2], 0.46))])
    return room(r, mix(end, reel(r, 1.1, [(0, 24), (1.1, 6)]) * 0.4), "deck", 0.2)
