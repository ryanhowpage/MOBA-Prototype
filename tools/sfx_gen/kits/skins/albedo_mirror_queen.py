"""Mirror Queen, Albedo's Flagship: one clear glass note that splits into
three. Each form lets more of the three be heard, and lower ones join."""
from kits.skins._glass_and_mirrors import *
from studio import *

ID = "skins/albedo_mirror_queen"
CLEAR = 1174.7                       # the one note
SPLIT = (1174.7, 1480.0, 1760.0)     # what it becomes
LOW = (293.7, 370.0, 440.0)          # the hall behind the mirror (form 3)


def splits(r, form, gap=0.07, d=0.8, base=1.0):
    """The note, then the same note in three panes."""
    x = [note(r, CLEAR * base, d, 0.35)]
    x += [at(note(r, f * base, d, 0.3, 0.35) * (0.45 + 0.1 * form), gap * (i + 1)) for i, f in enumerate(SPLIT[1:] + (CLEAR * 2,))]
    if form == 3:
        x += [at(rim(r, f * base, d, 3.0) * 0.5, gap * i) for i, f in enumerate(LOW)]
    return mix(*x)


def frame(r, f=165, d=0.5):
    """The silver frame taking a weight."""
    return mix(strike(r, "plate", f, d, 0.6, 0.4) * 0.8, thud(0.3, 140, 60, 0.07) * 0.8)


@forms(ID + "_attack", "attack", 0.33, 3, (1, 2, 3))
def attack(r, form):
    f = CLEAR * r.choice([1.0, 1.26, 1.5])
    echo = [at(note(r, f * q, 0.25, 0.12) * 0.35, 0.05 * (i + 1)) for i, q in enumerate((1.26, 1.5)[:form - 1])]
    return room(r, mix(whoosh(r, 0.12, 200, 900, 0.8) * 0.6, at(mix(frame(r, 230 - 25 * form, 0.25), note(r, f, 0.3, 0.12, 0.8) * 0.6), 0.03), *echo), "tight")


@forms(ID + "_q", "cast", 0.95)
def flash(r, form):
    # The mirror comes up at 0.03 s and throws the light back: the note, split.
    light = sweep_filter(white(r, 0.35), glide(0.35, 7000, 1800), 1.0) * decay(0.35, 0.08, 0.004) * 1.4
    return room(r, mix(frame(r, 260, 0.2) * 0.5, at(light, 0.03), at(splits(r, form, 0.055, 0.7), 0.03)), "deck", 0.2)


@forms(ID + "_w", "cast", 1.2)
def mirror_plate(r, form):
    # The frame is stood on the deck at 0.045 s and the panes take their places round him.
    panes = [at(mix(note(r, SPLIT[i % 3] * 0.5, 0.6, 0.25) * 0.7, strike(r, "plate", 420 + 60 * i, 0.1, 0.6, 0.2) * 0.3), 0.10 + 0.08 * i) for i in range(2 + form)]
    turn = rim(r, 587.3, 1.0, 5.0, [(0, 0), (0.3, 0.8), (1.0, 0)]) * 0.6
    return room(r, mix(at(frame(r, 130, 0.7), 0.04), *panes, at(turn, 0.2)), "deck", 0.2)


@forms(ID + "_e", "cast", 1.05)
def step_in(r, form):
    # Into one mirror and out of the next, which shuts behind him at 0.27 s.
    through = mix(suck(r, 0.16, 400, 3600, 1.5) * 0.6, whoosh(r, 0.32, 200, 1500, 0.45))
    trail = [at(note(r, CLEAR * 0.891 ** i, 0.25, 0.12) * (0.45 - 0.07 * i), 0.04 + 0.05 * i) for i in range(4)]
    return room(r, mix(through, *trail, at(mix(frame(r, 170, 0.5), splits(r, form, 0.05, 0.6, 0.75) * 0.8), 0.27)), "deck", 0.2)


@forms(ID + "_r", "ult", 2.0)
def white_out(r, form):
    # Pane after pane stands up round the hall until the last closes at 0.3 s; then the one note, everywhere.
    up = mix(*[at(strike(r, "glass", 620 * 1.09 ** i, 0.22, 0.7, 0.12) * (0.25 + 0.05 * i), 0.024 * i) for i in range(12)])
    close = mix(burst(r, 0.8, 120, 42, 0.2) * 0.9, sweep_filter(white(r, 0.6), glide(0.6, 7500, 1200), 0.9) * decay(0.6, 0.13, 0.004) * 1.5)
    hall = mix(*[rim(r, f, 1.7, 2.5 + i, [(0, 0), (0.12, 1), (0.8, 0.5), (1.7, 0)]) * 0.6 for i, f in enumerate(LOW if form == 3 else (587.3, 740.0, 880.0))])
    return room(r, mix(frame(r, 150, 0.4) * 0.6, up, at(mix(close, splits(r, form, 0.12, 1.3), hall), 0.3)), "hangar", 0.24)


@forms(ID + "_passive_reflect_damage", "soft", 0.4, 2)
def reflect(r, form):
    f = float(r.choice(SPLIT))
    return room(r, mix(note(r, f, 0.35, 0.15, 0.7), at(note(r, f * 1.5, 0.3, 0.12) * 0.4, 0.04), thud(0.1, 230, 120, 0.03) * 0.4, rim(r, 440, 0.35) * (0.4 if form == 3 else 0.0)), "tight")


@forms(ID + "_fall", "land", 2.05)
def fall(r, form):
    # The mirror breaks at 0.3 s, his shield is flat by 0.91 s, he sinks at 1.2 s, and three panes land, each ringing its own sky.
    skies = ((0.94, 1174.7), (1.22, 880.0), (1.49, 587.3))
    lands = [at(mix(note(r, f, 0.6, 0.35) * 0.8, note(r, f * 1.5, 0.5, 0.25) * 0.15 * form, strike(r, "glass", f * 1.7, 0.08, 0.9, 0.06) * 0.5, thud(0.1, 210, 110, 0.025) * 0.5), t) for t, f in skies]
    down = mix(thud(0.4, 125, 48, 0.1), cloth(r, 0.35, 1.0), frame(r, 150, 0.4) * 0.6)
    return room(r, mix(rim(r, CLEAR, 0.32, 9.0) * 0.4, at(pane(r, 0.6, 1100, 1.2), 0.3), at(frame(r, 105, 0.6) * 0.8, 0.88), at(down, 1.2), *lands), "hangar", 0.2)


@forms("skin_cues/albedo_mirror_queen_kill", "soft", 1.2, 1, (1,))
def kill(r, _form):
    # The other one is folded into the mirror: the three notes run back into one.
    back = mix(*[at(note(r, f, 0.8, 0.3) * 0.6, 0.09 * i) for i, f in enumerate((1760.0, 1480.0, 1174.7))])
    return room(r, mix(suck(r, 0.28, 300, 4200, 2.0) * 0.6, back, at(mix(frame(r, 140, 0.5), note(r, 587.3, 1.0, 0.5)), 0.3)), "hangar", 0.24)
