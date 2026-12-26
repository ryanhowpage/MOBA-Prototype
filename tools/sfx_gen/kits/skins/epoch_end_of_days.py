"""End Of Days (Epoch): a pocket watch at dawn, one firm bell at noon, and
twelve slow strikes at midnight. Slots and timing are Epoch's own
(kits/epoch.py)."""
from build import sound
from studio import *
from kits.skins._burning import *
from kits.skins._clockwork import tick, whirr

ID = "skins/epoch_end_of_days"

DAWN, NOON, NIGHT = 1046.5, 392.0, 98.0


def small(r, f=DAWN, d=0.4):
    """The watch's own chime: a thin steel gong the size of a coin."""
    return mix(strike(r, "steel", f, d, 0.7, 0.35), strike(r, "bell", f, d, 0.5, 0.18) * 0.5)


def noon(r, f=NOON, d=0.9, hard=0.75):
    """A tower bell in full sun."""
    return mix(strike(r, "bell", f, d, hard, 0.8), strike(r, "bell", f * 2.0, d * 0.6, hard, 0.4) * 0.35, strike(r, "iron", f * 1.6, 0.1, 0.9, 0.1) * 0.35, thud(0.18, 190, 90, 0.04) * 0.6)


def night(r, f=NIGHT, d=1.4, hard=0.6):
    """The last bell: twice as big as the tower it hangs in."""
    return mix(strike(r, "bell", f * 2, d, hard, 0.9), strike(r, "bell", f * 3.01, d, hard * 0.8, 0.5) * 0.45, tone(np.full(n_of(d), f)) * decay(d, d * 0.3, 0.006) * 0.6, strike(r, "iron", 420, 0.1, 0.9, 0.12) * 0.3, thud(0.3, 130, 48, 0.08) * 0.8)


def hand(r, d=0.4):
    """A clock hand going by: a thin steel edge, in ticks."""
    return whoosh(r, d, 700, 3900, 0.2, 2.4, 0.15) * (0.65 + 0.35 * np.sign(np.sin(2 * np.pi * 18 * tt(d))))


@sound(ID + "_attack", "attack", 2)
def attack(r):
    f = r.uniform(0.97, 1.04)
    return fit(room(r, mix(tick(r, 2700 * f) * 1.1, at(hand(r, 0.16), 0.01) * 0.6, at(small(r, DAWN * f, 0.25), 0.014) * 0.5, thud(0.12, 230, 110, 0.03) * 0.8, at(tick(r, 2100 * f, 0.5), 0.1)), "tight"), 0.28)


@sound(ID + "_attack_2", "attack", 2)
def attack_noon(r):
    f = r.uniform(0.98, 1.03)
    return fit(room(r, mix(tick(r, 2200 * f), at(hand(r, 0.16), 0.01) * 0.6, at(noon(r, 523.3 * f, 0.32), 0.014) * 0.8, thud(0.15, 210, 90, 0.04) * 0.8), "tight"), 0.32)


@sound(ID + "_attack_3", "attack", 2)
def attack_night(r):
    f = r.uniform(0.98, 1.03)
    return fit(room(r, mix(tick(r, 1600 * f), at(hand(r, 0.2), 0.0) * 0.7, at(night(r, 131 * f, 0.38), 0.014) * 0.9, thud(0.22, 170, 58, 0.06)), "tight"), 0.38)


@sound(ID + "_q")
def second_hand(r):
    # The hand comes off the dial and is gone at 0.12 s, still ticking.
    return fit(room(r, mix(small(r, 1568, 0.4) * 0.6, tick(r, 2700), at(mix(hand(r, 0.42) * 1.2, noon(r, 784, 0.4) * 0.4, thud(0.14, 220, 100, 0.035)), 0.12), at(tick(r, 2700, 0.6), 0.28), at(tick(r, 2700, 0.35), 0.44)), "deck"), 0.68)


@sound(ID + "_q_impact", "hit", 2)
def second_hand_hit(r):
    return fit(room(r, mix(tick(r, 1900, 1.3), strike(r, "steel", 1175, 0.3, 0.95, 0.3) * 0.7, thud(0.17, 205, 84, 0.045)), "tight"), 0.32)


@sound(ID + "_w")
def wind_up(r):
    # The crown is wound for 0.6 s: small, quick clicks, tighter each turn.
    clicks = mix(*[at(tick(r, 2300 + 70 * i, 0.5 + 0.04 * i), 0.58 * (1 - (1 - i / 14) ** 1.25)) for i in range(14)])
    return fit(room(r, mix(clicks, whirr(r, 0.58, glide(0.58, 60, 150), [(0, 0.1), (0.55, 1), (0.58, 0)]) * 0.5, at(tick(r, 1500, 1.1), 0.58)), "deck"), 0.76)


@sound(ID + "_w_land", -13.0)
def wind_up_land(r):
    return fit(room(r, mix(thud(0.32, 165, 56, 0.09) * 1.1, noon(r, 523.3, 0.6) * 0.8, whirr(r, 0.5, glide(0.5, 170, 50), [(0, 1), (0.5, 0)]) * 0.5), "deck"), 0.7)


@sound(ID + "_e")
def leap_second(r):
    # Tick, a second that isn't there, and the tock from somewhere else.
    return fit(room(r, mix(tick(r, 2500, 1.3), at(mix(tick(r, 1900, 1.4), hand(r, 0.24) * 0.9, small(r, 1318.5, 0.5) * 0.6, thud(0.18, 185, 80, 0.045)), 0.15)), "deck"), 0.72)


def _dial(r, low):
    """One second of the dial turning over her head, its beats closing up."""
    d = 1.0
    beats = mix(*[at(tick(r, (2300 - 700 * low) * (1 if i % 2 else 0.8), 0.6 + 0.06 * i), t) for i, t in enumerate([0, 0.2, 0.37, 0.51, 0.63, 0.73, 0.81, 0.875, 0.93, 0.97])])
    turn = sweep_filter(pink(r, d), glide(d, 180, 900), 1.2) * line(d, (0, 0), (0.95, 1), (d, 0)) * 1.2
    return mix(beats, turn, whirr(r, d, glide(d, 45, 120), [(0, 0.2), (0.95, 1), (d, 0)]) * 0.4)


@sound(ID + "_r", "ult")
def high_noon(r):
    # The noon bell: one, and it does not ask twice.
    return fit(room(r, mix(_dial(r, 0), at(mix(noon(r, 262, 1.1, 0.9) * 1.4, noon(r, NOON, 0.9) * 0.6, burst(r, 0.6, 120, 44, 0.14) * 0.7), 1.0)), "deck", 0.14), 2.1)


@sound(ID + "_r_3", "ult")
def midnight(r):
    # Midnight: twelve strikes, a quarter of a second apart, each a little further off.
    # Each one damps the one before it, so that all twelve can be counted.
    def stroke(i):
        d = 0.42 if i < 11 else 1.0
        return ease_out(night(r, 131 * (1.0 if i % 2 == 0 else 0.944), d, 0.9) * decay(d, 0.13 if i < 11 else 0.4, 0.001), 0.4)
    bells = mix(*[at(stroke(i), 1.0 + 0.25 * i) * (1.2 if i == 0 else 1.0 - 0.03 * i) for i in range(12)])
    return fit(room(r, mix(_dial(r, 1), bells, at(drop(0.8, 110, 32, 0.24), 1.0) * 0.6), "cave", 0.12), 4.35, 0.12)


@sound(ID + "_r_strike", "land")
def midnight_strike(r):
    return fit(room(r, mix(night(r, 131, 1.0, 0.85) * 1.2, burst(r, 0.7, 115, 40, 0.18) * 0.8, tick(r, 1500, 1.0)), "cave", 0.14), 1.2)


CHIMES = [523.3, 659.3, 784.0, 1046.5]


def strike_hour(n):
    @sound(ID + "_passive_strike_%d" % n, "hit")
    def hour(r):  # one chime a mark, and the hour itself under the last one
        c = mix(*[at(small(r, CHIMES[i], 0.4), 0.075 * i) * 0.7 for i in range(n)])
        return fit(room(r, mix(c, thud(0.2, 180, 66, 0.05), at(noon(r, 349.2 - 29 * n, 0.45, 0.8), 0.075 * (n - 1)) * (0.4 + 0.14 * n)), "tight"), 0.42 + 0.05 * n)


for _n in range(1, 5):
    strike_hour(_n)


@sound(ID + "_passive_clock", -20.0)
def clock_set(r):
    return fit(room(r, mix(tick(r, 2700), at(small(r, 1568, 0.2), 0.03) * 0.5), "tight"), 0.24)


@sound(ID + "_fall", "land")
def fall(r):
    # Three clocks stop at three times, she with them at 0.27 s. Half a second of nothing; she is
    # on her face at 1.1 s, and at 1.48 s one tick comes late.
    a = mix(*[at(tick(r, 2700, 0.8), t) for t in (0, 0.13, 0.26)])
    b = mix(*[at(tick(r, 2050, 0.8), t) for t in (0.06, 0.24, 0.42)])
    c = mix(*[at(tick(r, 1500, 0.9), t) for t in (0.0, 0.27)])
    body = mix(thud(0.4, 115, 44, 0.1) * 1.2, night(r, 87.3, 0.36, 0.5) * 0.7, strike(r, "plate", 300, 0.3, 0.8, 0.4) * 0.6, cloth(r, 0.25, 0.8))
    return fit(room(r, mix(a, b, c, at(cloth(r, 0.4, 0.6), 0.62) * 0.4, at(body, 1.08), at(tick(r, 2400, 1.1), 1.48)), "deck"), 1.8, 0.1)
