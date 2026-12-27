"""Truss: a hovering build drone. Thrusters, arc welds, and the two-note chirp it makes about its work."""
from build import sound
from studio import *


def chirp(r, a=1318.5, b=1760.0, d=0.07):
    """The drone's own voice: two short notes through a small speaker."""
    def note(f, n):
        x = tone(f, n) + 0.35 * tone(f * 2.0, n) + 0.2 * tone(f * 3.01, n)
        return bp(x, 700, 5200) * np.minimum(1, tt(n) / 0.004) * decay(n, n * 0.6) * 0.6
    return mix(note(a, d), at(note(b, d * 1.6), d + 0.015))


def arc(r, d=0.18, f=240, amp=None):
    """A blue-green arc jumping: a hard snap, then a torn buzz falling away."""
    snap = mix(bp(white(r, 0.03), 1800, 11000) * decay(0.03, 0.004, 0.0002) * 3.0, smack(r, 0.04, 500, 4000, 0.008) * 0.6)
    return mix(snap, plasma(r, d, glide(d, f * 1.4, f * 0.6), 0.9, amp or [(0, 1), (d * 0.5, 0.5), (d, 0)], 24) * 0.75)


def bead(r, d=0.4, amp=None):
    """Welding: a steady fry with drops of metal in it."""
    x = np.abs(tone(120.0, d)) ** 0.5 * bp(white(r, d), 1900, 9500) * slow(r, d, 42, 0.15, 1.0) * 1.5
    return x * line(d, *(amp or [(0, 1), (d * 0.7, 0.8), (d, 0)]))


def servo(r, d=0.15, a=300, b=520):
    return lp(tone(glide(d, a, b), shape="saw"), 2400) * bell(d, 0.5, 0.9) * 0.3


def clack(r, f=420):
    """A light alloy joint locking."""
    return mix(strike(r, "plate", f, 0.3, 0.85, 0.35), strike(r, "steel", f * 1.9, 0.25, 0.9, 0.12) * 0.5, thump(0.12, 180, 80, 0.03) * 0.6)


@sound("attacks/truss", "attack", 3)
def attack(r):
    # The driver kicks and spits a welding arc.
    return room(r, mix(servo(r, 0.05, 420, 640) * 0.6, at(arc(r, 0.2, 260 * r.uniform(0.93, 1.07)), 0.015), at(clack(r, 620), 0.02) * 0.45, at(bead(r, 0.12), 0.05) * 0.35), "tight")


@sound("attacks/hit_truss", "hit", 2)
def attack_hit(r):
    return room(r, mix(arc(r, 0.14, 330), strike(r, "plate", 480, 0.2, 0.8, 0.25) * 0.5, thump(0.14, 170, 75, 0.035) * 0.6, at(bead(r, 0.16), 0.02) * 0.5), "tight")


@sound("champions/truss_q")
def arc_turret(r):
    # Plants a girder at 0.075 s, welds for half a second, and the turret wakes at 0.5 s.
    legs = mix(*[at(clack(r, 340 * 1.15 ** i), 0.14 + 0.1 * i) * 0.55 for i in range(3)])
    wake = mix(clack(r, 300), thump(0.25, 150, 60, 0.07), tone(glide(0.3, 180, 540)) * bell(0.3, 0.6, 1.0) * 0.3)
    return room(r, mix(servo(r, 0.12) * 0.8, at(mix(strike(r, "iron", 260, 0.5, 0.8, 0.35), thump(0.25, 150, 55, 0.07)), 0.07), at(bead(r, 0.42), 0.09) * 0.8, legs, at(wake, 0.5), at(chirp(r), 0.62) * 0.6), "deck")


@sound("champions/truss_bolt", "attack", 3)
def turret_bolt(r):
    # The turret's shot, about once a second: small, dry and quick.
    return room(r, mix(arc(r, 0.13, 390 * r.uniform(0.94, 1.06)), strike(r, "steel", 1150, 0.12, 0.8, 0.06) * 0.3), "tight", 0.08)


@sound("champions/truss_w")
def blast_wall(r):
    # The drone hammers the deck at 0.07 s; posts and rails are drawn, and the wall slams up at 0.4 s.
    slam = mix(strike(r, "iron", 172, 0.5, 0.8, 0.4), thump(0.3, 150, 48, 0.09))
    lines = mix(*[at(arc(r, 0.07, 300 * 1.1 ** i), 0.12 + 0.042 * i) * 0.4 for i in range(6)])
    up = mix(strike(r, "iron", 118, 0.9, 0.7, 0.55), strike(r, "plate", 205, 0.7, 0.8, 0.7) * 0.8, boom(r, 0.6, 118, 40, 0.15), smack(r, 0.07, 400, 5000, 0.014))
    pistons = gas(r, 0.4, 1700, 0.8, [(0, 0.2), (0.3, 1), (0.4, 0)]) * 0.35
    return room(r, mix(servo(r, 0.06, 500, 250), at(slam, 0.06) * 0.8, lines, pistons, at(up, 0.39) * 1.15, at(bead(r, 0.35), 0.45) * 0.5, at(rubble(r, 0.45, 460), 0.42) * 0.4), "deck", 0.18)


@sound("champions/truss_e")
def tripwire(r):
    # Slings the mine by 0.07 s; it clacks down, arms with three rising ticks, and goes quiet.
    toss = mix(whoosh(r, 0.24, 420, 1700, 0.35, 1.4, 0.3) * 0.8, servo(r, 0.12, 620, 300))
    ticks = mix(*[at(bp(tone(1050 * 1.19 ** i, 0.035), 600, 5000) * decay(0.035, 0.012, 0.001), 0.42 + 0.14 * i) * 0.6 for i in range(3)])
    return room(r, mix(toss, at(clack(r, 520), 0.26) * 0.9, at(clack(r, 700), 0.31) * 0.4, ticks, at(bead(r, 0.12), 0.27) * 0.35), "tight")


@sound("champions/truss_mine", "land")
def tripwire_blast(r):
    return room(r, mix(smack(r, 0.08, 500, 9000, 0.014) * 1.2, boom(r, 0.6, 140, 44, 0.14), arc(r, 0.35, 210) * 0.9, at(arc(r, 0.2, 300), 0.06) * 0.5, at(rubble(r, 0.5, 900, None, "plate"), 0.03) * 0.6), "deck")


@sound("champions/truss_r", "ult")
def keystone(r):
    # Mast up and one full turn (0.6 s) while it draws; the Keystone lands at 1.0 s and the field comes on.
    d = 1.0
    turn = mix(tone(glide(0.62, 210, 470, 0.8), shape="saw") * bell(0.62, 0.55, 0.8) * 0.2, whoosh(r, 0.62, 260, 900, 0.6, 1.2, 0.4) * 0.5)
    drawn = mix(*[at(arc(r, 0.09, 220 * 1.09 ** i), 0.06 + 0.088 * i) * (0.3 + 0.03 * i) for i in range(9)])
    plates = mix(*[at(clack(r, 300 + 35 * i), 0.05 + 0.045 * i) * 0.5 for i in range(4)])
    fall_ = whoosh(r, 0.55, 900, 260, 0.93, 1.8, 0.8) * line(0.55, (0, 0.1), (0.55, 1)) * 1.1
    land_ = mix(boom(r, 1.2, 116, 30, 0.3) * 1.25, strike(r, "iron", 84, 1.6, 0.8, 0.9), strike(r, "plate", 190, 0.9, 0.8, 0.8) * 0.6, smack(r, 0.1, 300, 6500, 0.018))
    field = mix(plasma(r, 1.3, 82, 0.12, [(0, 0), (0.12, 1), (1.3, 0)], 5) * 0.6, swell(r, 1.3, [164.8, 246.9, 329.6], [(0, 0), (0.2, 1), (1.1, 0), (1.3, 0)], 1000) * 0.45)
    return room(r, mix(turn, drawn, plates, bead(r, d, [(0, 0), (0.3, 0.5), (0.95, 0.8), (d, 0)]) * 0.45, chirp(r, 987.8, 1318.5, 0.08) * 0.5, at(fall_, 0.44), at(land_, 0.99) * 1.35, at(field, 1.05), at(chirp(r, 1318.5, 1976.0, 0.08), 1.35) * 0.4), "hangar", 0.2)


@sound("champions/truss_passive", "soft")
def dug_in(r):
    # One more thing standing: two small locks and a pleased chirp.
    return room(r, mix(clack(r, 380) * 0.8, at(clack(r, 505), 0.07) * 0.6, at(chirp(r, 1174.7, 1568.0, 0.06), 0.12) * 0.55), "tight")


@sound("bodies/truss_loop", "loop", 1, True)
def thrusters(r):
    # Two small thrusters holding him up, and a gyro's whine over them.
    d = 6.6
    jet = sweep_filter(pink(r, d), slow(r, d, 2.0, 420, 760), 0.9) * 1.2 + hp(white(r, d), 3500) * 0.10
    gyro = tone(np.full(n_of(d), 392.0) * slow(r, d, 0.6, 0.985, 1.015)) * 0.10 + tone(np.full(n_of(d), 588.0) * slow(r, d, 0.6, 0.985, 1.015)) * 0.05
    return mix(jet * slow(r, d, 9, 0.75, 1.0), gyro, lp(pink(r, d), 200) * 0.6)


@sound("champions/truss_fall", "land")
def fall(r):
    # Its death: thrusters cut, it drops at 0.5 s, bounces, rolls onto its claw at 1.2 s; the last chirp runs down.
    cut_ = mix(tone(glide(0.5, 520, 110)) * line(0.5, (0, 0.35), (0.5, 0.05)), sweep_filter(pink(r, 0.5), glide(0.5, 900, 160), 0.8) * line(0.5, (0, 0.9), (0.5, 0)))
    drop = mix(strike(r, "plate", 178, 0.7, 0.7, 0.7), strike(r, "iron", 240, 0.5, 0.8, 0.3) * 0.6, thump(0.4, 135, 45, 0.11) * 1.1, smack(r, 0.06, 500, 5000, 0.012))
    roll = mix(at(clack(r, 330), 0.88) * 0.6, at(clack(r, 280), 1.04) * 0.5, at(mix(strike(r, "plate", 215, 0.5, 0.6, 0.5), thump(0.25, 130, 55, 0.07)), 1.2) * 0.7)
    t = 0.5
    last = bp(tone(glide(t, 1760, 420, 1.4)) + 0.4 * tone(glide(t, 3520, 840, 1.4)), 350, 5000) * line(t, (0, 0.5), (0.35, 0.3), (t, 0)) * slow(r, t, 14, 0.4, 1.0)
    return room(r, mix(cut_, at(drop, 0.51), roll, at(arc(r, 0.12, 200), 0.72) * 0.4, at(last, 1.3) * 0.5), "deck")
