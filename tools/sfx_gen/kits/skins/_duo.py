"""What Gemini's two theater skins share: plucked keys for Comedy And Tragedy
and two pure tones for Binary Star. Helpers only: it makes no files."""
from studio import *


def key(r, f, d=0.8, bright=1.0):
    """One harpsichord string: a quill lets go of it, all edge and no swell."""
    t = tt(d)
    x = np.zeros(n_of(d))
    for k in range(1, 17):
        if f * k > 9000:
            break
        # The quill plucks near the end of the string, so few partials are missing.
        x += np.sin(2 * math.pi * f * k * (1 + 0.00012 * k * k) * t + k) * abs(math.sin(math.pi * k * 0.13)) / k ** (0.75 / bright) * np.exp(-t / (d * 0.34 / (1 + 0.16 * k)))
    x *= np.minimum(1, t / 0.0012)
    jack = mix(smack(r, 0.012, 1800, 7000, 0.002) * 0.35, strike(r, "wood", 900, 0.03, 0.9, 0.4) * 0.15)
    return ease_out(mix(x * 0.42, jack))


def chord(r, notes, d=0.8, spread=0.012, bright=1.0):
    """Rolled from the bottom up."""
    return mix(*[at(key(r, f, d, bright), spread * i) for i, f in enumerate(notes)]) / len(notes) ** 0.5


def pair(d, f, beat=5.0, amp=None, lean=0.0):
    """Two stars' notes almost on top of each other: they swell and cancel
    `beat` times a second. `lean` bends the second one toward the first."""
    n = n_of(d)
    away = f + beat * line(d, (0, 1.0), (d, 1.0 - lean))
    x = tone(np.full(n, f)) + tone(away)
    return x * 0.5 * (line(d, *amp) if amp else bell(d, 0.25, 1.2))
