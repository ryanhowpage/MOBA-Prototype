"""Last Trumpet (Klaxon): a cracked bugle, then a brass section, then one huge
clean note. The call is the bugle's own four notes: G, C, E and the G above."""
from build import sound
from kits.skins._loud import *
from studio import *

own = staged("klaxon_last_trumpet")
G, C, E, G2, C2 = 196.0, 261.6, 329.6, 392.0, 523.3


def blow(r, f, n, d, amp=None):
    """The note `n` on what it carries in this form."""
    if f == 1:
        return bugle(r, n, d, amp, 0.55)
    if f == 2:
        return brass(r, (n, n * 0.75, n * 0.5), d, 2700, amp, 2)
    return mix(brass(r, (n, n * 1.5, n * 0.5), d, 3600, amp, 3), organ(r, (n * 0.5, n), d, (1, 2), amp) * 0.5, tone(np.full(n_of(d), n * 0.25)) * 0.35 * line(d, *(amp or [(0, 0), (0.04, 1), (d, 0)])))


def dust(r, d=0.4):
    """Grit shaken off the deck."""
    return scatter(r, d, [(0, 90), (d, 10)], lambda q: bp(white(q, 0.015), 900, 5200) * decay(0.015, 0.003, 0.0003) * 1.4, [(0, 1), (d, 0.1)], 0.5) * 0.5


@own("attack", "attack", 3)
def attack(r, f):
    # The fist lands first; the bell on its arm honks with it.
    n = float(r.choice([C, E, G2]))
    fist = mix(strike(r, "plate", 260, 0.2, 0.85, 0.35), thump(0.2, 180, 62, 0.05) * 1.2, smack(r, 0.03, 700, 5000, 0.005) * 0.6)
    return room(r, mix(fist, at(blow(r, f, n, 0.22, [(0, 0), (0.012, 1), (0.1, 0.7), (0.22, 0)]), 0.015) * 0.8), "deck")


@own("q")
def blast(r, f):
    # One hard note straight ahead, and it keeps going down the line without the player.
    d = 0.62
    return room(r, mix(blow(r, f, G2 if f < 3 else C, d, [(0, 0), (0.02, 1), (0.28, 0.85), (d, 0)]), at(whoosh(r, 0.45, 350, 1700, 0.3) * 0.5, 0.05), at(dust(r, 0.4), 0.06) * 0.8, thump(0.26, 150, 55, 0.07) * (0.5 + 0.2 * f)), "hangar", 0.16)


@own("q_impact", "hit", 2, (1,))
def blast_hit(r, f):
    # It goes through them, and every loose plate buzzes at its pitch.
    d = 0.26
    buzz = bp(np.sign(tone(np.full(n_of(d), G2 * r.uniform(0.98, 1.02)))) * white(r, d) + tone(np.full(n_of(d), G2), shape="saw"), 350, 3800) * line(d, (0, 1), (d, 0))
    return room(r, mix(buzz * 0.8, strike(r, "plate", 420, 0.25, 0.9, 0.3) * 0.7, thump(0.2, 175, 60, 0.05), dust(r, 0.2) * 0.8), "deck")


@own("w")
def hold_the_line(r, f):
    # Shields drop into place, then two long horns sound a low guard note.
    shields = mix(*[at(mix(strike(r, "plate", 190 + 28 * i, 0.25, 0.85, 0.4), thump(0.16, 150, 62, 0.04)), 0.045 * i) for i in range(3 + f)]) * 0.8
    d = 0.95
    guard = blow(r, f, G if f > 1 else C, d, [(0, 0), (0.06, 1), (0.6, 0.85), (d, 0)])
    return room(r, mix(shields, at(guard, 0.1)), "hangar", 0.16)


@own("w_impact", "hit", 2, (1,))
def answer(r, f):
    return room(r, mix(brass(r, (G2, C2), 0.26, 3000, [(0, 0), (0.01, 1), (0.26, 0)]), thump(0.24, 160, 54, 0.06) * 1.1, strike(r, "bell", 520, 0.3, 0.9, 0.12) * 0.35), "deck")


@own("e")
def charge(r, f):
    # The charge: three quick, one held, over running iron feet.
    call = mix(*[at(blow(r, f, n, d, [(0, 0), (0.012, 1), (d * 0.75, 0.85), (d, 0)]), t) for n, t, d in ((C, 0.0, 0.08), (C, 0.09, 0.08), (E, 0.18, 0.08), (G2, 0.27, 0.45))])
    feet = mix(*[at(mix(strike(r, "iron", 140, 0.16, 0.7, 0.14), thump(0.15, 140, 58, 0.04)), t) for t in (0.02, 0.14, 0.26, 0.38)])
    return room(r, mix(call, feet * 0.7, dust(r, 0.5) * 0.5), "deck", 0.2)


@own("e_impact", "hit", 2, (1,))
def charge_hit(r, f):
    return room(r, mix(strike(r, "plate", 175, 0.35, 0.95, 0.5), thump(0.32, 165, 48, 0.08) * 1.4, smack(r, 0.05, 500, 5000, 0.009), at(bugle(r, C, 0.2, [(0, 0), (0.01, 1), (0.2, 0)], 0.7), 0.02) * 0.6), "deck")


@own("r", "ult")
def last_call(r, f):
    # The call climbs for the 0.75 s of the warning, and lands on the note it was all for.
    rise = mix(*[at(blow(r, f, n, 0.24, [(0, 0), (0.02, 0.8), (0.19, 0.8), (0.24, 0)]), t) * a for n, t, a in ((G, 0.0, 0.55), (C, 0.19, 0.65), (E, 0.38, 0.75), (G2, 0.56, 0.85))])
    d = 1.5 if f < 3 else 1.9
    amp = [(0, 0), (0.03, 1), (d * 0.6, 0.85), (d, 0)]
    if f == 1:
        note = bugle(r, C2 * line(d, (0, 1), (d * 0.7, 1), (d, 0.96)), d, amp, 0.8)
    elif f == 2:
        note = brass(r, (C, E, G2, C2), d, 3200, amp, 3)
    else:
        note = mix(brass(r, (C / 2, C, C2), d, 4200, amp, 4), organ(r, (C / 2, C), d, (0.5, 1, 2, 3), amp) * 0.9, at(strike(r, "bell", C, d, 0.7, 0.7, 0.003), 0.0) * 0.5)
    hit = mix(burst(r, 0.7, 130, 42, 0.14), smack(r, 0.06, 400, 5000, 0.01), dust(r, 0.8) * 1.2)
    return cut(room(r, mix(rise, at(note, 0.75) * 1.1, at(hit, 0.75) * (0.6 + 0.15 * f)), "hangar", 0.26), 2.95, 0.6)


@own("passive", "soft")
def to_me(r, f):
    # Two notes: over here.
    return room(r, mix(blow(r, f, C, 0.11, [(0, 0), (0.01, 1), (0.11, 0)]), at(blow(r, f, G2, 0.3, [(0, 0), (0.012, 1), (0.3, 0)]), 0.11)), "deck", 0.2)


@own("death", DYING)
def last_breath(r, f):
    # The horns go up by 0.26 s, the note wavers and cracks at 0.67 s, and after that it is only air. One horn squeaks last, at 1.58 s.
    n = C2 if f < 3 else C
    d = 0.5
    note = blow(r, f, n, d, [(0, 0), (0.05, 0.8), (0.26, 1), (0.42, 0.7), (d, 0)])
    w = 0.5
    crack = bugle(r, n * line(w, (0, 1), (0.28, 0.93), (w, 0.6)) * (1 + 0.03 * np.sin(2 * math.pi * 10.5 * tt(w))), w, [(0, 0.2), (0.08, 0.9), (0.33, 0.6), (w, 0)], 1.0)
    air = bp(pink(r, 0.7), 400, 2600) * line(0.7, (0, 0), (0.12, 0.7), (0.7, 0)) * slow(r, 0.7, 14, 0.3, 1.0)
    squeak = bugle(r, glide(0.24, C2, C2 * 0.8), 0.24, [(0, 0), (0.05, 0.6), (0.24, 0)], 1.0) * (0.5 + 0.5 * (np.sin(2 * math.pi * 16 * tt(0.24)) > 0))
    return cut(room(r, mix(note, at(crack, 0.32), at(air, 0.68), at(squeak, 1.38) * 0.4), "hangar", 0.2), 2.3, 0.5)


@own("fall", "land", 1, (1,))
def topple(r, f):
    # It sits down hard at 1.02 s and tips onto its side at 1.36 s, horns and all.
    sit = mix(strike(r, "plate", 150, 0.5, 0.75, 0.5), thump(0.4, 125, 44, 0.1) * 1.3, dust(r, 0.3) * 0.7)
    side = mix(strike(r, "plate", 118, 0.8, 0.85, 0.7), strike(r, "iron", 95, 0.6, 0.7, 0.3) * 0.7, thump(0.5, 118, 40, 0.13) * 1.5, dust(r, 0.5))
    bells = mix(*[at(strike(r, "bell", n, 0.5, 0.8, 0.12), t) for n, t in ((523, 0.0), (440, 0.09), (587, 0.2))])
    return room(r, mix(at(sit, 1.0) * 0.8, at(side, 1.35) * 1.3, at(bells, 1.36) * 0.35), "deck", 0.2)


@sound("skins/klaxon_last_trumpet_loop", "loop", 1, True)
def open_bells(r):
    # Wind across the mouths of its horns: they hum by themselves.
    d = 4.6
    x = sum(tone(np.full(n_of(d), n)) * slow(r, d, 0.7, 0.1, 1.0) * g for n, g in ((98.0, 0.6), (196.0, 0.8), (294.0, 0.6), (392.0, 0.5), (588.0, 0.2)))
    return x * 0.4 + bp(pink(r, d), 220, 1100) * slow(r, d, 1.2, 0.2, 0.6)


@sound("skin_cues/klaxon_last_trumpet_kill", "soft")
def taps(r):
    # Two notes of a bugle a long way off.
    x = mix(brass(r, (G2,), 0.24, 1700, None, 1), at(brass(r, (C2,), 0.6, 1700, [(0, 0), (0.03, 1), (0.6, 0)], 1), 0.22))
    return room(r, x, "hangar", 0.34)
