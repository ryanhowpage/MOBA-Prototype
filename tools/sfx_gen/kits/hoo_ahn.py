"""Hoo-Ahn: an old siege gun that walks. Heavy iron and slow gears, a flat
cannon thump up close, a long crack that rolls away in Cannon form, and a
lighthouse horn of two notes, low and then high."""
from build import sound
from studio import *

LOW, HIGH = 196.0, 293.7


def shot(r, big=1.0, tail=0.0):
    """Its gun: a flat, short thump. `tail` lets it roll away over a valley."""
    out = [smack(r, 0.06, 260, 5600, 0.013) * 1.4, thud(0.42 * big, 165, 48, 0.085 * big) * 1.1, burst(r, 0.6 * big, 110, 36 / big ** 0.4, 0.1 * big) * 0.8,
           bp(white(r, 0.2 * big), 300, 1350) * decay(0.2 * big, 0.04 * big, 0.001) * 1.3, strike(r, "iron", 172 / big, 0.4 * big, 0.8, 0.3) * 0.35]
    if tail:
        for i, t in enumerate((0.16, 0.31, 0.5, 0.74)):
            out.append(at(lp(burst(r, 0.7, 92 - 8 * i, 34, 0.2), 900 - 150 * i), t) * tail * 0.55 ** i)
        roll = lp(white(r, 1.5), 420) * line(1.5, (0, 0), (0.12, 1), (0.6, 0.45), (1.5, 0)) * slow(r, 1.5, 7, 0.4, 1.0)
        out.append(at(roll, 0.08) * tail * 0.8)
    return mix(*out)


def tooth(r, f=620, k=1.0):
    """One tooth of a big ratchet falling into place."""
    return mix(strike(r, "plate", f * r.uniform(0.97, 1.03), 0.07, 0.9, 0.25), smack(r, 0.018, 700, 5200, 0.004) * 0.8, thud(0.06, 180, 110, 0.015) * 0.5) * k


def ratchet(r, d, count, f0=540, f1=760):
    """`count` teeth over `d` seconds, climbing from f0 to f1, over a gear's hum."""
    hum = motor(r, d, glide(d, 300, 620), 5.0, 0.5, [(0, 0), (0.04, 1), (d * 0.85, 0.8), (d, 0)]) * 0.35
    return mix(hum, *[at(tooth(r, f0 + (f1 - f0) * i / max(1, count - 1), 0.7 + 0.3 * i / count), d * i / count) for i in range(count)])


def clank(r, f=205, k=1.0):
    """A plate as thick as a door shutting."""
    return mix(strike(r, "iron", f, 0.5, 0.9, 0.35), strike(r, "plate", f * 2.3, 0.2, 0.9, 0.3) * 0.8, thud(0.2, 150, 62, 0.05), smack(r, 0.04, 300, 4200, 0.009) * 0.9) * k


def latch(r):
    return mix(strike(r, "plate", 1180, 0.08, 0.9, 0.2), at(strike(r, "steel", 1720, 0.22, 0.9, 0.12), 0.014) * 0.5, smack(r, 0.02, 900, 6000, 0.004) * 0.5)


def steam(r, d, f=2300, k=1.0):
    return gas(r, d, f, 0.7, [(0, 0), (0.03, 1), (d * 0.4, 0.5), (d, 0)]) * k


def stomp(r, f=130, k=1.0):
    return mix(thud(0.24, f, 52, 0.055), smack(r, 0.04, 220, 2400, 0.009) * 0.7, strike(r, "plate", f * 3.1, 0.12, 0.6, 0.2) * 0.35) * k


def horn(r, f, d):
    """The Fifth Tower's horn: reeds in a long brass throat."""
    wob = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * tt(d))
    env = line(d, (0, 0), (0.07, 1), (d * 0.7, 0.85), (d, 0))
    body = tone(f * wob, d, "saw") + 0.6 * tone(f * 1.003, d, "saw") + 0.5 * tone(f * 0.5, d)
    breath = bp(white(r, d), f * 2, f * 6) * 0.12
    return (lp(body, 1250) * 0.5 + breath) * env


def shell_in(r, f=880):
    """A brass shell as long as an arm, dropped into its place."""
    return mix(strike(r, "bell", f, 0.3, 0.7, 0.2, 0.015), strike(r, "plate", f * 0.55, 0.12, 0.8, 0.25) * 0.8, thud(0.1, 200, 110, 0.02) * 0.6, smack(r, 0.02, 1200, 6000, 0.004) * 0.4)


# ------------------------------------------------------------ basic attacks

@sound("champions/hoo_ahn_attack", "attack", 3)
def attack_tank(r):
    # Arm's length: a flat thump and the plates rattling after it.
    return room(r, mix(shot(r, 0.68), at(strike(r, "plate", 520, 0.14, 0.7, 0.2), 0.05) * 0.4), "tight", 0.16)


@sound("champions/hoo_ahn_attack_second", "attack", 3)
def attack_cannon(r):
    # The long barrel: a deeper push, and the shot going away.
    away = sweep_filter(white(r, 0.35), glide(0.35, 3000, 700), 1.4) * line(0.35, (0, 0.7), (0.35, 0))
    return room(r, mix(shot(r, 0.95, 0.22), at(away, 0.03) * 0.4), "hangar", 0.16)


@sound("attacks/hit_hoo_ahn", "hit", 2)
def attack_hit(r):
    return room(r, mix(smack(r, 0.07, 360, 5600, 0.014) * 1.3, thud(0.22, 170, 66, 0.045) * 0.8, strike(r, "iron", 260, 0.25, 0.9, 0.3) * 0.7), "tight")


# ---------------------------------------------------------------- the passive

@sound("champions/hoo_ahn_reload", "soft", 2)
def reload(r):
    # Three shells click home. The breech shuts with hoo_ahn_loaded.
    clicks = [at(mix(shell_in(r, 760 * 1.12 ** i), at(tooth(r, 900), 0.05) * 0.6), 0.16 + 0.24 * i) for i in range(3)]
    return room(r, mix(strike(r, "iron", 290, 0.3, 0.7, 0.3) * 0.7, steam(r, 0.25, 2600, 0.25), *clicks), "deck", 0.12)


@sound("champions/hoo_ahn_loaded", "soft", 2)
def loaded(r):
    return room(r, mix(clank(r, 236, 1.0), at(latch(r), 0.07) * 0.8), "deck", 0.14)


@sound("champions/hoo_ahn_passive", "soft")
def passive(r):
    return loaded(r)


# ------------------------------------------------------------------ Tank form

@sound("champions/hoo_ahn_q", "cast", 2)
def scattershot(r):
    # A wide bark and a handful of shot singing off the deck.
    sing = scatter(r, 0.4, 60, lambda q: strike(q, "steel", q.uniform(1300, 3400), 0.08, 0.8, 0.1) * 0.5, amp=[(0, 1), (0.4, 0)])
    return room(r, mix(shot(r, 1.05), bp(white(r, 0.3), 700, 3800) * decay(0.3, 0.06, 0.001) * 1.1, at(sing, 0.04) * 0.55, at(rubble(r, 0.4, 480, None, "plate"), 0.06) * 0.35), "deck", 0.2)


@sound("champions/hoo_ahn_q_impact", "hit", 2)
def scattershot_hit(r):
    return room(r, mix(*[at(mix(smack(r, 0.04, 500, 6200, 0.008), strike(r, "plate", r.uniform(380, 760), 0.12, 0.9, 0.2) * 0.7), t) for t in (0, 0.018, 0.041)], thud(0.18, 180, 80, 0.04) * 0.7), "tight")


@sound("champions/hoo_ahn_e")
def keep_walking(r):
    # Plates lock, then it is already stomping forward.
    return room(r, mix(clank(r, 250, 0.8), at(latch(r), 0.05) * 0.6, steam(r, 0.35, 2100, 0.4), *[at(stomp(r, 140 - 8 * i, 0.9), t) for i, t in enumerate((0.13, 0.25, 0.38, 0.5))]), "deck", 0.18)


@sound("champions/hoo_ahn_walk_shot", "hit", 3)
def walk_shot(r):
    # A light charge: a pop, not a thump.
    return room(r, mix(shot(r, 0.42), at(tooth(r, 820), 0.09) * 0.35), "deck", 0.14)


@sound("champions/hoo_ahn_r", "ult")
def groundbreaker(r):
    # It fires into the floor and goes up. hoo_ahn_slam brings it down 0.6 s later.
    up = sweep_filter(white(r, 0.5), glide(0.5, 380, 1500), 1.2) * bell(0.5, 0.6, 1.4) * 0.6
    creak = groan(r, 0.4, 62, 0.6, [(0, 0), (0.1, 1), (0.4, 0)]) * 0.4
    return room(r, mix(shot(r, 1.35), at(rubble(r, 0.5, 380), 0.04) * 0.7, at(up, 0.06), at(creak, 0.12)), "hangar", 0.2)


@sound("champions/hoo_ahn_slam", "ult_land", 2)
def slam(r):
    # All that iron at once, then the three rings of deck breaking outward.
    rings = [at(mix(burst(r, 0.7, 100 - 14 * i, 34, 0.14) * (0.8 - 0.18 * i), rubble(r, 0.6, 420 + 90 * i) * 0.6), 0.075 * i) for i in range(3)]
    return room(r, mix(clank(r, 118, 1.2), boom(r, 1.1, 92, 28, 0.32) * 1.1, smack(r, 0.1, 200, 5200, 0.02), *rings), "hangar", 0.24)


# --------------------------------------------------------------------- Unfold

@sound("champions/hoo_ahn_w")
def lever(r):
    # The lever goes over and the steam lets go; the gears follow.
    return room(r, mix(latch(r), steam(r, 0.45, 2500, 0.6), at(tooth(r, 480), 0.03)), "deck", 0.14)


@sound("champions/hoo_ahn_unfold")
def unfold(r):
    # 0.75 s: plates off, the barrel cranks out, and it locks.
    out = [at(clank(r, 262, 0.55), 0.04), at(ratchet(r, 0.52, 9, 470, 800), 0.1), at(steam(r, 0.3, 1900, 0.35), 0.3), at(clank(r, 176, 1.15), 0.7), at(latch(r), 0.78), at(steam(r, 0.35, 2800, 0.4), 0.74)]
    return room(r, mix(*out), "deck", 0.18)


@sound("champions/hoo_ahn_fold")
def fold(r):
    # The same gears backward, then the plates shut one, two.
    out = [at(ratchet(r, 0.48, 9, 800, 450), 0.04), at(steam(r, 0.3, 1700, 0.3), 0.2), at(clank(r, 225, 0.8), 0.6), at(clank(r, 190, 1.15), 0.71), at(latch(r), 0.8) * 0.8]
    return room(r, mix(*out), "deck", 0.18)


# ---------------------------------------------------------------- Cannon form

@sound("champions/hoo_ahn_cq")
def last_call_aim(r):
    # Half a second of rising whine, then nothing: hoo_ahn_fire is the shot.
    d = 0.5
    f = glide(d, 240, 1500, 1.7)
    env = line(d, (0, 0), (0.08, 0.5), (0.46, 1), (d, 0))
    whine = (tone(f, d) * 0.5 + lp(tone(f * 1.004, d, "saw"), 2600) * 0.25 + tone(f * 2.01, d) * 0.12) * env
    air = sweep_filter(white(r, d), glide(d, 600, 4200), 3.0) * env * 0.5
    return room(r, mix(tooth(r, 560), whine, air, at(tooth(r, 760), 0.17) * 0.7, at(tooth(r, 940), 0.32) * 0.7), "tight", 0.12)


@sound("champions/hoo_ahn_fire", "ult")
def last_call(r):
    # A crack that hurts, and the echo coming back off the far side.
    crack = mix(smack(r, 0.05, 900, 9000, 0.007) * 2.0, bp(white(r, 0.12), 1200, 7000) * decay(0.12, 0.02, 0.0005) * 1.6)
    away = sweep_filter(white(r, 0.8), glide(0.8, 4200, 500), 1.6) * line(0.8, (0, 1), (0.8, 0)) * 0.6
    back = lp(shot(r, 1.1), 800) * 0.4
    return room(r, mix(crack, shot(r, 1.45, 0.7), at(away, 0.02), at(back, 0.62)), "hangar", 0.28)


@sound("champions/hoo_ahn_cq_impact", "hit", 2)
def last_call_hit(r):
    return room(r, mix(smack(r, 0.08, 400, 7500, 0.013) * 1.3, strike(r, "iron", 188, 0.6, 1.0, 0.5), thud(0.36, 160, 44, 0.09) * 1.2, at(rubble(r, 0.35, 520, None, "plate"), 0.03) * 0.4), "deck")


@sound("champions/hoo_ahn_execute", "land")
def execute(r):
    # The Fifth Tower calls: one low, one high. Everyone is out.
    return room(r, mix(horn(r, LOW, 0.5), at(horn(r, HIGH, 0.95), 0.42)), "hangar", 0.34)


@sound("champions/hoo_ahn_ce")
def sights_up(r):
    # The sight cranks up its scale and clicks.
    glint = strike(r, "glass", 1760, 0.6, 0.5, 0.35)
    return room(r, mix(ratchet(r, 0.34, 7, 700, 1150), at(latch(r), 0.36) * 1.3, at(glint, 0.37) * 0.4), "deck", 0.14)


@sound("champions/hoo_ahn_cr", "ult")
def no_retreat(r):
    # Four feet driven into the deck, one after another, and the lamp comes on.
    feet = [at(mix(stomp(r, 128 - 6 * i, 1.1), clank(r, 170 - 8 * i, 0.7), rubble(r, 0.3, 420) * 0.45), t) for i, t in enumerate((0.08, 0.17, 0.27, 0.38))]
    lamp = swell(r, 0.9, [LOW, HIGH], [(0, 0), (0.25, 1), (0.9, 0)]) * 0.45
    return room(r, mix(steam(r, 0.3, 1900, 0.4), *feet, at(boom(r, 0.8, 84, 32, 0.22), 0.38) * 0.8, at(lamp, 0.42)), "hangar", 0.2)


@sound("champions/hoo_ahn_pull_up", "soft")
def pull_up(r):
    return room(r, mix(rubble(r, 0.35, 440) * 0.6, at(ratchet(r, 0.25, 4, 620, 480), 0.03) * 0.8, at(stomp(r, 130), 0.3)), "deck")


# ---------------------------------------------------------------------- death

@sound("champions/hoo_ahn_death", "land")
def death(r):
    # The boiler lets go and the gears run down. hoo_ahn_fall brings it down.
    d = 0.9
    down = motor(r, d, glide(d, 620, 90), 5.0, 0.7, [(0, 0.8), (0.4, 0.7), (d, 0)]) * 0.6
    return room(r, mix(clank(r, 150, 1.0), at(steam(r, 0.9, 1700, 0.8), 0.04), down, *[at(tooth(r, 700 - 60 * i, 0.7), 0.1 + 0.05 * i + 0.022 * i * i) for i in range(6)]), "deck", 0.2)


@sound("champions/hoo_ahn_fall", "land")
def fall(r):
    # The legs fold, the hull meets the deck at 1 s, and the horn tries once more.
    sag = groan(r, 0.7, 54, 0.6, [(0, 0), (0.3, 1), (0.7, 0)]) * 0.5
    down = mix(clank(r, 110, 1.3), boom(r, 0.8, 88, 30, 0.22) * 0.7, rubble(r, 0.6, 400, None, "plate") * 0.6)
    last = lp(horn(r, LOW * 0.94, 0.8), 700) * line(0.8, (0, 1), (0.8, 0))
    return room(r, mix(at(sag, 0.3), at(down, 1.0), at(clank(r, 170, 0.5), 1.2), at(last, 1.3) * 0.35), "deck", 0.2)
