"""Beepis: a courier with a railgun made of a relay buoy's capacitor. Steel
rails, an arc between them, and the three-note beep of the courier ship."""
from build import sound
from studio import *
from kits._pilots import *

CALL = (988, 1319, 1661)


def rail(r, size=1.0, d=0.5):
    """The slug leaves: a crack, both rails ringing, and the arc closing behind it."""
    crack = mix(smack(r, 0.06, 900, 9000, 0.007) * 1.2, smack(r, 0.1, 250, 2200, 0.018) * 0.7 * size)
    ring = mix(strike(r, "steel", 760 / size ** 0.5, d, 0.95, 0.4), strike(r, "steel", 803 / size ** 0.5, d, 0.95, 0.35)) * 0.45
    zip_ = tone(glide(0.14, 5200, 700 / size, 0.5)) * decay(0.14, 0.04) * 0.4
    return mix(crack, ring, zip_, arc(r, d * 0.5, 0.6) * 0.6, thud(0.3, 170 / size, 50, 0.06 * size) * size)


def coils(r, d, a=180, b=1400, amp=None):
    """The capacitor filling: a whine that climbs in small steps."""
    f = glide(d, a, b, 1.3) * (1 + 0.03 * np.sign(tone(np.full(n_of(d), 24.0))))
    return (lp(tone(f, shape="saw"), 3200) * 0.5 + tone(f * 2.01) * 0.2) * line(d, *(amp or [(0, 0.25), (d * 0.9, 1), (d, 0)]))


@sound("attacks/beepis", "attack", 3)
def attack(r):
    return room(r, rail(r, 0.8 * r.uniform(0.95, 1.05), 0.3), "tight")


@sound("attacks/hit_beepis", "hit", 2)
def attack_hit(r):
    return room(r, mix(smack(r, 0.05, 700, 7000, 0.008), strike(r, "plate", 620, 0.16, 0.9, 0.25) * 0.6, arc(r, 0.2, 0.5) * 0.7), "tight")


@sound("champions/beepis_q")
def rail_spike(r):
    # Shouldered at once and fired at 0.05 s; the rails sing after it.
    return room(r, mix(strike(r, "plate", 900, 0.06, 0.7, 0.15) * 0.4, coils(r, 0.06, 700, 2600), at(rail(r, 1.15, 0.7), 0.05), at(arc(r, 0.4, 0.8), 0.07) * 0.5), "deck")


@sound("champions/beepis_q_impact", "hit", 2)
def rail_spike_hit(r):
    # A spike of rail driven into plate, splinters of it skipping off.
    chips = scatter(r, 0.35, [(0, 60), (0.35, 8)], lambda q: strike(q, "steel", q.uniform(1800, 4600), 0.08, 0.9, 0.08), [(0, 1), (0.35, 0.3)]) * 0.35
    return room(r, mix(smack(r, 0.07, 500, 7000, 0.011), strike(r, "iron", 330, 0.4, 0.9, 0.5) * 0.9, thud(0.25, 180, 60, 0.05), arc(r, 0.3, 0.8) * 0.7, at(chips, 0.02)), "deck")


@sound("champions/beepis_w")
def thruster_burst(r):
    # Both packs light and throw the courier forward for a quarter second,
    # and the ship's three-note beep goes by with the jets.
    beeps = mix(*[at(bp(tone(np.full(n_of(0.09), f)), 600, 5200) * decay(0.09, 0.04, 0.003), 0.03 + 0.085 * i) for i, f in enumerate((1318.5, 1568.0, 2093.0))])
    push = mix(ignite(r, 0.3, 0.6) * 1.2, thud(0.25, 160, 60, 0.06))
    d = 0.62
    jet = gas(r, d, 2100, 0.8, [(0, 0), (0.02, 1), (0.25, 0.8), (d, 0)], 0.25) * 0.9
    roar = fire(r, d, 0.5, [(0, 0.4), (0.05, 1), (0.27, 0.8), (d, 0)], 0.2) * 1.1
    hum = coils(r, 0.4, 500, 1500, [(0, 0.6), (0.4, 0)]) * 0.3
    return room(r, mix(push * 0.8, jet * 0.8, roar * 0.55, hum, beeps * 0.7, whoosh(r, 0.42, 500, 2400, 0.35) * 0.9), "deck")


@sound("champions/beepis_e")
def charged_slug(r):
    # The slug drops in the breech, the capacitor dumps into the coils, and the visor calls ready.
    load = mix(strike(r, "plate", 520, 0.16, 0.8, 0.3), at(strike(r, "steel", 1450, 0.14, 0.8, 0.15), 0.05) * 0.6, smack(r, 0.04, 500, 5000, 0.007) * 0.6)
    d = 0.5
    fill = mix(coils(r, d, 160, 1100) * 0.8, arc(r, d, 0.9, [(0, 0.2), (0.45, 1), (d, 0)]) * 0.6)
    lock = mix(strike(r, "iron", 280, 0.45, 0.85, 0.6), smack(r, 0.05, 600, 6000, 0.009) * 0.7, thud(0.2, 170, 70, 0.04))
    return room(r, mix(load, at(fill, 0.04), at(lock, 0.5) * 0.9, at(notes(CALL, 0.07, 0.065), 0.55) * 0.35), "deck")


@sound("champions/beepis_r", "ult")
def long_haul(r):
    # Down on one knee, the lock snaps shut, and the big one goes at 0.1 s. Then the ship tracks it.
    shot = mix(rail(r, 1.7, 1.3) * 1.2, blast(r, 1.3, 110, 34, 0.3) * 0.9, at(gas(r, 0.8, 1500, 0.8, [(0, 1), (0.8, 0)]), 0.03) * 0.4)
    air = whoosh(r, 0.9, 2600, 400, 0.06, 1.1, 0.4) * 0.6
    track = notes(CALL, 0.17, 0.12) * 0.42
    return room(r, mix(strike(r, "plate", 480, 0.1, 0.8, 0.3) * 0.6, coils(r, 0.11, 400, 3000), at(shot, 0.1), at(air, 0.11), at(track, 0.42)), "hangar", 0.2)


@sound("champions/beepis_r_impact", "hit", 2)
def long_haul_hit(r):
    body = mix(smack(r, 0.1, 300, 7000, 0.018), strike(r, "iron", 190, 0.8, 0.95, 0.7), blast(r, 0.8, 120, 38, 0.18) * 0.9, arc(r, 0.6, 1.3) * 0.8)
    return room(r, mix(body, at(rubble(r, 0.6, 700, None, "plate"), 0.04) * 0.6), "deck")


@sound("champions/beepis_passive_double_shot", "soft")
def rhythm_ready(r):
    return room(r, mix(strike(r, "plate", 1100, 0.06, 0.7, 0.1) * 0.3, notes(CALL, 0.075, 0.07)), "tight")


@sound("champions/beepis_passive_double_shot_fire", "soft", 2)
def second_round(r):
    return room(r, mix(rail(r, 0.55, 0.2), at(beep(CALL[2], 0.06), 0.02) * 0.25), "tight")


@sound("champions/beepis_fall", "land")
def fall(r):
    # The packs cough out, the call sags, the railgun swings down, and all of it lands at 1.1 s.
    cough = fire(r, 0.9, 0.5, [(0, 0.8), (0.9, 0)], 0.4) * (np.abs(tone(np.full(n_of(0.9), 14.0))) ** 0.5)
    sag = mix(beep(880, 0.12), at(beep(740, 0.14), 0.24), at(beep(494, 0.3) * line(0.3, (0, 1), (0.3, 0)), 0.5)) * 0.4
    gun = mix(strike(r, "iron", 240, 0.7, 0.85, 0.7), strike(r, "steel", 760, 0.6, 0.9, 0.5) * 0.5, thud(0.35, 130, 48, 0.09) * 1.2, smack(r, 0.05, 400, 5000, 0.01))
    again = mix(strike(r, "iron", 262, 0.4, 0.7, 0.4), strike(r, "plate", 420, 0.25, 0.7, 0.3)) * 0.5
    return room(r, mix(cough, sag, at(gun, 1.08), at(again, 1.27), at(cloth(r, 0.25, 0.8), 0.95)), "deck")


@sound("bodies/beepis_loop", "loop", 1, True)
def packs(r):
    # Two small thrusters idling and the capacitor between beats.
    d = 6.6
    idle = fire(r, d, 0.35, None, 0.1) * 0.8 + gas(r, d, 1500, 0.8, None, 0.2) * 0.14
    return mix(idle, tone(np.full(n_of(d), 236.0)) * slow(r, d, 1.4, 0.05, 0.3))
