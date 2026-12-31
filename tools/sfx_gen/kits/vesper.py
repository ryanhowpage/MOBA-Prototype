"""Vesper: a long coil cannon. The coils fire one after another down the
barrel, the slug cracks, and brass lands on the deck."""
from build import sound
from studio import *


def coils(r, d=0.09, n=9, lo=420, hi=2600):
    """The slug passing each coil, faster and faster: a rising zip of
    magnetic knocks. Her signature."""
    out = np.zeros(n_of(d + 0.08))
    for i in range(n):
        u = 1 - (1 - i / n) ** 0.6 if n > 1 else 0
        f = lo * (hi / lo) ** (i / max(1, n - 1))
        g = mix(tone(np.full(n_of(0.02), f)) * decay(0.02, 0.005, 0.0005), bp(white(r, 0.015), f, min(f * 3, 14000)) * decay(0.015, 0.003, 0.0002) * 1.4)
        k = n_of(d * (i / n) ** 0.65)
        out[k:k + len(g)] += g * (0.4 + 0.6 * i / n)
    return out


def crack(r, big=1.0):
    """A slug leaving faster than sound."""
    return mix(smack(r, 0.05, 1400, 12000, 0.006) * 1.3, smack(r, 0.12 * big, 260, 3200, 0.022 * big), thud(0.3 * big, 210 / big, 55 / big, 0.07 * big) * 1.1)


def casing(r, f=2700):
    """Brass on deck plate: three bounces and a roll."""
    f *= r.uniform(0.92, 1.1)
    return mix(*[at(strike(r, "bell", f * r.uniform(0.98, 1.02), 0.25, 0.8, 0.10, 0.01), t) * a for t, a in ((0, 0.8), (0.11, 0.5), (0.18, 0.32), (0.225, 0.2), (0.25, 0.12))])


def zap(r, d, f=140, amp=None):
    """Charge crawling along the barrel."""
    return plasma(r, d, f, 0.8, amp or [(0, 1), (d, 0)], 16)


@sound("attacks/vesper", "attack", 3)
def attack(r):
    f = r.uniform(0.95, 1.06)
    return room(r, mix(coils(r, 0.05, 6, 600 * f, 2600 * f) * 0.7, at(crack(r, 0.75), 0.03), at(zap(r, 0.16, 210 * f), 0.03) * 0.35, at(casing(r), 0.2) * 0.13), "deck", 0.2)


@sound("attacks/hit_vesper", "hit", 2)
def attack_hit(r):
    return room(r, mix(smack(r, 0.05, 900, 9000, 0.008), strike(r, "plate", 520, 0.2, 0.9, 0.3) * 0.7, zap(r, 0.12, 260) * 0.5, thud(0.14, 200, 85, 0.035) * 0.7), "tight")


@sound("champions/vesper_passive", "soft", 2)
def steady_aim(r):
    # The third round: a fatter charge up the coils under the shot.
    return room(r, mix(coils(r, 0.1, 12, 330, 3300), at(zap(r, 0.35, glide(0.35, 330, 165)), 0.05) * 0.6, at(strike(r, "glass", 1318.5, 0.6, 0.6, 0.3, 0.003), 0.08) * 0.5), "deck")


@sound("champions/vesper_q")
def longshot(r):
    # One huge round: out at 0.05 s, the bolt thrown and the case landing behind her.
    shot = mix(crack(r, 1.4) * 1.2, strike(r, "iron", 233, 0.6, 0.9, 0.5) * 0.5, zap(r, 0.35, glide(0.35, 260, 92)) * 0.5)
    away = sweep_filter(white(r, 0.7), glide(0.7, 5200, 900), 1.4) * line(0.7, (0, 0.8), (0.7, 0)) * 0.6
    bolt = mix(strike(r, "plate", 640, 0.12, 0.8, 0.25), at(strike(r, "plate", 470, 0.14, 0.8, 0.25), 0.075))
    return room(r, mix(coils(r, 0.06, 8), at(shot, 0.05), at(away, 0.06), at(bolt, 0.36) * 0.4, at(casing(r, 2100), 0.52) * 0.3), "hangar", 0.2)


@sound("champions/vesper_q_impact", "hit", 2)
def longshot_hit(r):
    return room(r, mix(strike(r, "plate", 290, 0.6, 1.0, 0.8), smack(r, 0.07, 800, 10000, 0.01) * 1.1, thud(0.35, 180, 50, 0.09) * 1.1, zap(r, 0.3, glide(0.3, 420, 110)) * 0.5, at(rubble(r, 0.4, 900, None, "plate"), 0.02) * 0.4), "deck")


@sound("champions/vesper_w")
def mine_throw(r):
    # Skidded out along the deck from 0.04 s, it unfolds, and ticks faster until it blows (1.1 s).
    d = 0.42
    skid = sweep_filter(white(r, d), glide(d, 2900, 1100), 2.2) * line(d, (0, 0), (0.05, 1), (d, 0)) * slow(r, d, 35, 0.4, 1.0) * 1.1
    legs = mix(*[at(mix(strike(r, "plate", 760 * 1.12 ** i, 0.12, 0.8, 0.3), strike(r, "steel", 2300, 0.08, 0.8, 0.05) * 0.4), 0.36 + 0.055 * i) for i in range(3)])
    t, ticks = 0.5, []
    while t < 1.08:
        ticks.append(at(mix(bp(tone(np.full(n_of(0.035), 1864.7), shape="square"), 900, 7000) * bell(0.035, 0.2, 0.6) * 0.5, smack(r, 0.01, 2000, 9000, 0.002) * 0.3), t))
        t += max(0.04, 0.17 * (1.1 - t) / 0.6)
    hum = zap(r, 0.6, glide(0.6, 90, 240), [(0, 0), (0.55, 0.8), (0.6, 0)]) * 0.35
    return room(r, mix(cloth(r, 0.1, 0.5) * 0.6, at(thud(0.12, 190, 95, 0.03), 0.04) * 0.7, at(skid, 0.04), legs * 0.8, mix(*ticks) * 0.75, at(hum, 0.5)), "deck")


@sound("champions/vesper_w_land", "land")
def mine_blast(r):
    blast = mix(smack(r, 0.09, 350, 9000, 0.014) * 1.2, burst(r, 0.9, 140, 40, 0.18) * 1.1, zap(r, 0.5, glide(0.5, 380, 70), [(0, 1), (0.5, 0)]) * 0.7)
    return room(r, mix(blast, at(rubble(r, 0.8, 620, None, "plate"), 0.02) * 0.8, at(gas(r, 0.6, 2600, 0.7, [(0, 1), (0.6, 0)]), 0.03) * 0.35), "deck", 0.2)


@sound("champions/vesper_e")
def lie_down(r):
    # Knees, then elbows (0.16 s), then the bipod's two feet on the deck at 0.36 s, and the coils wake.
    down = mix(cloth(r, 0.3, 0.8) * 0.7, at(thud(0.2, 150, 70, 0.05), 0.08), at(thud(0.25, 125, 55, 0.06), 0.2) * 1.1, at(strike(r, "plate", 380, 0.2, 0.6, 0.3), 0.2) * 0.4)
    feet = mix(at(strike(r, "plate", 700, 0.14, 0.8, 0.25), 0.34), at(strike(r, "plate", 640, 0.16, 0.8, 0.3), 0.39), at(strike(r, "steel", 1650, 0.22, 0.8, 0.12), 0.39) * 0.5)
    breath = bp(white(r, 0.5), 500, 2600) * line(0.5, (0, 0), (0.12, 1), (0.5, 0)) * 0.3
    wake = mix(at(coils(r, 0.16, 11, 300, 1900), 0.42) * 0.7, at(zap(r, 0.6, glide(0.6, 95, 190), [(0, 0), (0.25, 0.8), (0.6, 0)]), 0.4) * 0.5)
    return room(r, mix(down, feet, at(breath, 0.45), wake), "deck")


@sound("champions/vesper_vent")
def vent(r):
    # Everything holding her blows off with the heat.
    return room(r, mix(gas(r, 0.8, 3000, 0.7, [(0, 1), (0.8, 0)]), smack(r, 0.06, 500, 9000, 0.01), at(zap(r, 0.5, glide(0.5, 180, 420), [(0, 0.8), (0.5, 0)]), 0.02) * 0.6), "deck")


@sound("champions/vesper_up")
def get_up(r):
    # Up off her knee (0.09 s): bipod folded, breech open, and all the coils idling hot.
    snap = mix(strike(r, "plate", 540, 0.16, 0.8, 0.3), at(strike(r, "plate", 720, 0.14, 0.8, 0.25), 0.05), at(strike(r, "steel", 1760, 0.2, 0.9, 0.12), 0.09) * 0.6)
    runs = mix(*[at(coils(r, 0.09 - 0.012 * i, 9, 400 * 1.13 ** i, 2300 * 1.13 ** i), 0.08 + 0.125 * i) * (0.6 + 0.1 * i) for i in range(5)])
    brass = mix(*[at(casing(r), 0.3 + 0.07 * i) for i in range(5)])
    return room(r, mix(cloth(r, 0.14, 0.7) * 0.6, snap, runs, brass * 0.28, at(zap(r, 0.75, glide(0.75, 120, 260), [(0, 0), (0.5, 0.8), (0.75, 0)]), 0.1) * 0.4), "deck")


@sound("champions/vesper_r", "ult")
def orbital_lance(r):
    # The cannon swings up, the coils run at 0.02 s, and the lance goes at 0.1 s, tearing the whole lane.
    shot = mix(crack(r, 2.0) * 1.3, burst(r, 1.3, 135, 34, 0.3) * 1.1, strike(r, "iron", 147, 1.3, 0.9, 0.9) * 0.6)
    d = 1.5
    beam = mix(zap(r, d, glide(d, 196, 73), [(0, 1), (0.3, 0.8), (d, 0)]) * 0.8, tone(glide(d, 1568, 392, 0.7)) * line(d, (0, 0.3), (0.5, 0.12), (d, 0)))
    tear = sweep_filter(white(r, d), glide(d, 6000, 700, 0.8), 1.1) * line(d, (0, 1), (0.4, 0.5), (d, 0)) * 1.1
    return room(r, mix(coils(r, 0.1, 14, 300, 3800) * 1.1, at(shot, 0.1), at(beam, 0.1), at(tear, 0.1), at(casing(r, 1500), 0.85) * 0.25, at(casing(r, 1650), 0.98) * 0.2), "hangar", 0.24)


@sound("champions/vesper_r_impact", "hit", 2)
def orbital_lance_hit(r):
    return room(r, mix(smack(r, 0.1, 500, 10000, 0.016) * 1.1, burst(r, 0.6, 160, 44, 0.13), strike(r, "iron", 220, 0.7, 1.0, 0.6) * 0.8, zap(r, 0.5, glide(0.5, 520, 85)) * 0.7), "deck")


@sound("champions/vesper_fall", "land")
def fall(r):
    # Her knees go, she lands at 1 s, and the long cannon hits the deck at 1.12 s and bounces once.
    down = mix(thud(0.35, 130, 55, 0.09), cloth(r, 0.3, 0.8), strike(r, "plate", 380, 0.3, 0.5, 0.3) * 0.4)
    gun = lambda f: mix(strike(r, "iron", f, 1.1, 0.85, 0.7), strike(r, "steel", f * 3.6, 0.7, 0.8, 0.25) * 0.4, strike(r, "plate", f * 2.4, 0.4, 0.8, 0.4) * 0.6)
    dying = mix(*[at(bp(tone(np.full(n_of(0.03), 1864.7), shape="square"), 900, 7000) * bell(0.03, 0.2, 0.6), t) for t in (0.4, 0.65, 0.82, 0.95, 1.05)]) * 0.10
    return room(r, mix(dying, at(zap(r, 0.7, glide(0.7, 150, 45)), 0.1) * 0.25, at(down, 1.0) * 0.8, at(gun(165), 1.12), at(gun(172), 1.33) * 0.4), "deck")
