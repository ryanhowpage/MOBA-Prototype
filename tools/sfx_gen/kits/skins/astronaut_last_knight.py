"""The Last Knight From Home (Astronaut): plate, a long sword, a star shield
that sings when it is struck, and a trumpet for the ultimate."""
from build import sound
from studio import *
from kits.skins._court import *


def blade(r, f=1180, d=0.5, k=1.0):
    """The sword's edge leaving the air behind it, ringing."""
    edge = sweep_filter(white(r, 0.2), np.concatenate([np.geomspace(1400, 6200, n_of(0.09)), np.geomspace(6200, 1900, n_of(0.2) - n_of(0.09))]), 1.6) * bell(0.2, 0.42, 1.6) * 2.2
    return mix(edge, at(strike(r, "steel", f, d, 0.95, 0.30), 0.05) * 0.55, at(strike(r, "steel", f * 1.51, d * 0.7, 0.95, 0.2), 0.055) * 0.25) * k


def star(r, d=1.0, f=392, k=1.0):
    """The shield struck: his own bell, a fourth and an octave over it."""
    return mix(strike(r, "bell", f, d, 0.7, 0.35), strike(r, "plate", f * 0.75, d * 0.5, 0.8, 0.5) * 0.7, strike(r, "steel", f * 2.67, d * 0.6, 0.9, 0.35) * 0.3, thump(0.16, 210, 90, 0.035) * 0.6) * k


@sound("skins/astronaut_last_knight_attack", "attack", 3)
def attack(r):
    return room(r, mix(plates(r, 0.12) * 0.5, blade(r, r.uniform(1080, 1290), 0.42), whoosh(r, 0.2, 260, 1500, 0.4, 1.2, 0.5) * 0.7, at(thump(0.12, 190, 80, 0.03), 0.05) * 0.4), "tight")


@sound("skins/astronaut_last_knight_q")
def grapple(r):
    # The hook goes once round overhead and leaves at 0.16 s, chain running out behind it.
    return room(r, mix(whoosh(r, 0.2, 200, 950, 0.75, 1.4, 0.5) * 1.1, links(r, 0.17, 60, 1.0) * 0.6, at(whoosh(r, 0.36, 420, 1700, 0.25, 1.6, 0.3), 0.15) * 0.8,
                       at(links(r, 0.55, [(0, 85), (0.55, 30)], 1.0, [(0, 1), (0.55, 0.3)]), 0.16) * 1.3, at(plates(r, 0.2), 0.12) * 0.5), "deck")


@sound("skins/astronaut_last_knight_q_impact", "hit", 2)
def grapple_hit(r):
    # The hook bites; the chain jerks tight at 0.07 s.
    taut = mix(strike(r, "iron", 310, 0.4, 0.9, 0.3), links(r, 0.2, 70, 1.3) * 0.7, groan(r, 0.3, 90, 0.4, [(0, 1), (0.3, 0)], (240, 520, 1100)) * 0.4)
    return room(r, mix(strike(r, "steel", 740, 0.4, 0.95, 0.3), smack(r, 0.06, 500, 5200, 0.011), thump(0.2, 170, 66, 0.05), at(taut, 0.07) * 0.9), "deck")


@sound("skins/astronaut_last_knight_w")
def pennant(r):
    # Three hauls on the chain; the pennant snaps round the ally at 0.4 s and the star rings.
    hauls = mix(*[at(mix(links(r, 0.10, 90, 1.3) * 0.9, plates(r, 0.08) * 0.4, strike(r, "iron", 260 + 25 * i, 0.2, 0.7, 0.3) * 0.4), 0.02 + 0.12 * i) for i in range(3)])
    return room(r, mix(hauls, at(whoosh(r, 0.24, 300, 1500, 0.8), 0.18) * 0.6, at(flag(r, 0.4) * 1.5, 0.32), at(star(r, 1.0, 523), 0.42) * 0.5, at(swell(r, 0.7, [261.6, 392.0, 523.3], None, 1500), 0.36) * 0.35), "deck")


@sound("skins/astronaut_last_knight_e")
def shield_throw(r):
    # Wound up across the chest, thrown at 0.17 s, and it whirs away spinning.
    d = 0.6
    spin = sweep_filter(white(r, d), line(d, (0, 2300), (d, 1100)), 1.4) * (0.35 + 0.65 * np.maximum(0, tone(glide(d, 17, 12)))) * line(d, (0, 1), (d, 0)) * 1.3
    return room(r, mix(plates(r, 0.16) * 0.8, strike(r, "plate", 420, 0.15, 0.4, 0.3) * 0.4, at(whoosh(r, 0.3, 180, 1100, 0.25, 1.0, 0.7), 0.14) * 1.2, at(spin, 0.18), at(star(r, 0.8, 392) * 0.35, 0.17), at(thump(0.25, 150, 60, 0.06), 0.16) * 0.6), "deck")


@sound("skins/astronaut_last_knight_e_impact", "hit", 2)
def shield_hit(r):
    return room(r, mix(star(r, 1.1, 392 * r.uniform(0.98, 1.02)) * 1.2, smack(r, 0.07, 400, 5200, 0.013), thump(0.32, 150, 50, 0.09)), "deck")


@sound("skins/astronaut_last_knight_r", "ult")
def drawbridge(r):
    # A trumpet call over the bridge: planks drop open one after another from 0.1 s, faster and farther away.
    call = [(0.02, 0.15, 392.0), (0.19, 0.10, 392.0), (0.30, 0.10, 523.3), (0.42, 0.9, 784.0)]
    tune = mix(*[at(horn(r, d, f, 4200), s) for s, d, f in call])
    under = mix(*[at(horn(r, 0.95, f, 2200), 0.42) for f in (392.0, 523.3)]) * 0.45
    planks = mix(*[at(mix(strike(r, "wood", 150 * 1.03 ** i, 0.16, 0.8, 1.6), strike(r, "plate", 330 * 1.03 ** i, 0.16, 0.7, 0.3) * 0.5, thump(0.12, 160, 70, 0.03) * 0.8), 0.10 + 0.075 * i) * 0.9 ** i for i in range(12)])
    return room(r, mix(tune * 0.9, under, planks * 0.8, links(r, 0.8, [(0, 60), (0.8, 25)], 1.8, [(0, 1), (0.8, 0.2)]) * 0.5, at(flag(r, 0.4), 0.22) * 0.7, at(flag(r, 0.35), 0.38) * 0.6, at(boom(r, 0.7, 115, 42, 0.16), 0.40) * 0.6), "hangar", 0.18)


@sound("skins/astronaut_last_knight_fall", "land")
def fall(r):
    # The shield is set down first, at 0.45 s; he kneels, and lies down after it at 1.0 s.
    set_down = mix(star(r, 0.9, 330) * 0.7, strike(r, "stone", 300, 0.12, 0.6, 1.4) * 0.5)
    body = mix(thump(0.4, 118, 44, 0.1) * 1.2, plates(r, 0.4, 34, 420) * 1.6, strike(r, "plate", 230, 0.45, 0.6, 0.5) * 0.8, cloth(r, 0.35, 1.2) * 0.8)
    return room(r, mix(plates(r, 0.35, 18) * 0.5, at(set_down, 0.45), at(mix(strike(r, "plate", 300, 0.25, 0.5, 0.4), thump(0.2, 140, 60, 0.05)), 0.68) * 0.6, at(body, 1.0) * 1.3, at(strike(r, "steel", 1180, 0.7, 0.8, 0.35), 1.12) * 0.35), "deck")
