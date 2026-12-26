"""Summit: a steel ice axe, karabiners on a climbing rope, loose rock and snow."""
from build import sound
from studio import *

AXE = 1046.5  # the axe head's own note: it rings whenever the pick bites


def pick(r, d=0.7, ring=0.5):
    """The pick biting: a hard steel note over cracked rock."""
    return mix(strike(r, "steel", AXE, d, 0.95, 0.35 * ring) * 0.75, strike(r, "stone", 330, 0.25, 0.9, 1.6) * 0.9, smack(r, 0.05, 1200, 9000, 0.007) * 0.8)


def clink(r, f=2300):
    """Karabiners knocking together on the harness."""
    return mix(strike(r, "steel", f, 0.22, 0.8, 0.16), at(strike(r, "steel", f * 1.27, 0.2, 0.7, 0.13), 0.035) * 0.7)


def snow(r, d, amp=None):
    """Packed snow giving way: dry, squeaky grains."""
    x = scatter(r, d, 320, lambda q: bp(white(q, 0.014), 1100, 5200) * decay(0.014, 0.004, 0.0006) * 2.0, amp, 0.5)[:n_of(d)]
    return x * 0.5 + bp(pink(r, d), 300, 1400) * 0.7 * (line(d, *amp) if amp else 1.0)


def rockfall(r, d, big=1.0, amp=None, rate=None):
    """Boulders, not grit: each one a thud with a stone's knock."""
    def rock(q):
        s = q.uniform(0.6, 1.5) / big
        return mix(strike(q, "stone", 230 * s, 0.2, 0.7, 2.0), thud(0.18, 150 * s, 62 * s, 0.045) * 0.9)
    return scatter(r, d, rate or [(0, 24), (d, 6)], rock, amp or [(0, 1), (d, 0.25)], 0.6) * 0.7


@sound("attacks/summit", "attack", 3)
def attack(r):
    swing = whoosh(r, 0.15, 380, 1700, 0.8, 1.4, 0.35) * 0.7
    return room(r, mix(swing, at(mix(pick(r, 0.4, 0.6), thud(0.22, 165, 60, 0.06) * 0.9), 0.035), at(clink(r, 2500), 0.09) * 0.16), "tight", 0.18)


@sound("champions/summit_q")
def rockfall_throw(r):
    # Hand to the pouch, charge lobbed at 0.1 s; the fuse burns until the face lets go (0.5 s).
    d = 0.52
    grab = mix(cloth(r, 0.12, 0.6), clink(r, 2100) * 0.5)
    toss = whoosh(r, 0.24, 260, 1000, 0.4, 1.2) * 0.8
    fuse = sweep_filter(white(r, d), slow(r, d, 14, 3200, 6200), 1.2) * line(d, (0, 0), (0.12, 0.7), (0.45, 1), (d, 0)) * slow(r, d, 30, 0.4, 1.0) * 0.8
    creak = groan(r, 0.4, glide(0.4, 34, 62), 0.8, [(0, 0), (0.33, 1), (0.4, 0.4)], (260, 610, 1300)) * 0.75
    pebbles = rubble(r, 0.36, 900, [(0, 6), (0.36, 60)])
    return room(r, mix(grab, at(toss, 0.06), fuse, at(creak, 0.12), at(pebbles, 0.14) * 0.6), "deck", 0.2)


@sound("champions/summit_q_land", "land")
def rockfall_land(r):
    blast = mix(smack(r, 0.08, 350, 6000, 0.014), burst(r, 0.8, 120, 40, 0.17) * 0.9)
    fall = rockfall(r, 0.85, 1.0, None, [(0, 48), (0.3, 24), (0.85, 5)])
    return room(r, mix(blast, at(fall, 0.02) * 1.3, at(rubble(r, 0.9, 520), 0.05) * 0.8, at(snow(r, 0.6, [(0, 1), (0.6, 0)]), 0.08) * 0.5), "cave", 0.24)


@sound("champions/summit_w")
def axe_drop(r):
    # Both hands haul the axe overhead; it bites at 0.25 s.
    up = mix(whoosh(r, 0.2, 200, 700, 0.6, 1.2) * 0.55, cloth(r, 0.18, 0.7) * 0.5, clink(r, 1900) * 0.35)
    down = whoosh(r, 0.12, 500, 2400, 0.85, 1.4, 0.4)
    bite = mix(pick(r, 1.1, 1.3), strike(r, "iron", 262, 0.6, 0.9, 0.4) * 0.5, thud(0.4, 150, 46, 0.11) * 1.2)
    split = mix(*[at(strike(r, "stone", 520 * 0.86 ** i, 0.16, 0.9, 1.3), 0.03 * i) * (0.8 - 0.08 * i) for i in range(7)])
    return room(r, mix(up, at(down, 0.15), at(bite, 0.25), at(split, 0.28) * 0.8, at(rubble(r, 0.5, 600), 0.29) * 0.6), "deck", 0.2)


@sound("champions/summit_e")
def bound(r):
    # Crouch 0.08 s, 0.4 s in the air with the rope running, crampons first at 0.48 s.
    push = mix(thud(0.2, 170, 75, 0.05) * 0.8, snow(r, 0.12, [(0, 1), (0.12, 0)]) * 0.8)
    air = whoosh(r, 0.42, 280, 1250, 0.7, 1.0, 0.6) * 0.75
    rope = scatter(r, 0.38, [(0, 50), (0.38, 110)], lambda q: strike(q, "wood", q.uniform(700, 1100), 0.03, 0.6, 0.5), [(0, 0.4), (0.38, 1)], 0.3) * 0.3
    spikes = mix(*[at(strike(r, "steel", 1500 * r.uniform(0.8, 1.3), 0.2, 0.95, 0.12), 0.012 * i) * 0.45 for i in range(4)])
    land = mix(thud(0.35, 145, 50, 0.1) * 1.2, spikes, strike(r, "stone", 240, 0.2, 0.8, 1.6) * 0.7)
    skid = mix(snow(r, 0.34, [(0, 1), (0.34, 0)]), sweep_filter(white(r, 0.3), glide(0.3, 3400, 1300), 2.0) * line(0.3, (0, 0.6), (0.3, 0)))
    return room(r, mix(push, at(air, 0.07), at(rope, 0.09), at(land, 0.48), at(skid, 0.49) * 0.8, at(clink(r), 0.53) * 0.4), "deck")


@sound("champions/summit_e_stun", "hit", 2)
def bound_hit(r):
    return room(r, mix(thud(0.3, 175, 56, 0.08) * 1.1, strike(r, "plate", 260, 0.4, 0.8, 0.5) * 0.7, strike(r, "steel", AXE, 0.5, 0.9, 0.2) * 0.45, smack(r, 0.05, 500, 6000, 0.01)), "deck")


@sound("champions/summit_r", "ult")
def peak_drop(r):
    # The grapple fires straight up, the line snaps taut at 0.1 s and he is gone by 0.3 s.
    gun = mix(smack(r, 0.06, 500, 8000, 0.012) * 1.1, thud(0.25, 190, 62, 0.07), gas(r, 0.3, 2300, 0.8, [(0, 1), (0.3, 0)]) * 0.6)
    d = 0.7
    reel = scatter(r, d, [(0, 60), (0.25, 130), (d, 150)], lambda q: strike(q, "steel", 1700 * q.uniform(0.95, 1.05), 0.03, 0.8, 0.05), [(0, 0.6), (0.2, 1), (d, 0)], 0.25) * 0.35
    taut = mix(strike(r, "steel", 294, 0.9, 0.9, 0.7), clink(r, 2000) * 0.6)
    up = whoosh(r, 0.75, 320, 2100, 0.35, 1.3, 0.6) * 1.1
    ring = strike(r, "steel", AXE, 1.2, 0.5, 0.7) * 0.4
    wind = sweep_filter(pink(r, 1.2), line(1.2, (0, 900), (1.2, 380)), 2.6) * line(1.2, (0, 0), (0.2, 0.9), (1.2, 0)) * 1.1
    return room(r, mix(gun, at(reel, 0.03), at(taut, 0.1) * 0.8, at(up, 0.1), at(ring, 0.14), at(wind, 0.4)), "hangar", 0.18)


@sound("champions/summit_r_land", "ult_land")
def peak_drop_land(r):
    # The game starts this 0.75 s early, as the warning circle shows: he falls, then lands at 0.75 s.
    d = 0.76
    f = glide(d, 1500, 520, 1.6)
    whistle = (tone(f * slow(r, d, 9, 0.985, 1.015)) * 0.35 + sweep_filter(white(r, d), f * 1.5, 5.0) * 1.3) * line(d, (0, 0.3), (0.04, 0.45), (0.7, 1), (d, 0.4))
    rush = sweep_filter(pink(r, d), glide(d, 300, 1300), 0.9) * line(d, (0, 0.05), (0.7, 1.1), (d, 0.3)) * 1.4
    hit = mix(burst(r, 1.4, 125, 31, 0.32) * 1.3, pick(r, 1.3, 1.6), strike(r, "iron", 175, 0.9, 0.9, 0.7) * 0.6, smack(r, 0.1, 250, 6500, 0.018))
    slide = mix(rockfall(r, 1.2, 1.3), rubble(r, 1.3, 430) * 0.8, snow(r, 1.2, [(0, 1), (0.4, 0.6), (1.2, 0)]) * 0.6)
    return room(r, mix(whistle * 0.55, rush * 0.7, at(hit, 0.75), at(slide, 0.78)), "hangar", 0.2)


@sound("champions/summit_passive", "soft")
def second_wind(r):
    # Buckles let go, the outer pack drops and thumps down; one long breath.
    let_go = mix(clink(r, 1800), at(clink(r, 2200), 0.07) * 0.8, cloth(r, 0.2, 0.9) * 0.7)
    pack = mix(thud(0.25, 130, 58, 0.07), cloth(r, 0.2, 1.0) * 0.8, strike(r, "plate", 340, 0.2, 0.5, 0.25) * 0.35)
    breath = sweep_filter(white(r, 0.9), line(0.9, (0, 700), (0.35, 1600), (0.45, 1300), (0.9, 500)), 1.3) * line(0.9, (0, 0), (0.3, 0.9), (0.42, 0.2), (0.52, 1), (0.9, 0)) * 1.2
    return room(r, mix(let_go * 0.8, at(pack, 0.3), at(breath, 0.3) * 0.8, at(strike(r, "steel", AXE, 0.8, 0.3, 0.5), 0.36) * 0.35), "deck")


@sound("champions/summit_fall", "land")
def fall(r):
    # The axe hits the deck at 0.42 s and bounces, knees at 0.6 s, the pack and chest at 1.3 s.
    axe = mix(strike(r, "steel", AXE, 1.0, 0.9, 0.7), strike(r, "plate", 300, 0.4, 0.8, 0.4) * 0.5)
    knees = mix(thud(0.25, 135, 60, 0.06), cloth(r, 0.2, 0.9) * 0.6, clink(r) * 0.4)
    body = mix(thud(0.4, 115, 46, 0.11) * 1.3, strike(r, "plate", 210, 0.4, 0.5, 0.4) * 0.5, cloth(r, 0.3, 1.0), at(clink(r, 1700), 0.04) * 0.6)
    return room(r, mix(at(cloth(r, 0.35, 0.9), 0.08) * 0.35, at(axe, 0.42) * 0.55, at(strike(r, "steel", AXE * 1.02, 0.6, 0.7, 0.5), 0.6) * 0.3, at(knees, 0.6) * 0.55, at(body, 1.3), at(chain(r, 0.3, [(0, 30), (0.3, 5)], 2300), 1.34) * 0.35), "deck")
