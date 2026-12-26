"""What the Falling And Burning skins share: hot air, burnt plate, big low drops
and a way to keep a sound inside its time."""
from studio import *


def fit(x, d, fade=0.3):
    """`x`, over by `d` seconds, its last `fade` share eased to nothing. A skin's
    whole set has to stay small, because every player downloads it."""
    x = x[:n_of(d)]
    return ease_out(np.concatenate([x, np.zeros(n_of(d) - len(x))]), fade)


def roar(r, d, f0=500, f1=1800, amp=None, shake=26):
    """Air torn apart by something falling: a deep, fluttering roar whose color
    goes from f0 to f1."""
    f = glide(d, f0, f1) * slow(r, d, shake, 0.7, 1.35)
    x = sweep_filter(pink(r, d), f, 1.1) * 2.0 + bp(pink(r, d), 80, 320) * slow(r, d, shake * 0.6, 0.3, 1.2) * 1.6
    x = x + hp(white(r, d), 3500) * slow(r, d, shake * 1.5, 0.0, 1.0) ** 2 * 0.5
    return drive(x * 0.8, 1.4) * (line(d, *amp) if amp else bell(d, 0.5, 1.2))


def embers(r, d, rate=60, amp=None):
    """Sparks thrown off hot metal: tiny dry cracks."""
    return scatter(r, d, [(0, rate), (d, rate * 0.12)], lambda q: bp(white(q, 0.012), 1500, 8000) * decay(0.012, q.uniform(0.001, 0.003), 0.0002) * 3.0, amp or [(0, 1), (d, 0.4)], 0.4) * 0.6


def plate(r, f=300, k=1.0):
    """Thick burnt plate, struck: it clanks and dies at once."""
    return mix(strike(r, "plate", f, 0.24, 0.9, 0.35), strike(r, "iron", f * 0.62, 0.26, 0.8, 0.3) * 0.7, smack(r, 0.05, 700, 7000, 0.008) * 0.8) * k


def drop(d=0.9, f0=150, f1=30, tau=0.35, fall=0.16):
    """A deep note that falls away under your feet."""
    f = f1 + (f0 - f1) * np.exp(-tt(d) / fall)
    return ease_out(drive(tone(f) + 0.35 * tone(f * 2.01), 1.7) * decay(d, tau, 0.004))
