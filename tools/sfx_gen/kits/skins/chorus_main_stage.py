"""Main Stage (Chorus): the show. Two synths, a crowd, a needle on a record and speakers that can hurt."""
from build import sound
from studio import *

BEAT = 0.125
CHORD = (293.7, 370.0, 440.0, 587.3)


def synth(r, d, notes, bright=2400, amp=None, wide=0.006):
    """A big stage synth: stacked saws whose filter opens and shuts."""
    x = np.zeros(n_of(d))
    for f in notes:
        f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
        for c in (-wide, 0.0, wide):
            x += tone(f * (1 + c), shape="saw", ph=r.uniform(0, 6))
    x = sweep_filter(x / (len(notes) * 3) ** 0.5, bright * line(d, (0, 0.35), (min(0.04, d / 3), 1), (d, 0.3)), 1.2, "lp")
    return x * line(d, *(amp or [(0, 0), (0.008, 1), (d * 0.5, 0.55), (d, 0)]))


def bass(f, d=0.24):
    x = tone(np.full(n_of(d), float(f)), shape="square") * 0.5 + tone(np.full(n_of(d), float(f))) * 0.7
    return ease_out(lp(x, 620) * decay(d, d * 0.5, 0.006), 0.4)


def kick(d=0.24):
    return thump(d, 190, 52, 0.07, 2.0)


def clap(r):
    return mix(*[at(bp(white(r, 0.1), 900, 5200) * decay(0.1, 0.02 if i == 3 else 0.005, 0.0005), t) for i, t in enumerate((0.0, 0.011, 0.021, 0.03))]) * 2.0


def crowd(r, d, amp):
    """Thousands of people a long way off, and a few whistles."""
    x = sum(bp(pink(r, d), lo, hi, 1) * slow(r, d, 7, 0.5, 1.0) * g for lo, hi, g in ((420, 900, 1.3), (900, 1700, 1.2), (1700, 3300, 0.7)))
    cries = scatter(r, d, 16, lambda q: tone(line(0.3, (0, q.uniform(500, 900)), (0.12, q.uniform(800, 1300)), (0.3, q.uniform(500, 800))), shape="saw") * bell(0.3, 0.4, 1.0) * 0.12, None, 0.4)[:n_of(d)]
    calls = scatter(r, d, 3, lambda q: tone(line(0.35, (0, 1700), (0.12, 2600), (0.35, 1900)) * q.uniform(0.9, 1.1)) * bell(0.35, 0.3, 1.0) * 0.16, None, 0.3)[:n_of(d)]
    return (x + bp(cries, 500, 2600) + calls) * line(d, *amp)


def lamp(r):
    """A stage light's breaker thrown."""
    return mix(strike(r, "plate", 480, 0.16, 0.9, 0.3), smack(r, 0.03, 800, 6000, 0.005) * 0.7, thump(0.16, 170, 80, 0.04) * 0.8)


@sound("skins/chorus_main_stage_attack", "attack", 3)
def attack(r):
    # One stab.
    f = float(r.choice([293.7, 370.0, 440.0]))
    return room(r, mix(synth(r, 0.28, (f, f * 1.5, f * 2), 3000), kick(0.14) * 0.7, smack(r, 0.03, 900, 5000, 0.005) * 0.4), "deck")


@sound("skins/chorus_main_stage_q")
def spotlight(r):
    # The breaker, the light, and a quick run up the keys while it finds them.
    run = mix(*[at(synth(r, 0.17, (f, f * 2), 3600), 0.07 + 0.07 * i) * (0.6 + 0.07 * i) for i, f in enumerate((293.7, 370.0, 440.0, 587.3, 740.0))])
    return room(r, mix(lamp(r), at(run, 0.0), at(synth(r, 0.55, (293.7, 440.0, 880.0), 2600, [(0, 0), (0.04, 0.9), (0.55, 0)]), 0.42) * 0.8, whoosh(r, 0.4, 350, 2100, 0.5) * 0.5), "deck", 0.2)


@sound("skins/chorus_main_stage_w")
def gold_record(r):
    # The needle drops, dust crackles, and it plays the one everybody knows.
    dust = scatter(r, 1.2, 26, lambda q: bp(white(q, 0.012), 1500, 7000) * decay(0.012, 0.002, 0.0002) * 1.6, None, 0.5)[:n_of(1.2)]
    tune = mix(*[at(mix(synth(r, dd, (f, f / 2), 1900, [(0, 0), (0.015, 1), (dd * 0.6, 0.6), (dd, 0)]), ease_out(tone(np.full(n_of(dd), f)) * decay(dd, dd * 0.5, 0.008), 0.3) * 0.5), t) for t, dd, f in ((0.10, 0.2, 440.0), (0.27, 0.2, 587.3), (0.44, 0.75, 740.0))])
    under_ = mix(at(bass(73.4 * 2, 0.3), 0.10), at(bass(110.0 * 2, 0.4), 0.44)) * 0.6
    scratch = sweep_filter(white(r, 0.08), line(0.08, (0, 700), (0.05, 2600), (0.08, 900)), 2.2) * bell(0.08, 0.5, 1.0) * 1.3
    return cut(room(r, mix(scratch, dust * 0.35, tune * 1.1, under_), "deck", 0.2), 1.4, 0.35)


@sound("skins/chorus_main_stage_e")
def square_wave(r):
    # Both stacks at once: a square wave with the kick drum behind it, tearing as it goes.
    d = 0.62
    sq = tone(line(d, (0, 147), (0.05, 220), (0.25, 208), (d, 123)), shape="square") + tone(line(d, (0, 148), (0.05, 331), (0.25, 311), (d, 185)), shape="square") * 0.7
    sq = drive(bp(sq, 160, 4200), 3.0) * (0.6 + 0.4 * np.sign(np.sin(2 * math.pi * 24 * tt(d)))) * line(d, (0, 1), (0.25, 0.7), (d, 0))
    squeal = tone(line(d, (0, 900), (0.06, 1760), (d, 1318))) * line(d, (0, 0), (0.06, 0.35), (0.3, 0.12), (d, 0))
    return room(r, mix(kick(0.3) * 1.1, smack(r, 0.05, 700, 7000, 0.01), sq * 0.8, squeal, whoosh(r, 0.4, 500, 2600, 0.2) * 0.5), "deck")


@sound("skins/chorus_main_stage_e_impact", "hit", 2)
def square_hit(r):
    d = 0.26
    return room(r, mix(drive(bp(tone(glide(d, 330, 165), shape="square"), 200, 3800), 3.0) * line(d, (0, 1), (d, 0)) * 0.8, clap(r) * 0.6, kick(0.2)), "deck")


@sound("skins/chorus_main_stage_r", "ult")
def every_light(r):
    # A drum fill, every light at 0.26 s, the chorus of the song, confetti cannons, and the crowd roars.
    d = 2.6
    fill = mix(*[at(mix(kick(0.18), clap(r) * 0.5), t) * a for t, a in ((0.0, 0.6), (0.09, 0.7), (0.17, 0.8))])
    hits = mix(*[at(mix(synth(r, dd, chord, 3400, [(0, 0), (0.01, 1), (dd * 0.7, 0.7), (dd, 0)]), bass(chord[0] / 2, min(dd, 0.45)) * 0.8, kick(0.24) * 0.9), t) for t, dd, chord in
                 ((0.26, 0.36, (293.7, 370.0, 440.0, 587.3)), (0.63, 0.24, (392.0, 493.9, 587.3, 784.0)), (0.88, 1.2, (440.0, 554.4, 659.3, 880.0)))])
    cannon = mix(gas(r, 0.4, 2200, 0.7, [(0, 1), (0.4, 0)]), thump(0.3, 160, 60, 0.08))
    return cut(room(r, mix(fill, hits * 1.0, at(cannon, 0.27) * 0.6, at(cannon, 0.89) * 0.5, at(crowd(r, 2.4, [(0, 0), (0.35, 1), (1.3, 0.85), (2.4, 0)]), 0.3) * 0.75, at(lamp(r), 0.25) * 0.7), "hangar", 0.2), 2.95, 0.7)


@sound("skins/chorus_main_stage_passive_shield_allies", "soft")
def resonance(r):
    # A short bright chord.
    return room(r, mix(synth(r, 0.5, (293.7, 370.0, 440.0, 587.3), 2200, [(0, 0), (0.012, 1), (0.2, 0.6), (0.5, 0)]), bass(146.8, 0.25) * 0.5), "deck", 0.2)


@sound("skins/chorus_main_stage_passive_damage_enemies", "soft")
def dissonance(r):
    # A short one that is wrong on purpose.
    return room(r, mix(drive(synth(r, 0.45, (277.2, 293.7, 415.3), 2600, [(0, 0), (0.008, 1), (0.18, 0.55), (0.45, 0)]), 2.6), bass(92.5, 0.3) * 0.8, kick(0.16) * 0.5), "deck")


@sound("skins/chorus_main_stage_fall", "land")
def fall(r):
    # The song slows down like a stopped turntable; the stacks come down at 0.57 s and bounce once.
    d = 0.6
    slump = synth(r, d, tuple(line(d, (0, f), (0.2, f * 0.8), (d, f * 0.2)) for f in CHORD), 2000, [(0, 1), (0.4, 0.7), (d, 0)])
    crash = mix(strike(r, "plate", 210, 0.8, 0.85, 0.7), strike(r, "wood", 130, 0.4, 0.8, 2.0) * 0.8, thump(0.42, 130, 45, 0.11) * 1.3, smack(r, 0.06, 500, 5000, 0.012) * 0.6)
    return room(r, mix(slump * 0.4, at(crash, 0.57) * 1.5, at(crash, 0.92) * 0.3, at(arc(r, 0.35, 0.5), 0.66) * 0.35), "deck", 0.2)


@sound("skins/chorus_main_stage_death")
def ends(r):
    # Power cut: everything stops, the crowd groans, and one speaker keeps buzzing.
    off = mix(lamp(r), synth(r, 0.3, (glide(0.3, 440, 110), glide(0.3, 587, 147)), 1800, [(0, 1), (0.3, 0)]) * 0.8)
    d = 0.95
    buzz = lp(tone(np.full(n_of(d), 120.0), shape="square") + tone(np.full(n_of(d), 240.6), shape="square") * 0.6, 2600) * (slow(r, d, 14, 0, 1) > 0.35) * line(d, (0, 1), (0.7, 0.8), (d, 0))
    return room(r, mix(off, at(crowd(r, 0.9, [(0, 0), (0.12, 0.7), (0.9, 0)]), 0.12) * 0.5, at(lp(buzz, 3200, 1), 0.5) * 0.4), "deck", 0.2)


@sound("skins/chorus_main_stage_loop", "loop", 1, True)
def bass_line(r):
    # The band never stops: a soft bass line, two bars of it.
    step = 0.3
    line_ = (73.4, 0, 73.4, 110.0, 0, 98.0, 73.4, 0, 82.4, 0, 82.4, 123.5, 0, 110.0, 98.0, 87.3) * 2
    x = np.zeros(n_of(step * len(line_)) + n_of(0.6))
    for i, f in enumerate(line_):
        if f:
            y = bass(f * 2, 0.34)
            k = n_of(step * i)
            x[k:k + len(y)] += y
        if i % 4 == 2:
            t = bp(white(r, 0.05), 4000, 9000) * decay(0.05, 0.012) * 0.35
            x[n_of(step * i):n_of(step * i) + len(t)] += t
    return x
