"""Forge God (Crucible): a bellows, a hammer on an anvil and a river of metal.
The apprentice's hammer rings small and bright, the smith's is heavier, and the
Forge God's comes down like part of the mountain."""
from kits.crucible import quench
from kits.skins._engines import *

each = forms_of("skins/crucible_forge_god")

SIZE = {1: 0.7, 2: 1.0, 3: 1.6}
NOTE = {1: 494, 2: 415, 3: 349}


def blow(r, form, d=0.55):
    """Her hammer, as heavy as she is."""
    return mix(anvil(r, NOTE[form], d, SIZE[form]), *([rock(r, 1.2) * 0.5] if form == 3 else []))


@each("attack", "attack", 2)
def attack(r, form):
    return room(r, mix(whoosh(r, 0.14, 120, 520, 0.8) * 0.6, at(blow(r, form, 0.32), 0.035), at(quench(r, 0.2), 0.045) * 0.3), "deck")


@each("q")
def sweep(r, form):
    # The bellows push, the hammer comes round flat and rings at 0.14 s, metal running off it.
    return room(r, mix(bellows(r, 0.3, SIZE[form]) * 0.8, whoosh(r, 0.36, 150, 850, 0.4, 0.9, 0.7) * 0.8, at(blow(r, form, 0.5), 0.14), at(river(r, 0.5, [(0, 0), (0.05, 1), (0.5, 0)], SIZE[form]), 0.12) * (0.4 + 0.15 * form)), "deck")


@each("w")
def forge_ward(r, form):
    # Metal poured over the ally, two light blows to shape it, and the last one sets it at 0.5 s.
    taps = mix(at(anvil(r, NOTE[form] * 1.5, 0.18, 0.5), 0.2) * 0.45, at(anvil(r, NOTE[form] * 1.5, 0.18, 0.5), 0.35) * 0.55)
    return room(r, mix(at(river(r, 0.5, None, SIZE[form]), 0.02) * 0.9, taps, at(mix(blow(r, form, 0.5) * 0.8, quench(r, 0.4) * 0.45), 0.5)), "deck")


@each("e")
def quench_throw(r, form):
    # One squeeze of the bellows, and the gob leaves at 0.1 s, roaring.
    d = 0.5
    return room(r, mix(bellows(r, 0.2, SIZE[form]) * 0.9, at(ignite(r, 0.3, 0.6 + 0.2 * form), 0.08), at(fire(r, d, 0.6 + 0.3 * form, [(0, 0), (0.05, 1), (d, 0)], 1.0), 0.1) * 0.8, at(whoosh(r, 0.4, 150, 760, 0.3), 0.08) * 0.8), "deck")


@each("e_impact", "hit", 1, (1, 3))
def quench_hit(r, form):
    return room(r, mix(quench(r, 0.45) * 0.8, river(r, 0.35, [(0, 1), (0.35, 0)], SIZE[form]) * 0.8, thud(0.3, 150, 52, 0.08 * SIZE[form]), strike(r, "plate", 310 / SIZE[form] ** 0.5, 0.3, 0.6, 0.3) * 0.5), "deck")


@each("r", "ult", 1, (2, 3))
def crucible(r, form):
    # The hammer comes down at 0.14 s, the floor breaks and the river comes up through it.
    d = 1.75
    up = river(r, d, [(0, 0.2), (0.14, 0.4), (0.35, 1), (1.1, 0.7), (d, 0)], 1.2 if form == 2 else 1.8)
    hit = mix(blow(r, form, 0.9) * 1.1, burst(r, 0.9, 105, 34, 0.2 + 0.03 * form), at(split(r, 0.35, 420), 0.02) * 0.6)
    more = [at(blow(r, 3, 0.5), 0.5) * 0.45, at(blow(r, 3, 0.5), 0.82) * 0.35] if form == 3 else []
    return room(r, mix(bellows(r, 0.22, 1.4), up * 1.1, at(hit, 0.14), at(ignite(r, 0.7, 1.6), 0.16) * 0.8, *more), "hangar", 0.15)


@each("fall", "land", 1, (1, 3))
def fall(r, form):
    # The hammer sinks to the floor at 0.46 s, her knees follow at 0.86 s, the plates creak as she bows
    # until 1.17 s, and the handle tips over and lies at 1.5 s.
    knees = mix(strike(r, "plate", 230 / SIZE[form] ** 0.3, 0.3, 0.6, 0.45), rock(r, 0.6 * SIZE[form], 200) * 0.8)
    creak = groan(r, 0.42, glide(0.42, 130, 80), 0.6, [(0, 0), (0.1, 1), (0.42, 0)], (240, 560, 1200))
    tip = mix(strike(r, "wood", 330, 0.14, 0.85, 0.7), strike(r, "iron", 300, 0.25, 0.8, 0.2) * 0.6, thud(0.12, 180, 80, 0.03) * 0.6)
    return room(r, mix(bellows(r, 0.5, 1.8) * 0.3, river(r, 1.2, [(0, 0.6), (0.46, 0.7), (1.2, 0)]) * 0.22, at(blow(r, form, 0.6), 0.44), at(knees, 0.84) * 0.9, at(creak, 0.78) * 0.5,
                       at(tip, 1.5) * 0.8), "deck")


@sound("skin_cues/crucible_forge_god_kill", "soft")
def kill(r):
    # Two taps and the blow: finished work.
    return room(r, mix(anvil(r, 740, 0.2, 0.5) * 0.5, at(anvil(r, 740, 0.2, 0.5), 0.11) * 0.6, at(anvil(r, 494, 0.55, 0.9), 0.24)), "deck", 0.12)
