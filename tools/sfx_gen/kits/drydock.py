"""Drydock: a repair rig that walked off its berth. Arc welds, hydraulics, crane cable and hull steel."""
from build import sound
from studio import *


def weld(r, d=0.3, power=1.0, amp=None):
    """An arc held on steel: mains hum torn into a crackle, and the spatter."""
    fry = np.abs(tone(100.0, d)) ** 0.5 * bp(white(r, d), 1500, 8500) * slow(r, d, 38, 0.15, 1.0) * 1.7
    hum = lp(tone(100.0, d, "square"), 900) * 0.35
    spat = scatter(r, d, 70, lambda q: bp(white(q, 0.012), 2200, 9000) * decay(0.012, 0.003, 0.0002) * 2.2, None, 0.5)[:n_of(d)]
    return (fry + hum + spat * 0.5) * line(d, *(amp or [(0, 1), (d * 0.6, 0.7), (d, 0)])) * power


def hydraulic(r, d=0.3, a=170, b=330):
    """A big ram moving under pressure."""
    pump = lp(tone(glide(d, a, b), shape="saw"), 1100) * slow(r, d, 30, 0.6, 1.0)
    return mix(pump * 0.45, gas(r, d, 1500, 0.8, None, 0.2) * 0.35) * bell(d, 0.45, 0.8)


def beam(r, f=140, ring=1.0):
    """A steel beam dropped into its seat."""
    return mix(strike(r, "iron", f, 1.1, 0.8, 0.55 * ring), strike(r, "plate", f * 2.3, 0.5, 0.8, 0.5) * 0.45, thump(0.3, 140, 50, 0.08), smack(r, 0.05, 600, 6000, 0.009) * 0.7)


def spool(r, d=0.4, rate=60, amp=None):
    """Crane cable running off its drum over the pawl."""
    return scatter(r, d, rate, lambda q: strike(q, "steel", q.uniform(1050, 1250), 0.05, 0.8, 0.05), amp, 0.3) * 0.5


@sound("attacks/drydock", "attack", 3)
def attack(r):
    # The welder jabs in and the arc strikes.
    return room(r, mix(hydraulic(r, 0.12, 210, 300) * 0.5, at(mix(strike(r, "plate", 185, 0.4, 0.7, 0.5), thump(0.26, 145, 52, 0.08), weld(r, 0.22, 1.1)), 0.035)), "deck")


@sound("champions/drydock_q")
def bolt_gun(r):
    # Both arms level, and a bolt as long as an arm leaves at 0.045 s.
    shot = mix(smack(r, 0.09, 300, 8000, 0.018) * 1.3, thump(0.35, 200, 52, 0.09) * 1.2, strike(r, "iron", 330, 0.4, 0.95, 0.35) * 0.7, gas(r, 0.4, 2200, 0.7, [(0, 1), (0.4, 0)]) * 0.5)
    casing = mix(strike(r, "bell", 1700, 0.4, 0.8, 0.10), at(strike(r, "bell", 1820, 0.3, 0.7, 0.08), 0.14) * 0.6)
    fly = tone(glide(0.4, 620, 310)) * slow(r, 0.4, 40, 0.3, 1.0) * line(0.4, (0, 0.3), (0.4, 0)) + whoosh(r, 0.4, 500, 1900, 0.15) * 0.5
    return room(r, mix(hydraulic(r, 0.05, 200, 280) * 0.4, at(shot, 0.03), at(fly, 0.05), at(casing, 0.36) * 0.35, at(hydraulic(r, 0.3, 280, 170), 0.18) * 0.35), "deck")


@sound("champions/drydock_q_impact", "hit", 2)
def bolt_hit(r):
    # The bolt stands in them, still hot.
    return room(r, mix(smack(r, 0.05, 800, 8000, 0.01), strike(r, "steel", 410, 0.7, 0.95, 0.4) * 0.8, strike(r, "plate", 260, 0.5, 0.9, 0.5) * 0.7, thump(0.28, 165, 55, 0.08), at(weld(r, 0.35, 0.8), 0.03)), "deck")


@sound("champions/drydock_w")
def scaffold_wall(r):
    # Arms heave up by 0.09 s; arcs run along the frame until it locks at 0.4 s.
    arcs = mix(*[at(weld(r, 0.13, 0.9, [(0, 1), (0.13, 0.1)]), 0.065 * i) * r.uniform(0.7, 1.0) for i in range(6)])
    poles = mix(*[at(strike(r, "steel", 290 * 1.12 ** i, 0.35, 0.8, 0.25), 0.05 + 0.062 * i) * (0.35 + 0.05 * i) for i in range(6)])
    up = mix(beam(r, 128), at(beam(r, 171), 0.045) * 0.7, at(rubble(r, 0.4, 600, None, "plate"), 0.02) * 0.4)
    return room(r, mix(hydraulic(r, 0.42, 120, 300), spool(r, 0.36, [(0, 40), (0.36, 80)]) * 0.5, arcs * 0.9, poles, at(up, 0.4) * 1.2), "deck", 0.2)


@sound("champions/drydock_e")
def tow_clamp(r):
    # The claw fires out on its cable at 0.03 s and the whole rig is dragged after it.
    shoot = mix(smack(r, 0.06, 400, 5000, 0.013), hydraulic(r, 0.16, 180, 460) * 0.9, thump(0.22, 170, 65, 0.06))
    drag = mix(groan(r, 0.38, glide(0.38, 60, 130), 0.5, [(0, 0.3), (0.3, 1), (0.38, 0)], (260, 610, 1300)) * 0.6, spool(r, 0.38, [(0, 90), (0.38, 45)]) * 0.9)
    skid = scatter(r, 0.36, 60, lambda q: strike(q, "plate", q.uniform(500, 1500), 0.06, 0.7, 0.2), [(0, 0.3), (0.36, 1)], 0.5) * 0.35
    return room(r, mix(shoot, at(drag, 0.05), at(skid, 0.05), whoosh(r, 0.42, 120, 620, 0.75, 0.9, 0.8) * 0.8), "deck")


@sound("champions/drydock_e_land", "land")
def tow_clamp_land(r):
    # Nine claws bite shut around everyone at once, then the lock drops.
    bite = mix(*[at(strike(r, "iron", 210 * r.uniform(0.85, 1.25), 0.5, 0.95, 0.35), 0.004 * i) * 0.4 for i in range(7)])
    lock = mix(strike(r, "plate", 340, 0.3, 0.8, 0.35), strike(r, "steel", 760, 0.3, 0.9, 0.1) * 0.6)
    return room(r, mix(bite, thump(0.5, 140, 42, 0.13) * 1.2, smack(r, 0.07, 700, 8000, 0.012), at(lock, 0.11) * 0.8, at(weld(r, 0.4, 0.7), 0.04), at(gas(r, 0.45, 1800, 0.8, [(0, 1), (0.45, 0)]), 0.13) * 0.35), "deck", 0.2)


@sound("champions/drydock_r", "ult")
def dry_dock(r):
    # Rears up, plants both arms at 0.15 s; eight arcs run round the ring until it stands at 0.5 s and hums.
    plant = mix(beam(r, 98), boom(r, 0.7, 110, 36, 0.18) * 0.9)
    arcs = mix(*[at(weld(r, 0.12, 1.0, [(0, 1), (0.12, 0.1)]), 0.0625 * i) * (0.55 + 0.05 * i) for i in range(8)])
    raise_ = hydraulic(r, 0.5, 90, 340) * line(0.5, (0, 0.3), (0.5, 1))
    stand = mix(beam(r, 82, 1.6) * 1.1, at(beam(r, 123, 1.4), 0.03) * 0.7, boom(r, 0.9, 100, 34, 0.24))
    # The yard's crane bell: the dock is open for repairs.
    call = mix(strike(r, "bell", 294, 1.6, 0.5, 0.45, 0.002), at(strike(r, "bell", 440, 1.4, 0.5, 0.4, 0.002), 0.16) * 0.7)
    fix = mix(*[at(weld(r, 0.22, 0.5), 0.75 + 0.33 * i) for i in range(4)])
    return room(r, mix(hydraulic(r, 0.12, 160, 300) * 0.5, at(plant, 0.13) * 0.8, at(arcs, 0.05) * 0.8, raise_ * 0.8, at(stand, 0.5), at(call, 0.56) * 0.55, fix), "hangar", 0.2)


@sound("champions/drydock_fall", "land")
def fall(r):
    # His death: both cable spools pop off (0.16 and 0.3 s) and drop, then the rig comes down at 1.12 s.
    drop = lambda f: mix(strike(r, "plate", f, 0.5, 0.7, 0.5), thump(0.2, 140, 60, 0.05), spool(r, 0.4, [(0, 60), (0.4, 8)]) * 0.7)
    down = mix(beam(r, 92, 1.2), boom(r, 0.8, 112, 38, 0.2), at(rubble(r, 0.7, 420, None, "plate"), 0.04) * 0.6)
    wind_ = lp(tone(glide(1.1, 210, 46), shape="saw"), 800) * line(1.1, (0, 0.5), (1.1, 0)) * 0.4
    return room(r, mix(wind_, at(smack(r, 0.05, 700, 5000, 0.01), 0.16) * 0.5, at(smack(r, 0.05, 700, 5000, 0.01), 0.3) * 0.5, at(drop(260), 0.72) * 0.45, at(drop(310), 0.86) * 0.4,
                       at(down, 1.12), at(weld(r, 0.25, 0.6), 1.36)), "deck", 0.2)
