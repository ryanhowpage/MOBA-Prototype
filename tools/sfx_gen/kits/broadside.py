"""Broadside: a ship's gun carried by hand. Deep powder thuds, brass shells
clinking home, and the breech ringing shut like a gun port."""
from build import sound
from studio import *


def powder(r, big=1.0):
    """A black powder gun: a push more than a crack, with fire in it. The body
    of every shot she fires."""
    mouth = lp(white(r, 0.35 * big), 1500) * decay(0.35 * big, 0.07 * big, 0.002) * 1.1
    bark = bp(white(r, 0.22 * big), 380, 1700) * decay(0.22 * big, 0.045 * big, 0.001) * 1.5
    return mix(smack(r, 0.07, 300, 5200, 0.016) * 1.4, bark, burst(r, 0.7 * big, 128, 42 / big ** 0.4, 0.12 * big) * 0.8, thud(0.4 * big, 190, 62, 0.08 * big) * 0.6, mouth)


def brass(r, f=1480, d=0.32):
    """A brass shell touched against the rack: short, warm and a little cracked.
    Her signature."""
    f *= r.uniform(0.96, 1.05)
    return mix(strike(r, "bell", f, d, 0.75, 0.22, 0.015), strike(r, "plate", f * 0.52, 0.09, 0.7, 0.2) * 0.5, smack(r, 0.012, 1800, 7000, 0.002) * 0.35)


def breech(r, big=1.0):
    """The breech block slammed shut and locked."""
    return mix(strike(r, "iron", 246 / big, 0.45, 0.9, 0.35), strike(r, "plate", 610 / big, 0.16, 0.9, 0.35) * 0.8, smack(r, 0.03, 500, 6000, 0.006) * 0.8, thud(0.16, 170, 80, 0.04) * 0.9,
               at(strike(r, "plate", 1050 / big, 0.07, 0.9, 0.2), 0.055) * 0.55)


def slide(r, d, lo=700, hi=2300):
    """Brass running along a steel rail."""
    run = sweep_filter(white(r, d), glide(d, lo, hi), 3.0) * bell(d, 0.7, 1.2) * slow(r, d, 45, 0.45, 1.0)
    return mix(run * 0.9, scatter(r, d, 42, lambda q: strike(q, "steel", q.uniform(1500, 2600), 0.05, 0.7, 0.08) * 0.35))


def grit(r, d=0.7, rate=None):
    return rubble(r, d, 520, rate, "plate")


@sound("attacks/broadside", "attack", 3)
def attack(r):
    # A deep thud for every shell, then the rack clinks as the next one shifts up.
    return room(r, mix(powder(r, 0.72), at(brass(r, 1560, 0.22), 0.2) * 0.16), "deck", 0.18)


@sound("champions/broadside_attack", "attack")
def attack_plain(r):
    return attack(r)


@sound("attacks/hit_broadside", "hit", 2)
def attack_hit(r):
    return room(r, mix(smack(r, 0.07, 420, 6200, 0.014) * 1.3, thud(0.2, 190, 78, 0.04) * 0.6, strike(r, "plate", 430, 0.18, 0.9, 0.3) * 0.8), "tight")


@sound("champions/broadside_shell", "hit", 2)
def shell(r):
    # The small burst around whoever the shell hit.
    return room(r, mix(smack(r, 0.08, 320, 6500, 0.018) * 1.3, burst(r, 0.4, 150, 62, 0.07) * 0.8, fire(r, 0.3, 0.6, [(0, 1), (0.3, 0)]) * 0.5, at(grit(r, 0.3), 0.03) * 0.25), "deck", 0.16)


@sound("champions/broadside_last_shell", "land", 2)
def last_shell(r):
    # The fifth: twice the powder, and the empty rack rings after it.
    ring = strike(r, "bell", 392, 1.0, 0.8, 0.5, 0.01)
    return room(r, mix(smack(r, 0.1, 240, 7500, 0.018) * 1.1, burst(r, 1.1, 118, 34, 0.24) * 1.25, fire(r, 0.7, 1.2, [(0, 1), (0.7, 0)]) * 0.6, at(grit(r, 0.75), 0.04) * 0.55, at(ring, 0.02) * 0.32), "hangar", 0.2)


def _loading(r, end):
    # The breech drops open, two shells come off the rack and go in.
    out = [mix(strike(r, "iron", 330, 0.3, 0.7, 0.3) * 0.8, strike(r, "plate", 760, 0.1, 0.8, 0.25)), at(cloth(r, 0.2, 0.5), 0.14) * 0.45]
    for i, t in enumerate((0.34, 0.95)):
        out += [at(brass(r, 1480 * 1.12 ** i), t * end / 1.5) * 0.7, at(slide(r, 0.16, 900, 2000), (t + 0.16) * end / 1.5) * 0.45, at(brass(r, 1240 * 1.12 ** i, 0.2), (t + 0.32) * end / 1.5) * 0.55]
    return mix(*out)


@sound("champions/broadside_reload", "soft", 2)
def reload(r):
    # 1.5 s: open at 0, a shell at 0.35 and 0.95 s, the ramming stroke at 1.3.
    return room(r, mix(_loading(r, 1.5), at(breech(r, 1.0), 1.3) * 0.8), "deck", 0.12)


@sound("champions/broadside_loaded", "soft", 2)
def loaded(r):
    # Five brass clinks up a scale: the rack is full.
    return room(r, mix(*[at(brass(r, 1108 * 1.095 ** i, 0.24), 0.035 * i) * (0.55 + 0.1 * i) for i in range(5)]), "tight", 0.14)


@sound("champions/broadside_passive", "soft")
def passive(r):
    return loaded(r)


@sound("champions/broadside_q")
def both_sides(r):
    # Two guns at once: 0.045 s in, one a hair behind the other, and two cases on the deck.
    port, starboard = powder(r, 1.15), powder(r, 1.05)
    away = sweep_filter(white(r, 0.5), glide(0.5, 2600, 500), 1.3) * line(0.5, (0, 0.8), (0.5, 0)) * 0.5
    return room(r, mix(cloth(r, 0.08, 0.6) * 0.4, at(port, 0.045), at(starboard, 0.082) * 0.95, at(away, 0.07), at(brass(r, 1010, 0.4), 0.42) * 0.3, at(brass(r, 1190, 0.4), 0.55) * 0.24), "hangar", 0.22)


@sound("champions/broadside_q_impact", "hit", 2)
def both_sides_hit(r):
    # Round shot: solid iron, no burst.
    return room(r, mix(strike(r, "iron", 205, 0.5, 1.0, 0.6), smack(r, 0.06, 500, 7000, 0.011), thud(0.28, 170, 52, 0.07) * 1.1, at(grit(r, 0.35), 0.02) * 0.4), "deck")


@sound("champions/broadside_w")
def fresh_rack(r):
    # The full rack slides round her side and slams home at 0.17 s, then locks.
    slam = mix(breech(r, 1.25) * 1.2, *[at(brass(r, 980 * 1.1 ** i, 0.3), 0.004 * i) * 0.4 for i in range(5)])
    lock = mix(strike(r, "plate", 1320, 0.07, 0.9, 0.2), at(strike(r, "steel", 2100, 0.25, 0.9, 0.12), 0.012) * 0.5)
    return room(r, mix(slide(r, 0.19, 500, 2600) * 1.1, at(slam, 0.17), at(lock, 0.3) * 0.8), "deck", 0.16)


@sound("champions/broadside_e")
def hard_to_port(r):
    # Boots scrape the deck for the whole slide, the coat snaps, two shells drop in.
    d = 0.32
    scrape = sweep_filter(white(r, d), glide(d, 1900, 760), 2.0) * line(d, (0, 0.2), (0.03, 1), (0.24, 0.7), (d, 0)) * slow(r, d, 60, 0.35, 1.0) * 1.2
    boot = lambda f: mix(thud(0.12, f, 78, 0.03), smack(r, 0.03, 300, 2600, 0.007) * 0.7)
    snap = mix(cloth(r, 0.2, 0.95), at(smack(r, 0.035, 700, 5200, 0.006), 0.06) * 0.8)
    return room(r, mix(boot(165), scrape, at(snap, 0.03) * 1.1, at(boot(140), 0.27) * 1.1, at(brass(r, 1300), 0.3) * 0.5, at(brass(r, 1480), 0.38) * 0.5), "deck", 0.15)


@sound("champions/broadside_r", "ult")
def rolling_barrage(r):
    # Heels down and the breech locked, then the ship's guns answer from far off:
    # one ragged salvo and shells coming over. The rows bring their own blasts.
    heels = mix(thud(0.25, 140, 66, 0.05), at(thud(0.25, 130, 60, 0.05), 0.09), smack(r, 0.05, 300, 3200, 0.012))
    salvo = mix(*[at(lp(powder(r, 1.3), 1500 - 90 * i) * (0.8 - 0.08 * i), t) for i, t in enumerate((0, 0.07, 0.12, 0.21, 0.27, 0.36))])
    over = sweep_filter(white(r, 0.9), glide(0.9, 2900, 620), 4.5) * bell(0.9, 0.35, 1.5) * 0.9
    return room(r, mix(heels, breech(r, 1.5) * 0.6, at(salvo, 0.07), at(over, 0.12)), "hangar", 0.26)


@sound("champions/broadside_row", "land", 3)
def row(r):
    # Five shells side by side, a few hundredths apart, and the deck coming back down.
    hits = [at(powder(r, r.uniform(0.95, 1.25)) * r.uniform(0.6, 0.85), 0.018 * i) for i in range(5)]
    return room(r, mix(smack(r, 0.1, 260, 7000, 0.017), *hits, at(grit(r, 0.7), 0.05) * 0.55, fire(r, 0.5, 1.1, [(0, 1), (0.5, 0)]) * 0.5), "hangar", 0.2)


@sound("champions/broadside_ceasefire", "soft")
def ceasefire(r):
    # Stopped early: the breech drops open and one unused shell goes back.
    return room(r, mix(strike(r, "iron", 330, 0.3, 0.7, 0.3) * 0.8, strike(r, "plate", 760, 0.1, 0.8, 0.25), at(brass(r, 1240), 0.12) * 0.6), "deck")


@sound("champions/broadside_death", "land")
def death(r):
    # The breech blows open and the fire goes out of the gun. broadside_fall brings her down.
    hiss = gas(r, 0.75, 1900, 0.8, [(0, 0), (0.05, 1), (0.75, 0)])
    return room(r, mix(powder(r, 0.8) * 0.8, breech(r, 1.6), at(hiss, 0.08) * 0.6, at(strike(r, "bell", 311, 1.1, 0.6, 0.6, 0.01), 0.05) * 0.4), "deck", 0.2)


@sound("champions/broadside_fall", "land")
def fall(r):
    # Her knees go, she lands at 1 s, the cannon after her, and the last shells roll out of the rack.
    down = mix(thud(0.35, 135, 54, 0.09), cloth(r, 0.35, 0.95), strike(r, "plate", 300, 0.25, 0.5, 0.25) * 0.4)
    gun = lambda f: mix(strike(r, "iron", f, 1.0, 0.85, 0.6), strike(r, "bell", f * 2.7, 0.6, 0.7, 0.3) * 0.35, thud(0.22, 150, 60, 0.05) * 0.8)
    loose = mix(*[at(brass(r, 1350 * r.uniform(0.85, 1.15), 0.3), t) * a for t, a in ((0, 0.7), (0.09, 0.5), (0.2, 0.5), (0.27, 0.3), (0.34, 0.25), (0.38, 0.15))])
    return room(r, mix(at(thud(0.2, 120, 60, 0.05), 0.5) * 0.35, at(cloth(r, 0.4, 0.8), 0.35) * 0.35, at(down, 1.0) * 0.9, at(gun(150), 1.12), at(gun(158), 1.3) * 0.35, at(loose, 1.2) * 0.4), "deck")
