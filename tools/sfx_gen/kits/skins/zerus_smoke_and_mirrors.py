"""Smoke And Mirrors (Zerus): a drum roll, a puff and polite clapping. The act
is the same each time; the house gets fuller with every form."""
from kits.skins._midnight import *

ID = "skins/zerus_smoke_and_mirrors_"


def tap(r, f=560):
    """The cane on the boards."""
    return mix(strike(r, "wood", f, 0.12, 0.95, 1.3), strike(r, "steel", 2100, 0.06, 1.0, 0.05) * 0.3, thud(0.09, 200, 100, 0.022) * 0.6)


def mirror(r, f=1244.5, d=0.6):
    """Silvered glass, just touched."""
    return mix(strike(r, "glass", f, d, 0.7, 0.24, 0.003), strike(r, "glass", f * 1.5, d * 0.7, 0.7, 0.16, 0.003) * 0.4)


def tada(r, f=392.0, d=0.5):
    """The pit band's two notes: muted brass."""
    def horn(n, k):
        x = sum(tone(np.full(n_of(k), n * q * c), shape="saw", ph=r.uniform(0, 6)) for q in (1, 1.26, 1.5) for c in (0.997, 1.004))
        return bp(x, 420, 2700, 1) * line(k, (0, 0), (0.02, 1), (k * 0.6, 0.75), (k, 0)) * 0.22
    return mix(horn(f, 0.09), at(horn(f, d), 0.12))


@sound(ID + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.93, 1.08)
    return room(r, mix(cards(r, 2, 0.02, 2500 * k) * 0.9, whoosh(r, 0.15, 600, 2700, 0.35, 1.6, 0.2) * 0.8, at(puff(r, 0.18, 1.3), 0.02) * 0.7, thud(0.12, 190, 92, 0.03) * 0.6), "tight")


@sound(ID + "attack_condensed", "attack", 2)
def attack_condensed(r):
    k = r.uniform(0.94, 1.07)
    return room(r, mix(whoosh(r, 0.13, 500, 2600, 0.4, 1.6, 0.3) * 0.9, at(mix(tap(r, 540 * k), snare(r, 0.8), thud(0.14, 195, 78, 0.036)), 0.035), at(puff(r, 0.16, 1.2), 0.04) * 0.5), "tight")


@sound(ID + "q")
def out_of_the_hat(r):
    # A short roll; the hat lands and the smoke comes out of it at 0.5 s with a dove or two.
    return room(r, mix(cards(r, 5, 0.018) * 0.7, roll(r, 0.44, [(0, 0.3), (0.44, 0.9)]) * 0.8, at(mix(puff(r, 0.6, 0.9) * 1.4, cymbal(r, 0.35, 0.4), dove(r, 0.4) * 0.6), 0.48)), "deck")


@sound(ID + "w")
def ring_of_mirrors(r):
    # Panes set up one after another round the stage.
    up = mix(*[at(mix(mirror(r, f, 0.55), tap(r, 480) * 0.3), 0.11 * i) for i, f in enumerate((784.0, 932.3, 1046.5, 1244.5, 1568.0))])
    return room(r, mix(up * 0.8, puff(r, 0.5, 0.8), at(puff(r, 0.6, 0.7), 0.45) * 0.8), "deck", 0.2)


@sound(ID + "e")
def turned_inside_out(r):
    # Everything goes back in the hat, and the lid is tapped at 0.26 s.
    return room(r, mix(cards(r, 10, 0.022, 2100) * 0.8, suck(r, 0.25, 260, 3000, 1.6) * 0.5, at(1.7 * mix(tap(r, 420), snare(r, 1.0), puff(r, 0.45, 0.9) * 1.1, cymbal(r, 0.3, 0.35)), 0.26)), "deck")


@sound(ID + "cq")
def silk_line(r):
    # Scarves out of a sleeve: a long soft pull, knot after knot.
    d = 1.0
    silk = sweep_filter(white(r, d), 1500 + 900 * np.abs(np.sin(math.pi * 7 * tt(d) / d)), 1.4) * (0.3 + 0.7 * np.abs(np.sin(math.pi * 7 * tt(d) / d))) * line(d, (0, 1), (0.6, 0.7), (d, 0)) * 1.3
    return room(r, mix(tap(r, 600) * 0.8, whoosh(r, 0.2, 600, 2800, 0.3, 1.7, 0.2) * 0.8, at(silk, 0.03), at(hum(r, 0.9, 233.1, [(0, 0), (0.1, 1), (0.9, 0)]), 0.05) * 0.5), "deck")


@sound(ID + "cw")
def vanish(r):
    # Gone, and there: two puffs, 0.35 s apart.
    return room(r, mix(puff(r, 0.3, 1.1) * 1.2, cards(r, 4, 0.02) * 0.5, at(puff(r, 0.35, 0.9) * 1.2, 0.33), at(dove(r, 0.25), 0.36) * 0.5, at(tap(r, 520), 0.36) * 0.6), "deck")


@sound(ID + "ce")
def in_the_box(r):
    # The cards fly up and the box is shut at 0.25 s.
    return room(r, mix(cards(r, 12, 0.02, 2600) * 1.0, whoosh(r, 0.24, 500, 2600, 0.7, 1.5, 0.3) * 0.6, at(mix(strike(r, "wood", 230, 0.25, 0.9, 1.6), thud(0.26, 160, 58, 0.07), mirror(r, 932.3, 0.7) * 0.7, tap(r, 700) * 0.4), 0.25)), "deck")


@by_form(ID + "r_condense", "ult", (1, 3))
def the_reveal(r, f):
    # The roll, the puff at 0.26 s, and the house claps: politely at first, warmly by the last form.
    d = 1.3 + 0.1 * f
    open_ = mix(cymbal(r, 0.8, 0.8), burst(r, 0.6, 130, 45, 0.14), puff(r, 0.6, 0.8) * 1.3, tada(r, 392.0, 0.5) * 0.8, dove(r, 0.5) * 0.6)
    return cut(room(r, mix(roll(r, 0.25, [(0, 0.5), (0.25, 1)], 32), at(open_, 0.26), at(clapping(r, 0.85, 16 + 14 * f), 0.5) * (0.6 + 0.15 * f)), "hangar", 0.14), d, 0.3)


def curtain(r):
    # The curtain drops and the smoke has him.
    return cut(room(r, mix(cloth(r, 0.4, 1.4) * 1.2, puff(r, 0.8, 0.7) * 1.4, tap(r, 380) * 0.8, tada(r, 293.7, 0.4) * 0.6, burst(r, 0.5, 110, 44, 0.13) * 0.8, at(clapping(r, 0.6, 18), 0.35) * 0.5), "hangar", 0.14), 0.95, 0.3)


@sound(ID + "r_release", "ult")
def release(r):
    return curtain(r)


@sound(ID + "r", "ult")
def phase_change(r):
    return curtain(r)


@sound(ID + "passive_residue", -26.0, 2)
def one_card(r):
    return room(r, cards(r, 1, 0.02, r.uniform(2100, 2900)), "tight")


@sound(ID + "passive_residue_full", "soft")
def full_deck(r):
    return room(r, mix(cards(r, 9, 0.026), at(mirror(r, 1568.0, 0.4), 0.22) * 0.6, at(snare(r, 0.7), 0.24)), "deck")


@sound(ID + "passive_crystallize", "soft")
def box_falls_open(r):
    return room(r, mix(strike(r, "wood", 280, 0.16, 0.9, 1.3), cards(r, 9, 0.028, 2300), at(puff(r, 0.3, 1.0), 0.02)), "deck")


@sound(ID + "passive_execute", "land")
def last_trick(r):
    return cut(room(r, mix(burst(r, 0.6, 130, 42, 0.15), cymbal(r, 0.7, 0.9), snare(r, 1.2), tada(r, 466.2, 0.45) * 0.8, puff(r, 0.5, 0.8), at(clapping(r, 0.5, 22), 0.4) * 0.5), "hangar", 0.15), 1.1, 0.3)


@sound(ID + "fall", "land")
def fall(r):
    # A hand to the heart at 0.18 s, one full turn to 0.74 s, a stagger; the cane falls at 1.22 s and rolls,
    # and the clothes drop at 1.33 s with nobody in them.
    clothes = mix(cloth(r, 0.4, 1.3) * 1.3, thud(0.32, 125, 48, 0.09) * 1.4, puff(r, 0.5, 0.7) * 1.1)
    rolling = mix(*[at(strike(r, "wood", 520 + 20 * i, 0.05, 0.7, 0.9), 0.055 * i) * (0.5 - 0.06 * i) for i in range(6)])
    return cut(room(r, mix(clapping(r, 0.6, 16, [(0, 0.8), (0.6, 0.1)]) * 0.25, at(thud(0.12, 170, 90, 0.03), 0.18) * 0.5, at(mix(whoosh(r, 0.5, 260, 1500, 0.5, 1.2, 0.5), cloth(r, 0.4, 1.2)), 0.22) * 0.4, at(tap(r, 330), 0.80) * 0.4, at(tap(r, 300), 0.95) * 0.4, at(tap(r, 460), 1.21) * 0.8, at(rolling, 1.27) * 0.7, at(clothes, 1.32) * 1.4), "deck"), 1.9, 0.2)
