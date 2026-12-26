"""Bell Founder (Crucible): real bell notes, one for each ability, cast bronze
and the slosh of the ladle. The peal is G, B, D, G; her last bell is cracked."""
from build import sound
from studio import *
from kits.skins._fire_rock import *

ID = "skins/crucible_bell_founder_"
Q, W, E, R = 587.33, 493.88, 783.99, 196.0


def pour(r, d, amp=None):
    """Bronze running: a thick, bubbling hiss."""
    blobs = scatter(r, d, 40, lambda q: tone(glide(0.06, q.uniform(160, 300), q.uniform(380, 700))) * decay(0.06, 0.016, 0.002), amp, 0.4) * 0.7
    return mix(blobs, gas(r, d, 2300, 0.7, amp) * 0.5, fire(r, d, 0.8, amp, 0.4) * 0.5)


@sound(ID + "attack", "attack", 3)
def attack(r):
    # The clapper hammer lands on somebody, and her own bells answer.
    k = r.uniform(0.985, 1.015)
    return room(r, mix(whoosh(r, 0.13, 130, 560, 0.7) * 0.7, at(mix(thud(0.2, 170, 62, 0.05), strike(r, "iron", 330 * k, 0.25, 0.8, 0.25)), 0.035), at(bronze(r, 880 * k, 0.5, 0.6, 0.6), 0.04) * 0.6), "deck")


@sound(ID + "q")
def sweep_of_bells(r):
    # The hammer swings flat along a row of hand bells: three at once, the note on the last.
    run = mix(*[at(bronze(r, f, 0.75, 0.8, 0.8), 0.04 + 0.05 * i) * k for i, (f, k) in enumerate(((440.0, 0.6), (493.88, 0.7), (Q, 1.1)))])
    return room(r, mix(whoosh(r, 0.24, 150, 900, 0.45, 1.0, 0.9), run, at(pour(r, 0.4, [(0, 0.9), (0.4, 0)]), 0.05) * 0.6, at(thud(0.2, 160, 60, 0.05), 0.1) * 0.7), "deck")


@sound(ID + "w")
def bell_over_you(r):
    # A bell is set down over the ally at 0.16 s: soft, warm, and it hums on.
    return room(r, mix(pour(r, 0.25, [(0, 0.8), (0.25, 0)]) * 0.5, at(links_up(r), 0.02) * 0.5, at(bronze(r, W, 1.25, 0.35, 1.3), 0.16) * 1.2, at(thud(0.18, 150, 65, 0.045), 0.16) * 0.7, at(shimmer(r, 0.6, (W * 2, W * 3)), 0.25) * 0.5), "deck")


def links_up(r):
    return chain(r, 0.16, 60, 1500, 1.4)


@sound(ID + "e")
def thrown_bell(r):
    # Hurled underhand at 0.1 s: the clapper hits once and the note bends as it flies off.
    d = 0.75
    fly = bronze(r, E, d, 0.8, 0.8)
    away = whoosh(r, 0.45, 240, 1100, 0.3, 1.1, 0.7)
    return room(r, mix(pour(r, 0.14, [(0, 0.3), (0.14, 1)]) * 0.6, at(whoosh(r, 0.16, 140, 640, 0.7), 0.0) * 0.6, at(fly * (0.7 + 0.3 * tone(line(d, (0, 17), (d, 11)))), 0.1) * 1.1, at(away, 0.1) * 0.8), "deck")


@sound(ID + "e_impact", "hit", 2)
def thrown_bell_hit(r):
    k = r.uniform(0.99, 1.012)
    return room(r, mix(bronze(r, E * k, 0.6, 1.0, 0.6) * 0.9, bronze(r, E * 0.75 * k, 0.45, 0.8, 0.4) * 0.4, thud(0.24, 180, 60, 0.06) * 1.1, smack(r, 0.05, 500, 5200, 0.01), at(gas(r, 0.3, 2600, 0.7, [(0, 1), (0.3, 0)]), 0.02) * 0.4), "deck")


@sound(ID + "r", "ult")
def great_bell(r):
    # The great bell comes down at 0.14 s; the ring of small ones takes up the peal behind it.
    toll = mix(bronze(r, R, 2.3, 0.8, 1.3) * 1.4, bronze(r, R * 2, 1.4, 0.6, 0.9) * 0.5, burst(r, 0.7, 115, 42, 0.16) * 0.8, strike(r, "iron", 150, 0.6, 0.8, 0.4) * 0.6)
    peal = mix(*[at(bronze(r, f, 0.7, 0.6, 0.8), 0.42 + 0.14 * i) * (0.55 - 0.03 * i) for i, f in enumerate((E, Q, W, 392.0, W, Q, E))])
    return room(r, mix(chain(r, 0.13, 70, 1200, 2.0) * 0.6, at(toll, 0.14) * 1.2, peal * 0.8, at(pour(r, 1.3, [(0, 0.8), (0.5, 0.6), (1.3, 0)]), 0.18) * 0.55), "hangar", 0.18)


@sound(ID + "fall", "land")
def fall(r):
    # The crack runs through her bell at once; her ring drops at 1.02 s, she lands on her back at 1.2 s with one
    # flat note, and the bell opens in two halves that rock from 1.5 s.
    crack = mix(ice_crack(r, 0.3, 620, 1.2, 10), strike(r, "iron", 260, 0.3, 0.9, 0.3) * 0.7)
    ring = mix(strike(r, "iron", 340, 0.4, 0.8, 0.3), *[at(bronze(r, f, 0.3, 0.7, 0.5), 0.015 * i) * 0.35 for i, f in enumerate((Q, E, W))])
    down = mix(bronze(r, 185.0, 0.95, 0.9, 0.9, 1.0) * 1.4, thud(0.4, 140, 48, 0.1), strike(r, "plate", 210, 0.5, 0.8, 0.5) * 0.6)
    rock = mix(*[at(strike(r, "plate", 300 + 14 * i, 0.16, 0.6, 0.4), t) * (0.6 - 0.09 * i) for i, t in enumerate((1.52, 1.68, 1.81, 1.92))])
    return room(r, mix(at(crack, 0.04) * 0.5, at(pour(r, 0.6, [(0, 0), (0.3, 0.7), (0.6, 0)]), 0.1) * 0.4, at(ring, 1.02) * 0.6, at(down, 1.2) * 1.4, rock * 0.8), "deck")
