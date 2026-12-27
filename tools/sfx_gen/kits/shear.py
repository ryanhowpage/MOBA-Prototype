"""Shear: a welder with a plasma saw for an arm. Torn arcs, slag and hot steel."""
from build import sound
from studio import *


def saw(r, d, f=132, bite=0.8, amp=None):
    """The blade: a hard buzz that screams when it is pushed."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    return drive(plasma(r, d, f, 0.9 * bite, None, 14) + lp(tone(f * 0.5, shape="saw"), 500) * 0.35, 1.7) * line(d, *(amp or [(0, 0), (0.02, 1), (d * 0.7, 0.8), (d, 0)]))


def sparks(r, d, amp=None, rate=150):
    return scatter(r, d, rate, lambda q: bp(white(q, 0.018), q.uniform(1800, 4000), 11000) * decay(0.018, 0.0035, 0.0002) * 2.0, amp or [(0, 1), (d, 0)], 0.6)[:n_of(d)] * 0.6


def slag(r, d=0.6, amp=None):
    """Molten metal spitting on the deck."""
    return mix(sparks(r, d, amp, 90), gas(r, d, 3600, 0.7, amp or [(0, 1), (d, 0)], 0.8) * 0.4)


def cut(r, size=1.0):
    """Hot blade into plate."""
    return mix(strike(r, "plate", 340 / size, 0.4, 1.0, 0.35), thump(0.22, 170 / size, 58, 0.06), smack(r, 0.06, 700, 8000, 0.012))


@sound("attacks/shear", "attack", 3)
def attack(r):
    return room(r, mix(saw(r, 0.24, glide(0.24, 190, 120), 1.0) * 0.8, whoosh(r, 0.16, 400, 2600, 0.4, 1.3, 0.3) * 0.7, at(cut(r, 0.8), 0.04) * 0.8, at(sparks(r, 0.22), 0.045) * 0.8), "deck")


@sound("champions/shear_q")
def spin_cut(r):
    # Low crouch, blade out flat, one full turn.
    d = 0.42
    return room(r, mix(saw(r, d, line(d, (0, 120), (0.17, 235), (d, 110)), 1.0, [(0, 0.3), (0.15, 1), (d, 0)]) * 1.0, whoosh(r, d, 220, 1900, 0.4, 1.0, 0.5) * 1.1, at(sparks(r, 0.4), 0.1) * 0.9), "deck")


@sound("champions/shear_q_land", "land")
def spin_cut_land(r):
    return room(r, mix(cut(r, 1.0), saw(r, 0.25, glide(0.25, 260, 130), 1.0, [(0, 1), (0.25, 0)]) * 0.7, slag(r, 0.7) * 0.9), "deck")


@sound("champions/shear_w")
def finishing_cut(r):
    # Blade straight up, turned to white heat and held there.
    d = 0.8
    return room(r, mix(strike(r, "steel", 494, 0.7, 0.8, 0.6) * 0.5, saw(r, d, line(d, (0, 110), (0.35, 262), (d, 262)), 0.6, [(0, 0.2), (0.35, 1), (0.55, 0.5), (d, 0)]) * 0.9, at(ignite(r, 0.4, 0.8), 0.06) * 0.9, sweep_filter(white(r, d), glide(d, 800, 6500), 3.5) * line(d, (0, 0), (0.4, 0.7), (d, 0)) * 0.7), "deck")


@sound("champions/shear_w_stun", "soft")
def finishing_hit(r):
    return room(r, mix(cut(r, 1.25) * 1.1, strike(r, "iron", 175, 0.7, 0.8, 0.7) * 0.7, slag(r, 0.5) * 0.7), "deck")


@sound("champions/shear_e")
def torch_dash(r):
    # Low and flat, the blade dragging a line of sparks behind.
    d = 0.55
    return room(r, mix(ignite(r, 0.3, 0.8) * 0.8, saw(r, d, line(d, (0, 150), (0.1, 220), (d, 98)), 0.9, [(0, 0), (0.03, 1), (0.25, 0.8), (d, 0)]) * 0.8, whoosh(r, d, 260, 2300, 0.3, 1.0, 0.6), sparks(r, d, [(0, 0.3), (0.2, 1), (d, 0.2)], 220) * 0.8, gas(r, d, 3000, 0.8) * 0.3), "deck")


@sound("champions/shear_e_heal", "soft")
def torch_heal(r):
    return room(r, mix(ignite(r, 0.3, 0.6) * 0.7, swell(r, 0.5, [294, 440], None, 1300) * 0.7, sparks(r, 0.25) * 0.4), "tight")


@sound("champions/shear_r", "ult")
def molten_rush(r):
    # Let go: a wall of heat with a saw at the front of it.
    d = 1.3
    return room(r, mix(ignite(r, 0.8, 1.8) * 1.2, boom(r, 0.9, 120, 38, 0.2), saw(r, d, line(d, (0, 98), (0.2, 247), (0.9, 220), (d, 82)), 1.0, [(0, 0), (0.05, 1), (0.8, 0.8), (d, 0)]) * 0.9,
                       whoosh(r, 0.9, 160, 1100, 0.3, 0.8, 0.9), fire(r, d, 1.3, [(0, 0), (0.08, 1), (0.8, 0.8), (d, 0)]) * 0.9, sparks(r, d, [(0, 1), (d, 0.1)], 200) * 0.6), "hangar", 0.12)


@sound("champions/shear_r_impact", "hit", 2)
def molten_rush_hit(r):
    return room(r, mix(cut(r, 1.35) * 1.1, ignite(r, 0.4, 1.0) * 0.8, slag(r, 0.5) * 0.7), "deck")


@sound("champions/shear_r_trail", -17.0)
def seam(r):
    d = 2.2
    return room(r, mix(slag(r, d, [(0, 1), (0.6, 0.5), (d, 0)]), fire(r, d, 0.7, [(0, 0), (0.1, 1), (1.2, 0.6), (d, 0)]) * 1.0), "deck")


@sound("champions/shear_r_breach_surge", "soft")
def refund(r):
    return room(r, mix(saw(r, 0.5, glide(0.5, 110, 262), 0.5, [(0, 0.3), (0.35, 1), (0.5, 0)]) * 0.7, at(ignite(r, 0.4, 1.0), 0.1), at(strike(r, "steel", 587, 0.6, 0.6, 0.7), 0.3) * 0.5), "deck")


@sound("champions/shear_passive_molten_heal", -20.0)
def molten_heal(r):
    return room(r, mix(ignite(r, 0.2, 0.4), sparks(r, 0.25) * 0.5, tone(np.full(n_of(0.3), 440.0)) * decay(0.3, 0.09, 0.01) * 0.3), "tight")


@sound("champions/shear_fall", "land")
def fall(r):
    # The blade sputters out, Shear drops to the side at 0.97 s and the dead saw rocks once against the deck.
    d = 0.9
    return room(r, mix(saw(r, d, line(d, (0, 140), (d, 48)), 1.0, [(0, 1), (d, 0.2)]) * slow(r, d, 18, 0.0, 1.0) * 0.9, sparks(r, 0.95, [(0, 0.5), (0.4, 1), (0.95, 0)], 130) * 0.7,
                       at(mix(thump(0.35, 120, 46, 0.09) * 1.2, cloth(r, 0.3, 1.4)), 0.96), at(mix(strike(r, "steel", 349, 1.3, 0.9, 1.1), strike(r, "plate", 520, 0.3, 0.9, 0.3) * 0.6), 1.05) * 0.9, at(strike(r, "plate", 700, 0.2, 0.8, 0.2), 1.3) * 0.5, at(gas(r, 0.7, 2600, 0.7, [(0, 1), (0.7, 0)]), 1.07) * 0.25), "deck")
