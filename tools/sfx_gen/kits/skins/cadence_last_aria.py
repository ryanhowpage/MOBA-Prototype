"""Last Aria (Cadence): one soprano on an empty stage, then a choir behind her,
then a full pipe organ under both. Her phrase climbs D, F, A and lands on the D
above, and comes back in most of her spells."""
from build import sound
from kits.skins._loud import *
from studio import *

own = staged("cadence_last_aria")
D, F, G, A, BB, D2, E2, F2, A2 = 293.7, 349.2, 392.0, 440.0, 466.2, 587.3, 659.3, 698.5, 880.0


def page(r, d=0.22):
    """Sheet music turned over."""
    return bp(white(r, d), 1200, 7000) * slow(r, d, 45, 0.1, 1.0) * bell(d, 0.4, 1.2) * 0.9


def behind(r, f, notes, d, amp=None, vowel="ah"):
    """Whoever sings behind her by now."""
    out = np.zeros(n_of(d))
    if f > 1:
        out = mix(out, choir(r, notes, d, vowel, None, amp) * 0.75)
    if f > 2:
        out = mix(out, organ(r, notes, d, (0.5, 1, 2, 4), amp) * 0.8)
    return out


@own("attack", "attack", 3)
def attack(r, f):
    # One short sung note, thrown like a flower.
    n = float(r.choice([A, D2, F2]))
    return room(r, mix(solo(r, [(0, n * 0.94), (0.03, n), (0.3, n)], 0.3, "eh", "oo", [(0, 0), (0.012, 1), (0.12, 0.6), (0.3, 0)]), smack(r, 0.03, 900, 5000, 0.004) * 0.4,
                       behind(r, f, (n, n / 1.5), 0.3, [(0, 0), (0.015, 0.8), (0.3, 0)], "eh")), "deck", 0.18)


@own("q")
def signal(r, f):
    # Three notes up and one held: the page flies on the last.
    line_ = [(0, D2), (0.09, D2), (0.11, F2), (0.2, F2), (0.22, A2), (0.65, A2)]
    return room(r, mix(solo(r, line_, 0.65, "ah", "oo", [(0, 0), (0.02, 1), (0.4, 0.9), (0.65, 0)]), at(page(r), 0.03) * 0.7,
                       at(behind(r, f, (D, F, A), 0.5), 0.1) * 0.8), "hangar", 0.2)


@own("q_impact", "hit", 2, (1,))
def signal_hit(r, f):
    n = float(r.choice([A2, D2 * 2]))
    return room(r, mix(solo(r, [(0, n), (0.28, n)], 0.28, "ee", None, [(0, 0), (0.008, 1), (0.28, 0)]) * 0.8, strike(r, "glass", n, 0.3, 0.8, 0.2, 0.002) * 0.4, page(r, 0.12) * 0.7, thump(0.14, 190, 80, 0.03) * 0.6), "deck")


@own("w")
def uptempo(r, f):
    # Quick runs up the scale over four beats, and the stage boards stamp with it.
    run = [(D2, 0.0), (E2, 0.1), (F2, 0.2), (A2, 0.3)]
    voice = mix(*[at(solo(r, [(0, n * 0.97), (0.02, n), (d, n)], d, "ah", None, [(0, 0), (0.012, 1), (d * 0.6, 0.7), (d, 0)]), t) for (n, t), d in zip(run, (0.13, 0.13, 0.13, 0.5))])
    boards = mix(*[at(mix(strike(r, "wood", 170, 0.14, 0.7, 2.0), thump(0.14, 150, 70, 0.03)), t) for t in (0.0, 0.1, 0.2, 0.3)])
    back = mix(*[at(behind(r, f, c, d, [(0, 0), (0.015, 1), (d, 0)]), t) for c, d, t in (((D, A), 0.13, 0.0), ((F, A), 0.13, 0.2), ((D, F, A), 0.5, 0.3))])
    return room(r, mix(voice, boards * 0.6, back * 0.75), "hangar", 0.16)


@own("e")
def hush(r, f):
    # The note that breaks glasses: it rises until the air itself tears.
    d = 0.75
    cry = drive(solo(r, [(0, A), (0.12, A2), (0.5, A2 * 1.06), (d, D2)], d, "eh", "ah", [(0, 0.2), (0.08, 1), (0.45, 0.9), (d, 0)]), 2.2)
    tear = bp(white(r, d), 900, 6200) * (slow(r, d, 70) > 0.45) * line(d, (0, 0), (0.06, 1), (0.4, 0.4), (d, 0))
    return room(r, mix(cry, tear * 0.6, whoosh(r, 0.5, 400, 2400, 0.25) * 0.5, behind(r, f, (D, D * 1.06, A), d, [(0, 0), (0.05, 1), (0.4, 0.7), (d, 0)], "eh")), "hangar", 0.16)


@own("e_impact", "hit", 2, (1,))
def hush_hit(r, f):
    # A page torn across, and the note choked with it.
    rip = bp(white(r, 0.2), 1000, 7500) * (slow(r, 0.2, 90) > 0.35) * line(0.2, (0, 1), (0.2, 0))
    return room(r, mix(rip * 1.4, solo(r, [(0, A2), (0.1, F2), (0.2, D)], 0.2, "eh", "oo", [(0, 1), (0.1, 0.7), (0.2, 0)]) * 0.7, thump(0.18, 170, 60, 0.04)), "deck")


@own("r", "ult")
def aria(r, f):
    # Lamps thunk on one by one, and then the last aria: a long high note over all she has.
    d = 2.2 if f < 3 else 2.5
    lamps = mix(*[at(mix(strike(r, "plate", 420 + 60 * i, 0.14, 0.9, 0.3), thump(0.14, 170, 80, 0.035)), 0.07 * i) for i in range(1 + f)])
    note = solo(r, [(0, D2), (0.22, F2), (0.26, A2), (0.7, A2), (0.8, D2 * 2), (d, D2 * 2)], d, "oo", "ah", [(0, 0), (0.06, 0.8), (0.9, 1), (d * 0.75, 0.7), (d, 0)])
    first = behind(r, f, (D, F, A), 0.9, [(0, 0), (0.12, 1), (0.7, 0.8), (0.9, 0)])
    last = behind(r, f, (D, G, BB, D2) if f < 3 else (D, A, D2, F2), d - 0.75, [(0, 0), (0.08, 1), (0.8, 0.8), (d - 0.75, 0)])
    return cut(room(r, mix(lamps * 0.8, note, at(first, 0.1), at(last, 0.75) * 1.1), "hangar", 0.28), 2.9, 0.6)


@own("death", DYING)
def last_note(r, f):
    # Up to the high note by 0.27 s, held, and her breath is gone by 0.94 s. The hall holds it longer than she does.
    d = 0.96
    note = solo(r, [(0, D2), (0.05, D2), (0.24, A2), (0.62, A2), (d, A2 * 0.94)], d, "ah", "oo", [(0, 0), (0.05, 0.7), (0.27, 1), (0.62, 0.8), (d, 0)])
    hall = tone(np.full(n_of(1.7), A2)) * line(1.7, (0, 0), (0.4, 0.3), (0.7, 0.24), (1.7, 0))
    return cut(room(r, mix(note, at(hall, 0.4) * 0.6, at(behind(r, f, (D, A), 1.7, [(0, 0), (0.35, 0.6), (0.6, 0.5), (1.7, 0)], "oo"), 0.35) * 0.7), "hangar", 0.3), 2.5, 0.8)


@own("fall", "land", 1, (1,))
def fall(r, f):
    # She turns once on her way down, is on her knees by 1.23 s, and the hand with the lyre falls last, at 1.58 s.
    gown = mix(cloth(r, 0.35, 0.8), at(cloth(r, 0.35, 0.9), 0.25)) * 0.7
    knees = mix(strike(r, "wood", 120, 0.35, 0.6, 2.4), thump(0.35, 125, 48, 0.09) * 1.2)
    hand = mix(strike(r, "wood", 210, 0.15, 0.5, 1.8), strike(r, "steel", D2, 0.5, 0.5, 0.2) * 0.35)
    return room(r, mix(at(gown, 0.75), at(knees, 1.2) * 1.3, at(hand, 1.57) * 0.55), "deck", 0.2)


@sound("skin_cues/cadence_last_aria_kill", "soft")
def bravo(r):
    # One rose on the boards, and one sung note for whoever it was.
    return room(r, mix(solo(r, [(0, A2), (0.12, A2), (0.15, D2 * 2), (0.6, D2 * 2)], 0.6, "ah", "oo") * 0.8, at(strike(r, "wood", 260, 0.12, 0.4, 1.6) * 0.5, 0.05)), "hangar", 0.26)
