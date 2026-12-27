"""Last Light, Photon's Flagship skin: a lighthouse keeper winding her lamp,
then the storm it was lit against, then the light itself. Brass clockwork,
waves on rock, and a slow foghorn behind the beam."""
from kits.skins._harbor import *
from studio import *

NAME = "skins/photon_last_light_"
each = forms_of(NAME)
LOW = {1: 131.0, 2: 98.0, 3: 73.4}
CHORD = {1: [523.3, 659.3], 2: [440.0, 554.4, 659.3], 3: [349.2, 440.0, 523.3, 698.5]}


def glow(r, form, d, amp=None):
    """The lamp lit: warm reeds and a little glass, wider with every form."""
    amp = amp or [(0, 0), (d * 0.2, 1), (d, 0)]
    f = CHORD[form]
    x = sum(tone(np.full(n_of(d), k)) + 0.35 * tone(np.full(n_of(d), k * 2.003)) + 0.12 * tone(np.full(n_of(d), k * 3)) for k in f) / len(f)
    return x * line(d, *amp) * slow(r, d, 5, 0.85, 1.0) * 0.55


def shutter(r, f=420.0):
    """The lamp's brass shutter thrown open."""
    return mix(strike(r, "plate", f, 0.22, 0.8, 0.3), strike(r, "steel", f * 2.1, 0.12, 0.9, 0.08) * 0.5, thump(0.14, 180, 80, 0.04) * 0.7, smack(r, 0.03, 700, 5000, 0.006) * 0.6)


def sweep(r, form, d, peak=0.5):
    """The beam going by: air, and the sea it lights up."""
    return mix(whoosh(r, d, 260 / form ** 0.5, 1500, peak, 1.1, 0.5), wash(r, d, None, 200, 1300, peak) * (0, 0.15, 0.5, 0.7)[form])


def ray(r, form, d):
    """Light at full strength: a warm, torn hum."""
    f = LOW[form]
    hum = lp(sum(tone(np.full(n_of(d), f * k), shape="saw") for k in (1.0, 1.004, 1.5)), 1300) * 0.3
    return mix(hum, bp(white(r, d), 900, 5200) * slow(r, d, 40, 0.3, 1.0) * 0.45) * line(d, (0, 1), (d * 0.4, 0.75), (d, 0))


@each("attack", "attack", 3)
def attack(r, form):
    return cut(room(r, mix(shutter(r, 460 - 60 * form) * 0.8, thump(0.2, 190 / form ** 0.3, 65, 0.05) * 0.8, at(ray(r, form, 0.22), 0.01) * 0.8, glow(r, form, 0.32, [(0, 1), (0.32, 0)]) * 0.5), "deck"), 0.4, 0.1)


@each("hit", "hit", 2)
def hit(r, form):
    return cut(room(r, mix(smack(r, 0.05, 500, 5000, 0.01), thump(0.24, 160 / form ** 0.3, 58, 0.06), glow(r, form, 0.3, [(0, 1), (0.3, 0)]) * 0.7, splash(r, 0.3, 0.7) * (0, 0, 0.3, 0.45)[form]), "deck"), 0.38, 0.1)


@each("q")
def sets_a_lens(r, form):
    # Tossed at 0.05 s; its brass rings lock at 0.24 s and it lights.
    lock = mix(*[at(shutter(r, 380 + 110 * i), 0.05 * i) * (0.8 - 0.15 * i) for i in range(1 + form)])
    return cut(room(r, mix(whoosh(r, 0.22, 230, 1000, 0.4) * 0.8, at(lamp(r, 0.2, 30, 1500), 0.04) * 0.7, at(lock, 0.24), at(glow(r, form, 0.75), 0.28) * 0.9, at(wash(r, 0.6, None, 200, 1300, 0.3), 0.25) * (0, 0, 0.35, 0.5)[form]), "deck"), 1.05, 0.25)


@each("w")
def winds_the_lamp(r, form):
    # Wound up quick, and it catches at 0.26 s.
    d = 0.8
    up = lamp(r, 0.28, 40, 1250, [(0, 0.5), (0.28, 1)])
    catch = mix(shutter(r, 520), glow(r, form, d, [(0, 0), (0.05, 1), (d, 0)]), foghorn(r, d, LOW[form]) * (0, 0, 0.4, 0.8)[form])
    return cut(room(r, mix(up, at(catch, 0.26), whoosh(r, 0.4, 200, 900, 0.7) * 0.5), "deck"), 1.1, 0.25)


@each("e")
def with_the_beam(r, form):
    # The beam turns past and she is standing where it went.
    return cut(room(r, mix(shutter(r, 600) * 0.5, sweep(r, form, 0.32, 0.55) * 1.2, at(mix(thump(0.22, 165, 62, 0.06), shutter(r, 340) * 0.7, glow(r, form, 0.55, [(0, 1), (0.55, 0)])), 0.17)), "deck"), 0.78, 0.2)


@each("r", "ult", 1, (2, 3))
def full_lamp(r, form):
    # The great lamp wound to the top by 0.45 s, then held. The beam has its own sound, as Quick Charge fires it early.
    d = 0.8
    f = np.concatenate([glide(0.45, LOW[form] * 0.75, LOW[form] * 3, 1.5), np.full(n_of(d) - n_of(0.45), LOW[form] * 3.0)])
    rise = lp(tone(f, shape="saw") + tone(f * 1.006, shape="saw"), 1400) * line(d, (0, 0.05), (0.45, 1), (0.6, 0.6), (d, 0)) * 0.3
    return cut(room(r, mix(lamp(r, 0.45, 26, 1100, [(0, 0.5), (0.45, 1)]), rise, at(shutter(r, 330), 0.43), wash(r, d, [(0, 0.2), (0.5, 1), (d, 0)], 150, 1200, 0.6) * 0.7, foghorn(r, d, LOW[form], [(0, 0), (0.5, 1), (d, 0)]) * (0.5 if form == 2 else 0.9)), "deck"), 0.95, 0.2)


@each("r_land", "land", 1, (2, 3))
def the_beam(r, form):
    shot = mix(smack(r, 0.09, 300, 6000, 0.018) * 1.2, burst(r, 1.0, 118 / form ** 0.3, 34, 0.24) * 1.1, ray(r, form, 0.9) * 1.2, glow(r, form, 1.1, [(0, 1), (1.1, 0)]) * 0.6, at(foghorn(r, 1.0, LOW[form], [(0, 0), (0.08, 1), (0.5, 0.7), (1.0, 0)]), 0.02) * (0.5 if form == 2 else 1.0))
    return cut(room(r, mix(shot, at(wash(r, 0.9, None, 180, 1700, 0.3), 0.1) * 0.6), "hangar", 0.17), 1.45, 0.4)


@each("r_impact", "hit", 2, (2, 3))
def beam_hit(r, form):
    return cut(room(r, mix(ray(r, form, 0.4), smack(r, 0.07, 350, 5000, 0.014), thump(0.32, 145, 48, 0.09), splash(r, 0.45, 1.0) * 0.6), "deck"), 0.55, 0.15)


@each("passive_mirror_bounce", "soft", 2)
def turned(r, form):
    f = float(r.choice(CHORD[form])) * 2
    return cut(room(r, mix(strike(r, "glass", f, 0.35, 0.6, 0.35) * 0.8, tone(np.full(n_of(0.35), f)) * decay(0.35, 0.09, 0.004) * 0.4, strike(r, "plate", 700, 0.1, 0.8, 0.2) * 0.3), "tight"), 0.4, 0.12)


@each("fall", "land")
def goes_out(r, form):
    # The lamp is set down at 0.46 s, she is on her knees at 0.54 s and lies down at 1.25 s. Its clockwork
    # runs down through one last turn, and stops on her at 1.55 s with the horn behind it.
    d = 1.45
    dying = mix(*[at(lamp(r, 0.07, 14, 1100 - 70 * i), t) * (0.9 - 0.08 * i) for i, t in enumerate((0.14, 0.26, 0.42, 0.62, 0.87, 1.17, 1.55))])
    set_down = mix(shutter(r, 300), strike(r, "glass", 990, 0.3, 0.6, 0.25) * 0.3)
    knees = mix(thump(0.28, 140, 55, 0.08), cloth(r, 0.25, 0.8) * 0.6)
    down = mix(strike(r, "plate", 240, 0.35, 0.6, 0.4) * 0.7, thump(0.35, 130, 48, 0.1), cloth(r, 0.3, 0.8))
    return cut(room(r, mix(dying, glow(r, form, d, [(0, 0.6), (1.0, 0.4), (d, 0)]) * 0.6, sweep(r, form, 1.3, 0.6) * 0.4, at(set_down, 0.46) * 0.7, at(knees, 0.54) * 0.8, at(down, 1.25), at(foghorn(r, 0.85, LOW[form]), 1.15) * (0.35, 0.35, 0.5, 0.7)[form]), "deck"), 2.05, 0.4)
