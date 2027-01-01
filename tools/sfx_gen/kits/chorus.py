"""Chorus: a comms mast that sings. Voices stacked through a radio dish: in tune for friends, torn for enemies."""
from build import sound
from studio import *

## Where a mouth resonates, three bands to a vowel.
VOWEL = {"ah": (730, 1150, 2600), "oh": (480, 850, 2500), "oo": (330, 760, 2300), "ee": (300, 2150, 2950), "eh": (560, 1780, 2550)}
## Chorus's own chord (D, A, D, F sharp, A): every clean sound is cut from it.
CHORD = (146.8, 220.0, 293.7, 370.0, 440.0)


def sing(r, d, notes, vowel="ah", amp=None, to=None, voices=3, air=0.12):
    """A choir on `notes` (numbers or curves), sliding from one vowel to another."""
    src = np.zeros(n_of(d))
    for f in notes:
        f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
        for _ in range(voices):
            vib = 1 + 0.006 * np.sin(2 * math.pi * r.uniform(4.8, 6.0) * tt(d) + r.uniform(0, 6)) + r.uniform(-0.005, 0.005)
            src += tone(f * vib, shape="saw", ph=r.uniform(0, 6))
    src = src / (len(notes) * voices) ** 0.5 + white(r, d) * air

    def mouth(v):
        return sum(bp(src, c * 0.88, c * 1.13, 1) * g for c, g in zip(VOWEL[v], (1.0, 0.7, 0.35)))
    x = mouth(vowel)
    if to:
        k = np.linspace(0, 1, len(x))
        x = x * (1 - k) + mouth(to) * k
    return x * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def dish(x, grit=1.3):
    """The voice sent through a metal dish: narrower, a little driven."""
    return drive(bp(x, 260, 5200, 1), grit)


def servo(r, d, a=500, b=900):
    """The crown turning on its stalk."""
    return (tone(glide(d, a, b)) * 0.4 + tone(glide(d, a * 2.7, b * 2.7), shape="saw") * 0.12) * bell(d, 0.4, 1.0) * slow(r, d, 30, 0.6, 1.0)


@sound("attacks/chorus", "attack", 3)
def attack(r):
    # One short note off the dish, a different one each time.
    f = r.choice([293.7, 370.0, 440.0])
    return room(r, mix(dish(sing(r, 0.26, (f, f * 2), "ah", [(0, 0), (0.012, 1), (0.1, 0.6), (0.26, 0)], "oh")) * 1.2, thump(0.1, 230, 120, 0.025) * 0.5, smack(r, 0.03, 900, 5000, 0.005) * 0.4), "deck")


@sound("attacks/hit_chorus", "hit", 2)
def attack_hit(r):
    return room(r, mix(dish(sing(r, 0.16, (440, 466), "eh", [(0, 1), (0.16, 0)]), 2.5), thump(0.14, 190, 85, 0.035)), "tight")


@sound("champions/chorus_q")
def uplink(r):
    # The mast springs up, the crown whirls, and the carrier climbs with quick little pulses.
    d = 0.95
    run = mix(*[at(sing(r, 0.2, (f,), "ee" if i % 2 else "eh", [(0, 0), (0.01, 1), (0.2, 0)]), 0.05 + 0.075 * i) * (0.6 + 0.08 * i) for i, f in enumerate((293.7, 370.0, 440.0, 587.3, 740.0, 880.0))])
    lift = sing(r, d, (glide(d, 146.8, 293.7, 0.5), glide(d, 220, 440, 0.5)), "oo", [(0, 0), (0.1, 0.8), (0.5, 0.6), (d, 0)], "ee")
    return room(r, mix(servo(r, 0.35, 420, 1500), whoosh(r, 0.4, 350, 2100, 0.45) * 0.6, dish(run) * 0.9, dish(lift) * 0.8), "deck", 0.22)


@sound("champions/chorus_w")
def patch_note(r):
    # The mast leans over and tries one syllable; what follows depends on the chord.
    return room(r, mix(servo(r, 0.25, 700, 480) * 0.7, dish(sing(r, 0.22, (293.7, 146.8), "oh", [(0, 0), (0.02, 1), (0.22, 0)]), 1.1) * 0.9, whoosh(r, 0.3, 400, 1500, 0.3) * 0.3), "deck", 0.2)


@sound("champions/chorus_mend")
def patch_note_resonance(r):
    # On Resonance: one warm phrase, sung to one person.
    lead = mix(*[at(sing(r, dd, (f, f / 2), "oh", [(0, 0), (0.05, 1), (dd * 0.6, 0.8), (dd, 0)], "ah"), t) for t, dd, f in ((0.02, 0.4, 293.7), (0.24, 0.42, 370.0), (0.46, 0.85, 440.0))])
    return cut(room(r, mix(dish(lead, 1.1) * 1.3, sing(r, 1.3, CHORD[:3], "oo", [(0, 0), (0.45, 0.6), (1.3, 0)]) * 0.8), "cave", 0.2), 1.5, 0.45)


@sound("champions/chorus_harsh")
def patch_note_dissonance(r):
    # On Dissonance: two voices a half step apart that will not settle.
    d = 0.9
    clash = drive(sing(r, d, (277.2, 293.7, 415.3), "eh", [(0, 0), (0.04, 1), (0.5, 0.6), (d, 0)], "ee"), 3.0) * slow(r, d, 16, 0.5, 1.0)
    return room(r, mix(clash, tone(glide(d, 1480, 1560), shape="saw") * line(d, (0, 0), (0.3, 0.08), (d, 0))), "deck", 0.2)


@sound("champions/chorus_echo", "hit")
def patch_note_echo(r):
    # The note snaps back at whoever hit them.
    return room(r, mix(drive(sing(r, 0.35, (311.1, 440.0, 466.2), "ee", [(0, 0), (0.008, 1), (0.12, 0.4), (0.35, 0)], "eh"), 5.0), smack(r, 0.05, 1500, 9000, 0.008) * 0.8, thump(0.15, 210, 85, 0.04) * 0.6), "deck")


@sound("champions/chorus_e")
def feedback(r):
    # Rears back, then the same voice howls through its own speaker.
    d = 0.6
    howl = tone(line(d, (0, 740), (0.05, 1480), (0.2, 1318), (d, 988)) * slow(r, d, 24, 0.97, 1.03))
    torn = drive(sing(r, d, (185.0, 196.0, 277.2, 293.7 * 1.03), "eh", [(0, 1), (0.25, 0.7), (d, 0)], "ah"), 5.0) * (0.55 + 0.45 * np.sign(np.sin(2 * math.pi * 31 * tt(d))))
    return room(r, mix(smack(r, 0.05, 700, 7000, 0.01), thump(0.2, 200, 70, 0.05) * 0.8, torn * 0.9, howl * line(d, (0, 0), (0.05, 0.5), (0.25, 0.25), (d, 0)), whoosh(r, 0.4, 500, 2600, 0.2) * 0.6), "deck")


@sound("champions/chorus_e_impact", "hit", 2)
def feedback_hit(r):
    d = 0.3
    return room(r, mix(drive(sing(r, d, (207.7, 220.0, 311.1), "eh", [(0, 1), (d, 0)]), 6.0) * 0.8, tone(glide(d, 1700, 700)) * decay(d, 0.06) * 0.35, thump(0.2, 180, 65, 0.05)), "deck")


@sound("champions/chorus_r", "ult")
def broadcast(r):
    # Every voice at once: the chord stacks from the bottom up, opens wide and rings out over the whole map.
    d = 2.6
    parts = mix(*[at(sing(r, d - 0.09 * i, (f,), "oo" if i < 2 else "ah", [(0, 0), (0.09, 0.9), (0.7, 1), (1.5, 0.55), (d - 0.09 * i, 0)], "ah", 4), 0.03 + 0.09 * i) for i, f in enumerate(CHORD + (587.3, 740.0, 880.0))])
    sent = mix(*[at(sing(r, 0.5, (587.3, 880.0), "ee", [(0, 0), (0.03, 1), (0.5, 0)]), 0.75 + 0.28 * i) * (0.5 - 0.1 * i) for i in range(4)])
    return cut(room(r, mix(servo(r, 0.3, 380, 900) * 0.6, boom(r, 1.0, 110, 50, 0.22) * 0.5, dish(parts, 1.15) * 1.3, dish(sent) * 0.6, whoosh(r, 0.8, 250, 1800, 0.4) * 0.5), "cave", 0.3), 2.95, 0.7)


@sound("champions/chorus_passive_shield_allies", "soft")
def resonance(r):
    d = 0.7
    return cut(room(r, mix(sing(r, d, (293.7, 370.0, 440.0), "oo", [(0, 0), (0.08, 1), (d, 0)], "oh"), strike(r, "glass", 880, d, 0.3, 0.3, 0.003) * 0.35), "cave", 0.2), 0.95, 0.4)


@sound("champions/chorus_passive_damage_enemies", "soft")
def dissonance(r):
    d = 0.6
    return room(r, mix(drive(sing(r, d, (277.2, 293.7, 415.3), "eh", [(0, 0), (0.015, 1), (0.25, 0.5), (d, 0)], "oh"), 4.0), thump(0.2, 190, 75, 0.05) * 0.5) , "deck")


@sound("champions/chorus_fall", "land")
def fall(r):
    # The song runs down like a slowing tape; the mast drops on its pod at 0.57 s, bounces once and bows, and one voice is left.
    d = 0.95
    slump = sing(r, d, tuple(line(d, (0, f), (0.25, f * 0.92), (d, f * 0.32)) for f in CHORD[1:]), "ah", [(0, 1), (0.6, 0.7), (d, 0)], "oo")
    clank = mix(strike(r, "iron", 175, 1.0, 0.8, 0.7), strike(r, "plate", 390, 0.5, 0.9, 0.5) * 0.7, thump(0.4, 130, 45, 0.1) * 1.2)
    return room(r, mix(dish(slump), at(clank, 0.57) * 1.1, at(clank, 0.9) * 0.3, at(sing(r, 0.5, (146.8,), "oo", [(0, 0), (0.1, 1), (0.5, 0)], None, 1), 1.0) * 0.7, at(arc_down(r), 0.62) * 0.3), "deck", 0.22)


def arc_down(r):
    return arc(r, 0.4, 0.5)


@sound("bodies/chorus_loop", "loop", 1, True)
def humming(r):
    # Mouth closed, always humming.
    d = 7.0
    return sum(sing(r, d, (f,), "oo", [(0, 1), (d, 1)], None, 2, 0.04) * slow(r, d, 0.7, 0.25, 1.0) for f in CHORD[:4])
