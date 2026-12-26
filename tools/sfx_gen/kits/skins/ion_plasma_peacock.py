"""Plasma Peacock (Ion's Deep Space skin): a fan of glass-eyed feathers that
chimes as it opens, and one very rude cry kept for when he is really showing off."""
from build import sound
from studio import *
from studio import cut as trim

ID = "skins/ion_plasma_peacock_"
## The eyes of the fan, low feather to high: a bright open scale.
EYES = [587.3, 659.3, 880.0, 987.8, 1174.7, 1318.5, 1760.0, 1975.5]


def eye(r, f, d=0.8, ring=0.5):
    """One eye lighting up: struck glass with a soft bell inside."""
    body = tone(np.full(n_of(d), f)) * decay(d, 0.22 * ring / 0.5, 0.002) + tone(np.full(n_of(d), f * 2.76)) * decay(d, 0.09, 0.001) * 0.3
    return ease_out(mix(body, strike(r, "glass", f * 2.0, d, 0.5, 0.25 * ring) * 0.35))


def fan(r, notes=EYES, gap=0.03, d=0.8, back=False):
    """The fan opening: an eye at a time, and the quills rattling."""
    row = list(reversed(notes)) if back else notes
    span = gap * len(row)
    return mix(*[at(eye(r, f, d) * r.uniform(0.8, 1.0), gap * i) for i, f in enumerate(row)], quills(r, span + 0.12) * 0.7)


def quills(r, d, rate=95, amp=None):
    """Feather shafts shivering together, dry and quick, with silk behind."""
    dry = scatter(r, d, rate, lambda q: strike(q, "wood", q.uniform(1900, 3800), 0.03, 0.8, 0.35), amp or [(0, 0.4), (d * 0.5, 1), (d, 0.2)], 0.4) * 0.35
    silk = bp(pink(r, d), 1100, 5200) * bell(d, 0.45, 1.2) * 0.7
    return mix(dry, silk)


def cry(r, d=0.55, f=760, rude=1.0):
    """The peacock: a cat's yowl through a trumpet. Up, over, and rudely down."""
    t = tt(d)
    f_ = f * line(d, (0, 0.72), (d * 0.22, 1.32), (d * 0.6, 1.18), (d, 0.70)) * (1 + 0.012 * np.sin(2 * math.pi * 27 * t))
    src = tone(f_, shape="saw") + bp(white(r, d), 900, 4200) * 0.22
    nose = bp(src, 900, 1700, 2) * 1.3 + bp(src, 2300, 3500, 2) * 0.9 + bp(src, 500, 900, 1) * 0.4
    return drive(nose * (1 + 0.25 * rude * slow(r, d, 60, -1, 1)), 2.0) * line(d, (0, 0), (0.03, 0.8), (d * 0.3, 1), (d * 0.75, 0.8), (d, 0))


def zap(r, d=0.12, size=1.0):
    """Plasma jumping, glassy more than torn."""
    return mix(arc(r, d, size) * 0.7, plasma(r, d, glide(d, 520, 260), 0.35, [(0, 1), (d, 0)], 18) * 0.5)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = float(r.choice(EYES[2:6]))
    return room(r, mix(zap(r, 0.12, 0.8), eye(r, f, 0.4, 0.25) * 0.7, whoosh(r, 0.14, 900, 4200, 0.4) * 0.4, thud(0.12, 220, 95, 0.03) * 0.6), "tight")


@sound(ID + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(zap(r, 0.08, 0.9), eye(r, float(r.choice(EYES[4:7])), 0.3, 0.2) * 0.6, thud(0.14, 190, 80, 0.04) * 0.8, quills(r, 0.15, 60) * 0.3), "tight")


@sound(ID + "q")
def arc_pulse(r):
    # A feather goes out like a dart, singing as it flies.
    d = 0.75
    fly = plasma(r, d, glide(d, 330, 220), 0.3, [(0, 0), (0.05, 1), (0.4, 0.6), (d, 0)], 9) * 0.5
    sing = mix(*[at(eye(r, f, 0.5, 0.35), 0.05 + 0.11 * i) * (0.8 - 0.13 * i) for i, f in enumerate((880.0, 1318.5, 1174.7, 1760.0))])
    return trim(room(r, mix(quills(r, 0.16, 150), zap(r, 0.14, 1.1), thud(0.2, 190, 68, 0.05) * 0.8, fly, sing, whoosh(r, 0.45, 600, 3000, 0.2) * 0.6), "deck"), 0.85, 0.25)


@sound(ID + "q_impact", "hit", 2)
def pulse_hit(r):
    return trim(room(r, mix(zap(r, 0.2, 1.3), strike(r, "glass", 880 * r.uniform(0.97, 1.03), 0.5, 0.9, 0.4) * 0.6, thud(0.3, 165, 55, 0.08), at(fan(r, EYES[3:7], 0.022, 0.4), 0.02) * 0.4), "deck"), 0.5, 0.25)


@sound(ID + "w")
def static_field(r):
    # Quills run through the deck and stand up in a ring at 0.3 s, eye after eye.
    run = quills(r, 0.3, [(0, 60), (0.3, 170)], [(0, 0.3), (0.3, 1)])
    ring = mix(fan(r, EYES + EYES[2:6], 0.042, 0.7), arc(r, 0.95, 0.7, [(0, 1), (0.95, 0)]) * 0.45, shimmer(r, 1.0, [1174.7, 1760.0, 2349.3], [(0, 0.6), (1.0, 0)]) * 0.4, thud(0.25, 150, 56, 0.07))
    return trim(room(r, mix(thud(0.2, 170, 60, 0.05) * 0.7, run, at(ring, 0.3)), "deck"), 1.2, 0.25)


@sound(ID + "e")
def static_fan(r):
    # The whole fan snaps open on them at once.
    snap = mix(smack(r, 0.05, 700, 8000, 0.009), strike(r, "wood", 900, 0.12, 0.95, 0.8) * 0.6, thud(0.3, 175, 56, 0.08))
    return trim(room(r, mix(snap, fan(r, EYES, 0.012, 0.9) * 1.1, zap(r, 0.35, 1.2) * 0.8, at(quills(r, 0.4, 120, [(0, 1), (0.4, 0)]), 0.08) * 0.6), "deck", 0.2), 0.8, 0.25)


@sound(ID + "r", "ult")
def ion_storm(r):
    # The rude cry, both halves of it, over the full fan opening; then the wall of feathers rolls out.
    d = 2.2
    yell = mix(cry(r, 0.42, 700), at(cry(r, 0.62, 800, 1.2), 0.36))
    wall = mix(quills(r, d, [(0, 150), (d, 40)], [(0, 0.3), (0.3, 1), (d, 0)]), whoosh(r, d, 220, 1600, 0.25, 0.8, 0.7) * 0.8, plasma(r, d, glide(d, 130, 74), 0.5, [(0, 0), (0.2, 1), (d, 0)], 6) * 0.45)
    eyes = mix(fan(r, EYES, 0.06, 1.0), at(fan(r, EYES, 0.08, 0.8, True), 0.8) * 0.5)
    return trim(room(r, mix(yell * 0.95, at(eyes, 0.05) * 0.6, at(wall, 0.14), at(boom(r, 1.0, 110, 36, 0.25), 0.14) * 0.9, at(zap(r, 0.5, 1.4), 0.16) * 0.5), "hangar", 0.18), 2.0, 0.25)


@sound(ID + "r_impact", "hit", 2)
def storm_hit(r):
    return trim(room(r, mix(zap(r, 0.22, 1.5), quills(r, 0.3, 160) * 0.7, strike(r, "glass", 660, 0.5, 0.9, 0.45) * 0.5, thud(0.32, 145, 48, 0.09)), "hangar", 0.12), 0.6, 0.25)


@sound(ID + "passive", "soft")
def static_charge(r):
    # Four eyes open round them.
    return trim(room(r, mix(zap(r, 0.16, 0.7) * 0.8, fan(r, [1174.7, 1318.5, 1760.0, 1975.5], 0.045, 0.5) * 0.8), "deck"), 0.6, 0.25)


@sound(ID + "fall", "land")
def fall(r):
    # An offended squawk, he goes over at 1.05 s, and the feathers come down one eye at a time, lower and lower.
    down = mix(thud(0.4, 125, 45, 0.11) * 1.6, cloth(r, 0.35, 0.6), quills(r, 0.3, 160, [(0, 1), (0.3, 0)]) * 0.8)
    eyes = mix(*[at(eye(r, f, 0.5, 0.4) * (0.7 - 0.05 * i), 1.12 + 0.13 * i) for i, f in enumerate((1760.0, 1318.5, 1174.7, 880.0, 587.3))])
    return trim(room(r, mix(cry(r, 0.5, 640, 1.4) * 0.45, at(quills(r, 0.7, 70), 0.35) * 0.4, at(down, 1.05), eyes), "deck"), 1.85, 0.25)


@sound(ID + "death")
def ends(r):
    # The fan shuts like a book, and the last eye closes.
    shut = mix(fan(r, EYES, 0.018, 0.4, True) * 0.8, at(mix(strike(r, "wood", 420, 0.2, 0.8, 1.0), smack(r, 0.05, 400, 4000, 0.01), thud(0.2, 160, 70, 0.05)), 0.17))
    return trim(room(r, mix(shut, at(eye(r, 587.3, 1.0, 0.8), 0.45) * 0.6), "deck", 0.26), 1.0, 0.25)
