"""Ghost In The Wires, Wiretap's Flagship skin: a telegraph in an empty
office, then an exchange with its dial tones and cords, then every line there
ever was, humming together a long way off."""
from kits.skins._harbor import forms_of
from kits.skins._wires import *
from studio import *

NAME = "skins/wiretap_ghost_in_the_wires_"
each = forms_of(NAME)
## The hum behind each form, and how much of it there is.
HUM = {1: [587.3], 2: [440.0, 587.3], 3: [293.7, 440.0, 587.3, 698.5]}


def line_of(r, form, marks=(1, 1, 3), f=1450.0):
    """What this form says: a rap of the telegraph, a plug and an open line, or all of them down the wire at once."""
    if form == 1:
        return sounder(r, marks, 0.034, f)
    if form == 2:
        return mix(plug(r), at(dial_tone(r, 0.22, 350 * f / 1450), 0.05) * 1.1)
    return mix(sounder(r, marks, 0.03, f * 1.1) * 0.7, dial_tone(r, 0.26, 350 * f / 1450) * 0.8, wires(r, 0.4, [q * f / 1450 for q in HUM[3]], [(0, 0), (0.03, 1), (0.4, 0)]))


def hum(r, form, d, amp=None):
    return wires(r, d, HUM[form], amp) * (0, 0.35, 0.55, 1.0)[form]


@each("attack", "attack", 2)
def attack(r, form):
    f = 1450 * r.choice([1.0, 1.122, 0.891])
    snap = mix(sounder(r, [1], 0.05, f), strike(r, "steel", f * 0.8, 0.1, 0.9, 0.16) * 0.4) if form == 1 else mix(plug(r, 0.8), at(dial_tone(r, 0.1, f * 0.24), 0.04) * 0.8) if form == 2 else line_of(r, 3, (1,), f)
    return cut(room(r, mix(snap, thump(0.1, 200, 90, 0.025) * 0.9, whoosh(r, 0.15, 600, 2400, 0.3) * 0.5, smack(r, 0.02, 1200, 7000, 0.003) * 0.4), "tight"), 0.27, 0.07)


@each("q")
def sends(r, form):
    # One message, sent hard, and the wire singing as it goes.
    return cut(room(r, mix(key(r, 0.5), at(line_of(r, form), 0.02) * 1.2, thump(0.16, 220, 88, 0.045), whoosh(r, 0.36, 480, 3000, 0.25) * 0.5, at(hum(r, form, 0.5), 0.05)), "deck", 0.16), 0.62, 0.2)


@each("q_repeat")
def sends_again(r, form):
    # The same message out of the far end: thin, torn, and twice more behind itself.
    said = speaker(line_of(r, form), 2.4)
    return cut(room(r, mix(said, at(said, 0.16) * 0.5, at(said, 0.31) * 0.25, thump(0.12, 200, 90, 0.035) * 0.6, hum(r, form, 0.6) * 0.8), "cave", 0.16), 0.72, 0.3)


@each("q_impact", "hit", 1, (1,))
def arrives(r, form):
    return cut(room(r, mix(thump(0.18, 185, 65, 0.05), sounder(r, [1, 1], 0.03, 1100) * 0.8, arc(r, 0.16, 0.4) * 0.3, smack(r, 0.05, 800, 7000, 0.01)), "tight"), 0.32, 0.1)


@each("w", "cast", 1, (1,))
def crossed_lines(r, form):
    # The hook rattled three times, harder each time. The block drops at half a second.
    return cut(room(r, mix(key(r), *[at(mix(key(r, 0.7), dial_tone(r, 0.07, 480) * 0.8), 0.07 + 0.14 * i) * (0.6 + 0.2 * i) for i in range(3)], wires(r, 0.5, [440, 587.3], [(0, 0), (0.48, 1), (0.5, 0)]) * 0.5), "tight"), 0.5, 0.04)


@each("w_land", "land")
def line_goes_dead(r, form):
    # Every tone at once, chopped, and then the line is simply gone.
    d = 0.34
    chop = lp((np.sin(2 * math.pi * 21 * tt(d)) > -0.2) * 1.0, 400)
    if form == 1:
        said = fit(sounder(r, [1] * 5, 0.026, 900), d) * 1.3
    else:
        said = drive(mix(dial_tone(r, d, 240), dial_tone(r, d, 310), dial_tone(r, d, 175) * (form == 3), bp(white(r, d), 500, 4200) * 0.35), 2.4) * chop
    return cut(room(r, mix(thump(0.3, 165, 50, 0.08) * 1.3, said * 0.8 * line(d, (0, 1), (d - 0.03, 0.7), (d, 0)), smack(r, 0.05, 700, 7000, 0.01), at(plug(r, 1.3), d - 0.03) * 0.8, hum(r, form, 0.5, [(0, 1), (0.34, 0.8), (0.36, 0)]) * 0.8), "deck", 0.14), 0.62, 0.2)


@each("w_impact", "hit", 1, (1,))
def cut_off(r, form):
    return cut(room(r, mix(thump(0.13, 180, 75, 0.035), dial_tone(r, 0.14, 300) * 0.9, at(key(r, 0.8), 0.14)), "tight"), 0.28, 0.07)


@each("e")
def down_the_line(r, form):
    # It goes to signal and runs: the code speeds up, or the dial spins, or the whole exchange leans forward.
    run = {1: lambda: mix(*[at(sounder(r, [1], 0.02, 1300 * 1.04 ** i) * 0.7, 0.55 * (1 - 0.82 ** i) / (1 - 0.82 ** 12)) for i in range(12)]),
           2: lambda: mix(rotary(r, 0.42, 11), dial_tone(r, 0.5, 350, [(0, 0), (0.4, 0.8), (0.5, 0)]) * 0.7),
           3: lambda: mix(far_lines(r, 0.65, None, 6) * 0.9, rotary(r, 0.4, 12, 1200) * 0.5)}[form]()
    whine = tone(glide(0.6, 420, 1500)) * bell(0.6, 0.6, 1.4) * 0.16
    return cut(room(r, mix(key(r, 0.7), at(run, 0.03), whoosh(r, 0.55, 380, 3400, 0.5, 1.3, 0.5) * 0.7, whine, arc(r, 0.4, 0.4) * 0.2, at(thump(0.15, 170, 80, 0.045), 0.03), hum(r, form, 0.65)), "tight"), 0.72, 0.2)


@each("r", "ult", 1, (2, 3))
def reconnects(r, form):
    # Cords pulled in a row, a dead stop, and one plug driven home. What was caught follows at once.
    pulled = mix(*[at(plug(r, 1.0 - 0.06 * i) * 0.6, 0.055 * i) for i in range(5)])
    home = mix(plug(r, 1.5) * 1.3, thump(0.32, 150, 52, 0.09) * 1.3)
    tail = dial_tone(r, 0.4, 350, [(0, 0), (0.02, 1), (0.4, 0)]) * 0.8 if form == 2 else mix(wires(r, 0.75, HUM[3], [(0, 0), (0.06, 1), (0.75, 0)]) * 1.3, far_lines(r, 0.6) * 0.6)
    return cut(room(r, mix(pulled, reel(r, 0.3, 4.2, 1.2, 0.5)[::-1] * 0.5, at(home, 0.36), at(tail, 0.37)), "deck", 0.14), 0.92, 0.3)


@each("r_static", "ult", 1, (2,))
def nobody_there(r, form):
    # The line opens on nothing: wind in the wire, a howl, and the ringing of a phone nobody is near.
    d = 0.95
    roar = drive(bp(white(r, d), 350, 5000) * slow(r, d, 26, 0.4, 1.0), 2.2) * line(d, (0, 0), (0.012, 1), (0.4, 0.6), (d, 0)) * 0.55
    return cut(room(r, mix(roar, wires(r, d, [220, 293.7, 440, 622], [(0, 0), (0.02, 1), (d, 0)]) * 1.4, boom(r, 0.8, 130, 42, 0.2), at(ringer(r, 0.3, 900), 0.12) * 0.5), "deck", 0.2), 1.05, 0.4)


@each("passive", "soft", 1, (1, 2))
def recorded(r, form):
    # A message taken down: two raps and a rest, or a cord and one short ring.
    x = mix(sounder(r, [1, 3], 0.04), at(key(r, 0.4), 0.3)) if form == 1 else mix(plug(r, 0.9), at(ringer(r, 0.12, 1250, 24), 0.1))
    return cut(room(r, mix(x, hum(r, form, 0.35)), "tight"), 0.42, 0.12)


@each("switched", "soft", 1, (1,))
def other_line(r, form):
    # One cord out, another in.
    return cut(room(r, mix(plug(r, 0.8) * 0.6, at(plug(r, 1.1), 0.11)), "tight"), 0.26, 0.07)


@each("bite", "soft", 1, (1,))
def one_letter(r, form):
    return cut(room(r, sounder(r, [1], 0.04, 1800), "tight"), 0.16, 0.05)


@each("bite_hit", "hit", 1, (1,))
def letter_back(r, form):
    return cut(room(r, mix(speaker(sounder(r, [1, 1], 0.025, 1600), 2.8), thump(0.12, 225, 95, 0.03), smack(r, 0.04, 1200, 7000, 0.006) * 0.6), "tight"), 0.24, 0.07)


@each("fall", "land", 1, (1, 3))
def last_cord(r, form):
    # Its lights go out one by one (0.10, 0.26, 0.43 s) and the hum thins with each. It pulls the last cord itself at 0.59 s.
    # The coat keeps its shape until 0.85 s, comes down empty and lies flat at 1.42 s. One tick of the sounder after it.
    out = mix(*[at(mix(plug(r, 1.0 + 0.15 * i), sounder(r, [1], 0.03, 1450 * 0.85 ** i) * 0.7) * 0.6, t) for i, t in enumerate((0.10, 0.26, 0.43))])
    line_ = wires(r, 0.6, HUM[form] if form == 3 else [293.7, 587.3], [(0, 0.9), (0.1, 0.9), (0.14, 0.6), (0.26, 0.6), (0.3, 0.35), (0.57, 0.35), (0.6, 0)])
    pulled = mix(plug(r, 1.5) * 1.3, arc(r, 0.12, 0.6) * 0.5, thump(0.2, 170, 65, 0.05))
    coat = mix(cloth(r, 0.45, 0.7) * 1.1, at(cloth(r, 0.25, 1.0), 0.32) * 1.2, at(thump(0.3, 125, 55, 0.07), 0.5) * 1.1, at(smack(r, 0.05, 300, 2400, 0.012), 0.5) * 0.5)
    after = at(far_lines(r, 0.4, None, 3) * 0.7, 1.05) if form == 3 else at(sounder(r, [1], 0.04, 1200) * 0.35, 1.5)
    return cut(room(r, mix(out, line_ * 1.3, at(pulled, 0.57), at(coat, 0.9), after), "deck", 0.18), 1.66, 0.12)
