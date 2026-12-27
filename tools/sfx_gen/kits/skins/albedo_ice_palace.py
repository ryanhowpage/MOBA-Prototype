"""Ice Palace: glass bells and cracking ice. A palace that rings when it is
built and rings again when it breaks."""
from build import sound
from kits.skins._ice import *
from studio import *

# The chime of the palace, D major with the fourth raised: bright and a little unreal.
D5, FS5, GS5, A5, CS6, D6, FS6, A6 = 587.3, 740.0, 830.6, 880.0, 1108.7, 1174.7, 1480.0, 1760.0


def wall(r, f=260):
    """A wall of clear ice standing up out of the deck."""
    return mix(slab(r, f, 1.1), ice_slide(r, 0.2, 900, 2600) * 0.6)


@sound("skins/albedo_ice_palace_attack", "attack", 3)
@lasts(0.42)
def attack(r):
    # The palace gate swung like a hammer: a block of ice with a bell in it.
    hit = mix(slab(r, 340), glass_bell(r, float(r.choice([A5, D6, CS6])), 0.5) * 0.45)
    return room(r, mix(whoosh(r, 0.13, 160, 700, 0.8) * 0.6, at(hit, 0.035)), "deck")


@sound("skins/albedo_ice_palace_q")
@lasts(1.20)
def flash(r):
    # Shutters thrown open at 0.03 s: all the bells of the front at once, and light off every facet.
    front = mix(*[glass_bell(r, f, 1.1, 0.1) * a for f, a in ((D5, 1.0), (A5, 0.8), (CS6, 0.7), (FS6, 0.6))])
    glitter = shimmer(r, 0.8, [D6, FS6, A6, 2217.5], [(0, 1), (0.8, 0)], 60)
    return room(r, mix(slab(r, 420, 0.8) * 0.7, at(mix(front, glitter * 0.8, ice_crack(r, 0.05, 2400, 1.0, 5)), 0.03)), "hangar", 0.2)


@sound("skins/albedo_ice_palace_w")
@lasts(1.50)
def mirror_plate(r):
    # Three walls rise and lock (0.05, 0.14, 0.23 s), each on its own bell; then they turn.
    walls = mix(*[at(mix(wall(r, 220 * 1.18 ** i) * 0.9, at(glass_bell(r, f, 1.0) * 0.6, 0.05)), 0.045 + 0.09 * i) for i, f in enumerate((D5, FS5, A5))])
    d = 1.2
    turn = ice_slide(r, d, 1500, 1900, [(0, 0), (0.3, 1), (d, 0)]) * (0.55 + 0.45 * tone(np.full(n_of(d), 5.0))) * 0.45
    return room(r, mix(walls, at(turn, 0.2)), "cave", 0.16)


@sound("skins/albedo_ice_palace_e")
@lasts(1.30)
def step_in(r):
    # A run over a frozen floor, then the palace doors shut round them both at 0.27 s.
    floor = mix(ice_slide(r, 0.3, 1000, 1900) * 0.8, whoosh(r, 0.3, 170, 900, 0.5) * 0.7, *[at(ice_crack(r, 0.03, 1700, 0.8, 3) * 0.6, 0.03 + 0.08 * i) for i in range(3)])
    doors = mix(slab(r, 190, 1.4), at(slab(r, 230, 1.1), 0.06) * 0.8, at(carillon(r, (A5, D5), 0.09, 1.1), 0.05) * 0.7)
    return room(r, mix(floor, at(doors, 0.27)), "cave", 0.18)


@sound("skins/albedo_ice_palace_r", "ult")
@lasts(2.30)
def white_out(r):
    # Towers go up one by one in a rising peal until the dome closes at 0.3 s, and the whole hall rings.
    towers = mix(*[at(mix(wall(r, 200 * 1.1 ** i) * 0.55, glass_bell(r, f, 0.9, 0.2) * 0.6), 0.05 * i) for i, f in enumerate((D5, FS5, GS5, A5, CS6, D6))])
    hall = mix(*[glass_bell(r, f, 2.4, 0.3) * a for f, a in ((D5 / 2, 1.2), (A5 / 2, 0.8), (D5, 0.8), (FS5, 0.6), (CS6, 0.4), (FS6, 0.3))])
    close = mix(boom(r, 1.0, 115, 36, 0.24), ice_crack(r, 0.16, 800, 1.5, 12) * 0.8, slab(r, 170, 1.5) * 0.7)
    snow = shimmer(r, 1.9, [D6, FS6, A6, 2217.5, 2960], [(0, 0.8), (1.9, 0)], 26) * 0.6
    return room(r, mix(towers, at(mix(close, hall, snow), 0.3)), "hangar", 0.24)


@sound("skins/albedo_ice_palace_passive_reflect_damage", "soft", 2)
@lasts(0.45)
def reflect(r):
    return room(r, mix(glass_bell(r, float(r.choice([CS6, FS6])), 0.7, 0.1), ice_crack(r, 0.03, 2600, 0.7, 4) * 0.6), "tight")


@sound("skins/albedo_ice_palace_fall", "land")
@lasts(2.60)
def fall(r):
    # A crack from the rose window down, loose snow off both shoulders (0.55 s), the body (0.76 s),
    # four panels one after another (0.8 to 1.1 s), and last the great shield tips over flat (1.47 s).
    split = mix(ice_crack(r, 0.12, 1100, 1.4, 10) * 0.9, creak(r, 0.6, 120, 60) * 0.5)
    snow = mix(at(snow_fall(r, 0.3, 0.8), 0.55), at(snow_fall(r, 0.3, 0.8), 0.64)) * 0.35
    body = mix(slab(r, 230, 1.2), at(glass_bell(r, FS5, 0.9), 0.0) * 0.4) * 0.7
    panels = mix(*[at(mix(slab(r, 330 + 24 * i, 0.7), glass_bell(r, f, 0.6) * 0.6), 0.82 + 0.1 * i) * 0.45 for i, f in enumerate((CS6, A5, GS5, FS5))])
    shield = mix(slab(r, 180, 1.5), thump(0.4, 115, 42, 0.12), glass_bell(r, D5 / 2, 1.8) * 0.9)
    return room(r, mix(split, snow, at(body, 0.76), panels, at(shield, 1.47), at(shards(r, 0.8, [(0, 90), (0.8, 5)], 2600, None, 0.8, "glass"), 1.49) * 0.6), "cave", 0.2)


@sound("skins/albedo_ice_palace_death", "land")
@lasts(1.70)
def death(r):
    # His last word: the great bell, cracked across.
    d = 1.5
    f = glide(d, 293.7, 276.0)
    bell_ = (tone(f) + 0.5 * tone(f * 2.76) + 0.35 * tone(f * 1.49)) * decay(d, 0.5, 0.004) * (0.75 + 0.25 * tone(np.full(n_of(d), 9.0)))
    return room(r, mix(bell_ * 0.8, ice_crack(r, 0.25, 900, 1.5, 14) * 0.8, creak(r, 0.9, 100, 48) * 0.5), "cave", 0.24)
