"""Compose and render the game's OLD 8-bit music into audio/music/*_chip.ogg.

The game plays the orchestral tracks from orchestra.py now; these are kept as history.

Run from anywhere:  python3 tools/music_gen/tracks.py <repo root> [name ...]
Needs numpy and ffmpeg (for the .ogg encode). Every track is an original
composition written out below; menu, champ_select and match loop seamlessly,
victory and defeat are short stingers. The _chip names keep a rebuild from
overwriting the music the game plays.

Channels: lead and harmony are pulse waves, bass is the stepped triangle,
drums are LFSR noise plus a pitched triangle kick. Edit a melody string
and run again to change a track.
"""
import os
import subprocess
import sys
import tempfile
import wave
import numpy as np
from chip import SR, parse, render_tone, render_drums, stereo

# ------------------------------------------------------------------ helpers

CHORDS = {
    "Am": ["A", "C", "E"], "F": ["F", "A", "C"], "C": ["C", "E", "G"], "G": ["G", "B", "D"],
    "E": ["E", "G#", "B"], "Dm": ["D", "F", "A"], "Bb": ["Bb", "D", "F"], "A": ["A", "C#", "E"],
    "Gm": ["G", "Bb", "D"], "Em": ["E", "G", "B"], "D": ["D", "F#", "A"], "B": ["B", "D#", "F#"],
}
ORDER = ["C", "C#", "Db", "D", "D#", "Eb", "E", "F", "F#", "Gb", "G", "G#", "Ab", "A", "A#", "Bb", "B"]
PC = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def voiced(chord, octave):
    """Chord tones rising from the root at `octave` -> ['A3', 'C4', 'E4']."""
    out = []
    o = octave
    prev = -1
    for n in CHORDS[chord]:
        if PC[n] <= prev:
            o += 1
        prev = PC[n]
        out.append(f"{n}{o}")
    return out


def up(note, octs=1):
    i = 1 if len(note) > 1 and note[1] in "#b" else 0
    return note[: i + 1] + str(int(note[i + 1:]) + octs)


def m(*bars):
    """Melody bars on an 8th-note grid -> 16th-step bars."""
    out = []
    for b in bars:
        toks = []
        for t in b.split():
            toks += [t, "-" if t != "." else "."]
        out.append(" ".join(toks))
    return out


def arp16(chords, octave=4, shape=(0, 1, 2, 3, 2, 1, 0, 1)):
    """16th-note arpeggio, one bar per chord."""
    bars = []
    for c in chords:
        v = voiced(c, octave)
        pool = v + [up(v[0])]
        bars.append(" ".join(pool[shape[i % len(shape)]] for i in range(16)))
    return bars


def arp8(chords, octave=4, shape=(0, 1, 2, 1)):
    bars = []
    for c in chords:
        v = voiced(c, octave)
        pool = v + [up(v[0])]
        bars.append(" ".join(f"{pool[shape[i % len(shape)]]} -" for i in range(8)))
    return bars


def held(chords, octave=4):
    """The classic fast-arpeggio chord held for a whole bar."""
    return [("+".join(voiced(c, octave)) + " -" * 15) for c in chords]


def bass(chords, style, octave=2):
    bars = []
    for c in chords:
        r = voiced(c, octave)[0]
        fifth = voiced(c, octave)[2]
        if style == "half":
            bars.append(f"{r}" + " -" * 7 + f" {r}" + " -" * 5 + f" {fifth} -")
        elif style == "octave":
            bars.append(" ".join(f"{r if i % 2 == 0 else up(r)} -" for i in range(8)))
        elif style == "drive":
            bars.append(" ".join(f"{r} {'-' if i % 4 != 3 else '.'}" for i in range(8)))
        elif style == "gallop":
            bars.append(" ".join([f"{r} - {r} {r}", f"{up(r)} - {r} {r}", f"{r} - {r} {r}", f"{fifth} - {r} -"]))
        elif style == "whole":
            bars.append(f"{r}" + " -" * 15)
    return bars


def drums(pattern, n):
    return [pattern] * n


def rest(n):
    return [" ".join(["."] * 16)] * n


def render(bpm, parts, steps_per_beat=4):
    """parts: list of (kind, bars, opts) -> stereo array (n, 2)."""
    step_len = SR * 60.0 / bpm / steps_per_beat
    chans = []
    for kind, bars, o in parts:
        pan = o.pop("pan", 0.0)
        if kind == "drums":
            sig = render_drums(bars, step_len, o.get("vol", 0.3))
        else:
            ev, total = parse(bars)
            sig = render_tone(ev, total, step_len, kind, **o)
        chans.append((sig, pan))
    return stereo(chans)


def write_ogg(path, x, loop=True):
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmpname = tmp.name
    with wave.open(tmpname, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(data.tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmpname, "-c:a", "libvorbis", "-q:a", "5", path], check=True)
    os.unlink(tmpname)


# ------------------------------------------------------------------ tracks
# Each returns (stereo array, loops?).

def menu():
    """'Relay Drift': A minor, 96 BPM. Calm and wide, a ship idling in the dark."""
    A = ["Am", "F", "C", "G", "Am", "F", "G", "E"]
    B = ["F", "G", "Am", "Am", "F", "G", "E", "E"]
    lead_a = m("A4 . C5 . E5 - - D5", "C5 - - - A4 - - -", "G4 . C5 . E5 - G5 -", "F5 - E5 - D5 - - -",
               "E5 - - A5 G5 - E5 -", "F5 - E5 - C5 - A4 -", "B4 - D5 - G5 - F5 -", "E5 - - - G#4 - B4 -")
    lead_b = m("A5 - - - G5 - F5 -", "G5 - - - F5 - D5 -", "E5 - - - C5 - E5 -", "A5 - - - - - . .",
               "A5 - G5 - F5 - C5 -", "D5 - E5 - F5 - G5 -", "G#5 - - - E5 - B4 -", "E5 - - - - - . .")
    form = A + B + A + B
    lead = rest(8) + lead_b + lead_a + lead_b
    echo = rest(8) + rest(8) + [" ".join(["."] * 2 + b.split()[:-2]) for b in lead_a] + [" ".join(["."] * 2 + b.split()[:-2]) for b in lead_b]
    parts = [
        ("pulse", arp8(form, 4, (0, 1, 2, 3, 2, 1, 2, 1)), dict(vol=0.14, duty=0.25, gate=0.8, decay=0.12, sustain=0.35, pan=-0.45)),
        ("pulse", lead, dict(vol=0.2, duty=0.5, gate=0.95, decay=0.4, sustain=0.55, vibrato=0.006)),
        ("pulse", echo, dict(vol=0.07, duty=0.125, gate=0.9, decay=0.3, sustain=0.4, pan=0.5)),
        ("tri", bass(form, "half", 2), dict(vol=0.42, gate=0.95, decay=0.5, sustain=0.9)),
        ("drums", rest(8) + drums("k . h . . . h . s . h . . . h k", 8) + drums("k . h . . . h . s . h . . . h .", 8) + drums("k . h . . . h . s . h . k . h o", 8), dict(vol=0.26, pan=0.1)),
    ]
    return render(96, parts), True


def champ_select():
    """'Clone Bay': D minor, 124 BPM. Driving and expectant, the print vats warming up."""
    A = ["Dm", "Bb", "C", "A", "Dm", "Bb", "C", "A"]
    B = ["Gm", "Bb", "F", "A", "Gm", "Bb", "C", "A"]
    lead_a = m("D5 - F5 - A5 - G5 F5", "D5 - - - Bb4 - C5 D5", "E5 - G5 - C6 - Bb5 A5", "A5 - - - E5 - C#5 E5",
               "D5 - F5 - A5 - G5 F5", "D5 - - - Bb4 - C5 D5", "E5 - G5 - C6 - Bb5 A5", "A5 - G5 - F5 - E5 -")
    lead_b = m("G5 - - Bb5 A5 - G5 -", "F5 - - - D5 - F5 -", "A5 - - C6 Bb5 - A5 -", "E5 - - - C#5 - E5 -",
               "D6 - - - C6 - Bb5 -", "A5 - Bb5 - A5 - F5 -", "G5 - - - E5 - C5 -", "C#5 - E5 - A5 - - -")
    form = A + A + B + B
    lead = rest(8) + lead_a + lead_b + lead_b
    harm = rest(24) + [" ".join(t if t in "-." else _third_below(t) for t in b.split()) for b in lead_b]
    parts = [
        ("pulse", arp16(form, 4), dict(vol=0.11, duty=0.25, gate=0.7, decay=0.06, sustain=0.3, pan=-0.45)),
        ("pulse", lead, dict(vol=0.2, duty=0.5, gate=0.92, decay=0.25, sustain=0.6, vibrato=0.005)),
        ("pulse", harm, dict(vol=0.1, duty=0.25, gate=0.9, decay=0.25, sustain=0.5, pan=0.5)),
        ("tri", bass(form, "octave", 2), dict(vol=0.42, gate=0.85, decay=0.2, sustain=0.8)),
        ("drums", drums("k . h . s . h k . k h . s . h .", 7) + ["k . h . s . h k s . s . s s s s"]
         + drums("k . h . s . h k . k h . s . h o", 15) + ["k . s . s . s . s s s s s s s s"]
         + drums("kc . h . s . h k . k h . s . h o", 1) + drums("k . h . s . h k . k h . s . h o", 7), dict(vol=0.3, pan=0.1)),
    ]
    return render(124, parts), True


def _third_below(note):
    """A diatonic third under a melody note (for harmony lines)."""
    steps = {"C": "A", "D": "Bb", "E": "C", "F": "D", "G": "E", "A": "F", "B": "G"}
    name = note[0]
    acc = note[1] if len(note) > 2 and note[1] in "#b" else ""
    octv = int(note[1 + len(acc):])
    low = steps[name]
    if PC[low] > PC[name + acc]:
        octv -= 1
    return f"{low}{octv}"


def match():
    """'Corridor Run': E minor, 138 BPM. Heroic but roomy, so sound effects stay clear."""
    A = ["Em", "C", "D", "B", "Em", "C", "D", "B"]
    C = ["Am", "C", "G", "D", "Am", "C", "B", "B"]
    D = ["Em", "Em", "C", "C", "Am", "Am", "B", "B"]
    lead_b = m("E5 - - B4 E5 - F#5 G5", "E5 - - - C5 - D5 E5", "F#5 - - D5 F#5 - A5 G5", "F#5 - - - D#5 - B4 -",
               "E5 - - B4 E5 - G5 B5", "A5 - G5 - E5 - G5 -", "F#5 - E5 - D5 - F#5 -", "B5 - - - - - . .")
    lead_c = m("C6 - - - B5 - A5 -", "G5 - - - E5 - G5 -", "B5 - - - A5 - G5 -", "F#5 - - - D5 - F#5 -",
               "A5 - C6 - B5 - A5 -", "G5 - A5 - G5 - E5 -", "D#5 - F#5 - B5 - - -", "A5 - - - F#5 - D#5 -")
    counter = m("B4 - - - G4 - - -", "G4 - - - E4 - - -", "A4 - - - F#4 - - -", "B4 - - - F#4 - - -",
                "B4 - - - G4 - - -", "C5 - - - G4 - - -", "A4 - - - F#4 - - -", "D#5 - - - - - . .")
    form = A + A + C + A + D
    lead = rest(8) + lead_b + lead_c + lead_b + rest(8)
    harm = rest(24) + counter + rest(8)
    groove = "k . h . s . h k . . h k s . h ."
    fill = "k . h . s . h k s . s s s s s s"
    parts = [
        ("pulse", arp16(A + A, 4) + arp16(C, 4, (0, 2, 1, 3, 1, 2, 0, 2)) + arp16(A, 4) + arp8(D, 4), dict(vol=0.1, duty=0.125, gate=0.65, decay=0.05, sustain=0.3, pan=-0.45)),
        ("pulse", lead, dict(vol=0.17, duty=0.5, gate=0.9, decay=0.25, sustain=0.55, vibrato=0.005)),
        ("pulse", harm, dict(vol=0.09, duty=0.25, gate=0.95, decay=0.3, sustain=0.5, pan=0.5)),
        ("tri", bass(A + A, "gallop", 2) + bass(C, "octave", 2) + bass(A, "gallop", 2) + bass(D, "whole", 2), dict(vol=0.42, gate=0.85, decay=0.18, sustain=0.8)),
        ("drums", drums(groove, 7) + [fill] + drums(groove, 7) + [fill] + drums("k . h . s . h . k . h . s . h o", 7) + [fill]
         + ["kc . h . s . h k . . h k s . h ."] + drums(groove, 6) + [fill]
         + drums("k . . . . . . . k . . . . . . .", 4) + drums("k . h . . . h . k . h . . . h .", 3) + ["k . s . s s s s s s s s s s s s"], dict(vol=0.28, pan=0.1)),
    ]
    return render(138, parts), True


def victory():
    """Short fanfare, C major."""
    lead = ["G4 - C5 - E5 - G5 - - - E5 - G5 - - -", "C6 - - - - - - - - - - - - - . ."]
    harm = ["E4 - G4 - C5 - E5 - - - C5 - E5 - - -", "G5 - - - - - - - - - - - - - . ."]
    parts = [
        ("pulse", lead, dict(vol=0.25, duty=0.5, gate=1.0, decay=0.4, sustain=0.6, vibrato=0.008)),
        ("pulse", harm, dict(vol=0.13, duty=0.25, gate=1.0, decay=0.4, sustain=0.5, pan=0.4)),
        ("pulse", ["C4+E4+G4" + " -" * 15, "C5+E5+G5" + " -" * 13 + " . ."], dict(vol=0.08, duty=0.125, gate=1.0, decay=0.5, sustain=0.4, pan=-0.4)),
        ("tri", ["C3 - - - G2 - - - C3 - - - G2 - - -", "C3 - - - - - - - - - - - - - . ."], dict(vol=0.42, gate=1.0, decay=0.6, sustain=0.9)),
        ("drums", ["k . h . s . h . k . h . s . s s", "kc . . . . . . . . . . . . . . ."], dict(vol=0.3)),
    ]
    return render(132, parts), False


def defeat():
    """Short falling phrase, A minor."""
    lead = ["E5 - - - D5 - - - C5 - - - B4 - - -", "A4 - - - - - - - - - - - - - . ."]
    parts = [
        ("pulse", lead, dict(vol=0.22, duty=0.5, gate=1.0, decay=0.6, sustain=0.6, vibrato=0.01)),
        ("pulse", ["A3+C4+E4" + " -" * 7 + " G3+B3+D4" + " -" * 7, "F3+A3+C4" + " -" * 7 + " E3+G#3+B3" + " -" * 5 + " . ."], dict(vol=0.08, duty=0.25, gate=1.0, decay=0.6, sustain=0.4, pan=-0.4)),
        ("tri", ["A2 - - - - - - - G2 - - - - - - -", "F2 - - - - - - - E2 - - - - - . ."], dict(vol=0.42, gate=1.0, decay=0.8, sustain=0.9)),
    ]
    return render(84, parts), False


TRACKS = {"menu_chip": menu, "champ_select_chip": champ_select, "match_chip": match, "victory_chip": victory, "defeat_chip": defeat}


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "music")
    os.makedirs(out, exist_ok=True)
    for name, fn in TRACKS.items():
        if only and name not in only:
            continue
        x, loops = fn()
        if not loops:
            # Let the last notes ring out instead of cutting at the bar line.
            x = np.concatenate([x, np.zeros((int(SR * 0.6), 2))])
            fade = int(SR * 0.6)
            x[-fade:] *= np.linspace(1, 0, fade)[:, None]
        write_ogg(os.path.join(out, name + ".ogg"), x)
        print(f"wrote {name}: {len(x) / SR:.1f} s{' (loops)' if loops else ''}")


if __name__ == "__main__":
    main()
