"""Compose and render the game's orchestral music into audio/music/*.ogg.

python3 tools/music_gen/orchestra.py <repo root> [menu match victory defeat]
Every track is an original composition written out below. "The Handoff" (D minor) is the game's
theme: menu and match both use it. menu and match loop seamlessly from the end to the start.
Needs the instruments and packages listed in audio/music/README.md.
"""
import sys
from studio import *

S, B = "Strings/", "Brass/"
# One list per bar: (beat, length in beats, note)
THEME = [[(0, 1.5, "D4"), (1.5, 2.5, "A4")], [(0, 1.5, "Bb4"), (1.5, .5, "A4"), (2, 2, "F4")],
         [(0, 1.5, "F4"), (1.5, 2.5, "C5")], [(0, 1.5, "D5"), (1.5, .5, "C5"), (2, 2, "G4")],
         [(0, 1.5, "D5"), (1.5, 2.5, "F5")], [(0, 1, "E5"), (1, 1, "D5"), (2, 2, "Bb4")],
         [(0, 1, "Bb4"), (1, 1, "C5"), (2, 1, "D5"), (3, 1, "G5")], [(0, 2, "E5"), (2, 2, "C#5")]]
HOPE = [[(0, 3, "D5"), (3, 1, "C5")], [(0, 2.5, "A4"), (2.5, .5, "Bb4"), (3, 1, "C5")],
        [(0, 2, "Bb4"), (2, 2, "D5")], [(0, 4, "A4")],
        [(0, 3, "D5"), (3, 1, "E5")], [(0, 2, "F5"), (2, 2, "C5")],
        [(0, 2, "E5"), (2, 2, "G5")], [(0, 2, "A5"), (2, 1, "G5"), (3, 1, "E5")]]
C = {k: (n(b), [n(x) for x in v.split()]) for k, (b, v) in {
    "Dm": ("D2", "D3 A3 D4 F4"), "Bb": ("Bb1", "Bb2 F3 Bb3 D4"), "F": ("F2", "C3 F3 A3 C4"), "C": ("C2", "C3 G3 C4 E4"),
    "Gm": ("G1", "Bb2 G3 Bb3 D4"), "A": ("A1", "C#3 E3 A3 C#4"), "D": ("D2", "D3 A3 D4 F#4"), "G": ("G1", "B2 G3 B3 D4")}.items()}
THEME_CH = "Dm Bb F C Dm Bb Gm A".split()
HOPE_CH = "Bb F Gm Dm Bb F C A".split()


class Band:
    """The orchestra: one track per section, all placed on a bar grid."""
    def __init__(self, bpm, bars, tail=5.0):
        self.q = 60 / bpm; self.bar = 4 * self.q; self.len = bars * self.bar; self.secs = self.len + tail
        self.t = {k: Trk(self.secs) for k in "low high brass tune ost drums sub".split()}
        self.choir = []
        i = {"vn": "Violin Section/susVib", "va": "Viola Section/susvib", "vc": "Cello Section/susvib", "cb": "Solo Contrabass/SusVib",
             "sv": "Violin Section/Spic", "sa": "Viola Section/spic", "sc": "Cello Section/spic", "sb": "Solo Contrabass/Spic", "harp": "Harp"}
        self.i = {k: Inst(S + v) for k, v in i.items()}
        self.i.update(hn=Inst(B + "F Horn/sus"), tb=Inst(B + "Tenor Trombone/sus"), tu=Inst(B + "Tuba/sus"),
                      shn=Inst(B + "F Horn/stac"), stb=Inst(B + "Tenor Trombone/stac"))
        self.bd = [hit(f"BDrumNewhit_v{v}_rr{r}_Sum") for v in (4, 6, 7) for r in (1, 2)]
        self.tom = [hit(f"timpsnaretenor_{x}", 1, -5) for x in ("f", "ff")]

    def put(self, trk, ins, bar, beat, m, beats, vel, g=1., pan=0., rel=.3, att=0., lead=.045):
        t = bar * self.bar + beat * self.q
        self.t[trk].put(t - lead, self.i[ins].note(m, beats * self.q + .08, vel, rel, att), g, pan)

    def pads(self, bar, ch, vel, high=True, beats=4):
        b, c = C[ch]; k = dict(rel=.5, att=.3 if vel < .45 else .1)
        self.put("low", "cb", bar, 0, b, beats, vel, .9, 0, **k); self.put("low", "vc", bar, 0, b + 12, beats, vel, .8, .25, **k)
        self.put("low", "vc", bar, 0, c[1], beats, vel, .55, .3, **k)
        for m, p in ((c[2], .15), (c[3], .2)): self.put("high", "va", bar, 0, m, beats, vel, .7, p, **k)
        if high:
            for m, p in ((c[2] + 12, -.3), (c[3] + 12, -.35)): self.put("high", "vn", bar, 0, m, beats, vel, .45, p, **k)

    def brass(self, bar, ch, vel=.75, beats=4):
        b, c = C[ch]
        for ins, m, g, p in (("tu", b, .9, .1), ("tb", b + 12, .7, .3), ("tb", c[1], .7, .35), ("hn", c[2], .6, -.3)):
            self.put("brass", ins, bar, 0, m, beats, vel, g, p, .4)

    def voices(self, bar, ch, vel=.5, low=True, beats=4):
        c = C[ch][1]; t = bar * self.bar
        self.choir += [(t, m, beats * self.q - .05, vel) for m in (c[1:] if low else c[2:]) + [c[3] + 12]]

    def subs(self, bar, ch, g=1.): self.t["sub"].put(bar * self.bar, sine(C[ch][0], self.bar, .02, .15), g)

    def harp(self, bar, ch, g=.5, shape=(0, 1, 2, 3, 2, 1, 2, 3)):
        c = C[ch][1]
        for k, x in enumerate(shape): self.put("high", "harp", bar, k / 2, c[x] + 12, 3, .5 if k else .8, g, .4, .8, lead=0)

    def tune(self, bar, mel, parts, vel=.8):
        """parts: (instrument, semitones, gain, pan)"""
        for j, notes in enumerate(mel):
            for b, l, m in notes:
                for ins, up, g, p in parts: self.put("tune", ins, bar + j, b, n(m) + up, l, vel, g, p)

    def engine(self, bar, ch, vel, layers=2, busy=True):
        """The spiccato gallop that drives a match."""
        b, c = C[ch]; pat = [b + 12, c[1], b + 12, c[1], c[2], c[1], b + 12, c[1]]
        for k, g in enumerate([1, 0, .5, .5, .9, 0, .5, .5, 1, 0, .5, .5, .9, .6, .7, .8] if busy else [1, 0, 0, 0, .6, 0, .5, 0] * 2):
            if not g: continue
            j = dict(lead=rng.normal(0, .003), rel=.12); bt = k / 4; v = g * vel
            self.put("ost", "sc", bar, bt, b + 12, .3, v, .8, .3, **j); self.put("ost", "sa", bar, bt, pat[k // 2], .3, v, .7, .1, **j)
            if layers > 2: self.put("ost", "sb", bar, bt, b, .3, v, .7, .15, **j)
            if layers > 3: self.put("ost", "sv", bar, bt, pat[k // 2] + 12, .28, v, .5, -.35, **j)

    def stabs(self, bar, ch, beats=(0, 1.5, 3)):
        b, c = C[ch]
        for x in beats:
            for ins, m, p in (("stb", b + 12, .3), ("stb", c[1], .35), ("shn", c[2], -.3), ("shn", c[3], -.25)): self.put("brass", ins, bar, x, m, .5, .8, .7, p, .15, lead=.01)

    def drums(self, bar, hits, toms=0.):
        d = self.t["drums"]; t = bar * self.bar
        for x, g in hits: d.put(t + x * self.q, self.bd[min(5, int(g * 5))], g, -.1)
        for k in range(16 if toms else 0):
            d.put(t + k * self.q / 4 + rng.normal(0, .004), self.tom[k % 2], [.5, .12, .2, .35, .45, .12, .3, .2][k % 8] * toms, .35 * (-1) ** k)

    def swell(self, bar, g=.5, crash=.4, low=.8):
        x = hit("susCymb1-cresc-Median_v1"); d = self.t["drums"]; t = bar * self.bar
        d.put((t - np.argmax(np.abs(x).max(1)) / SR) % self.len, x, g, .2)
        if crash: d.put(t % self.len, hit("cymbal-crash1_ff_rr1"), crash, -.2)
        if low: d.put(t % self.len, boom(3.5, 37), low)

    def mix(self, levels, loop, target, air=3.):
        hall, small = ir(2.8, 5000, .025), ir(1.9, 6000, .015, 2)
        wet = dict(low=(hall, .35), high=(hall, .4), brass=(hall, .35), tune=(hall, .38), ost=(small, .25), drums=(small, .22), sub=(None, 0), choir=(hall, .5))
        st = {k: v.a for k, v in self.t.items()}
        st["choir"] = lp(gm(self.choir, 52, self.secs), 6000) if self.choir else np.zeros_like(st["low"])
        out = {}; L = int(round(self.len * SR))
        for k, x in st.items():
            if k not in levels or np.abs(x).max() < 1e-6: continue
            h, w = wet[k]; y = rev(x, h, w) if h is not None else x
            if loop:                                  # what rings past the end is folded onto the start
                z = y[:L].copy(); r = y[L:]; z[:len(r)] += r; y = z
            out[k] = (y, levels[k])
        if not loop: return master(out, target, air)
        pre = 6 * SR                                  # master with run-up on both sides so the seam matches
        return master({k: (np.concatenate([y[-pre:], y, y[:pre]]), g) for k, (y, g) in out.items()}, target, air)[pre:pre + L]


LEVELS = dict(low=-3, high=-5, brass=-4.5, tune=0, ost=-4.5, drums=-2, sub=-9, choir=-7)
SOFT_HORN = [("hn", -12, .9, -.25), ("vc", -12, .6, .2)]
STRINGS = [("vn", 12, .75, -.35), ("vn", 0, .8, -.25), ("va", 0, .5, .2)]
HORNS = [("hn", 0, .8, -.2), ("hn", -12, .8, -.1)]


def menu():
    """'The Handoff': 84 BPM, 32 bars (91 s). Opens on harp, hands the theme from solo horn to the full orchestra."""
    b = Band(84, 32); prog = ["Dm", "Bb", "Dm", "A"] + THEME_CH + HOPE_CH + THEME_CH + ["Dm", "Bb", "Gm", "A"]
    for i, ch in enumerate(prog):
        full = 20 <= i < 28
        b.pads(i, ch, .3 if i < 4 or i >= 28 else .75 if full else .5, high=i >= 4)
        b.voices(i, ch, .7 if full else .5 if 12 <= i < 20 else .4, low=full)
        if not full: b.harp(i, ch, .55 if i < 4 or i >= 28 else .4)
        if full:
            b.brass(i, ch, .7); b.subs(i, ch); b.engine(i, ch, .5, 2, busy=False)
            b.drums(i, [(0, .8), (2, .45), (3.5, .4)] + ([(2.5, .5), (3, .7)] if i % 4 == 3 else []), .35)
        elif i >= 16: b.drums(i, [(0, .4)])
    b.tune(4, THEME, SOFT_HORN, .55)
    b.tune(12, HOPE, [("vn", 0, .9, -.3), ("vc", -12, .6, .25)], .7)
    b.tune(20, THEME, STRINGS + HORNS, .92)
    b.swell(12, .25, 0, 0); b.swell(20, .5, .4, .8); b.swell(28, .3, .3, .6)
    return b.mix(LEVELS, True, -14.)


def match():
    """'Corridor Run': 124 BPM, 64 bars (2:04). Rises and rests so fights and sound effects stay clear."""
    b = Band(124, 64); low = "Dm Dm Bb Bb Gm Gm A A".split()
    prog = low + THEME_CH + THEME_CH + low + HOPE_CH + HOPE_CH + HOPE_CH + low
    BIG = [(0, 1), (1.5, .6), (2, .8), (3, .5), (3.5, .7)]; MID = [(0, .8), (2.5, .5)]
    for i, ch in enumerate(prog):
        p = i // 8; peak = p in (2, 6); rest = p == 4; last = i % 8 == 7
        if p in (1, 2, 4, 5, 6): b.pads(i, ch, .7 if peak else .45, high=peak or p == 5)
        else: b.put("low", "cb", i, 0, C[ch][0], 4, .45, .9, rel=.4); b.put("low", "vc", i, 0, C[ch][0] + 12, 4, .45, .8, .25, rel=.4)
        if not rest: b.engine(i, ch, .85 if peak else .6, 4 if peak else 3 if p in (3, 5) else 2)
        if peak: b.brass(i, ch, .7); b.voices(i, ch, .7)
        elif rest or p == 5: b.voices(i, ch, .42, low=False)
        if rest: b.harp(i, ch, .5)
        if p == 3 and i % 2 == 0: b.stabs(i, ch)
        if p == 3 and i % 4 == 3: b.stabs(i, ch, (2, 2.5, 3, 3.5))
        if not rest: b.subs(i, ch, 1 if peak else .7)
        hits = BIG if peak or p == 3 else [] if rest and not last else MID
        if last and p in (1, 4, 5): hits = hits + [(2, .5), (2.5, .6), (3, .7), (3.5, .85), (3.75, 1)]
        b.drums(i, hits, 0 if rest else .5 if peak else .35 if p == 3 else .22)
    b.tune(8, THEME, SOFT_HORN, .65); b.tune(16, THEME, STRINGS + HORNS, .92)
    b.tune(32, HOPE, [("vc", -12, .9, .2)], .6); b.tune(40, HOPE, [("vn", 0, .8, -.3), ("va", -12, .6, .2)], .75)
    b.tune(48, HOPE, STRINGS + HORNS, .92)
    for k in (16, 24, 48, 56): b.swell(k, .4, .35, .6)
    b.swell(32, 0, .25, .5)
    return b.mix(LEVELS | dict(tune=-1, drums=-2.5), True, -14.5)


def _stinger(bpm, bars, chords, mel, parts, vel, roll=True):
    b = Band(bpm, bars, 4.5)
    for i, (ch, beats) in enumerate(chords):
        b.pads(i, ch, vel, beats=beats); b.voices(i, ch, vel, beats=beats)
        if roll: b.brass(i, ch, vel, beats)
        b.t["sub"].put(i * b.bar, sine(C[ch][0], beats * b.q, .02, .4), 1)
    b.tune(0, mel, parts, vel); return b


def _end(x, fade):
    k = int(fade * SR); x = x.copy(); x[-k:] *= np.linspace(1, 0, k)[:, None] ** 2; return x


def victory():
    """The theme's opening leap in D major: Bb, C, then home."""
    mel = [[(0, .75, "D4"), (.75, .25, "D4"), (1, 1, "F4"), (2, 1, "Bb4"), (3, 1, "D5")], [(0, 1, "E5"), (1, 1, "C5"), (2, 1, "E5"), (3, 1, "G5")], [(0, 5, "F#5")]]
    b = _stinger(112, 3, [("Bb", 4), ("C", 4), ("D", 5)], mel, STRINGS + HORNS, .92)
    b.drums(0, [(0, 1), (1, .5), (2, .8), (3, .6)], .4); b.drums(1, [(0, .9), (1, .6), (2, .9), (2.5, .6), (3, .8), (3.5, 1)], .6); b.drums(2, [(0, 1), (.75, .6), (1, 1)])
    b.t["drums"].put(2 * b.bar, hit("cymbal-crash1_ff_rr1"), .5, -.2); b.t["drums"].put(2 * b.bar, boom(3.5, 37), .8)
    return _end(b.mix(LEVELS, False, -12.5), 2.2)


def defeat():
    """The theme turned downward, ending on a bare low D."""
    mel = [[(0, 1.5, "A4"), (1.5, 2.5, "F4")], [(0, 1.5, "D4"), (1.5, 2.5, "Bb3")], [(0, 5, "D4")]]
    b = _stinger(76, 3, [("Dm", 4), ("Gm", 4), ("Dm", 5)], mel, [("hn", -12, .9, -.2), ("vc", 0, .8, .2)], .5, False)
    b.drums(0, [(0, .8)]); b.drums(1, [(0, .6)]); b.drums(2, [(0, .9)]); b.t["drums"].put(2 * b.bar, boom(4, 36), .8); b.t["drums"].put(2 * b.bar, hit("gongHit_f"), .2)
    return _end(b.mix(LEVELS, False, -14.), 2.5)


def main():
    root = sys.argv[1]
    for k in sys.argv[2:] or ["menu", "match", "victory", "defeat"]:
        x = globals()[k](); save(f"{root}/audio/music/{k}.ogg", x)
        if os.environ.get("KEEP_WAV"): sf.write(f"{os.environ['KEEP_WAV']}/{k}.wav", x, SR)
        print(k, round(len(x) / SR, 3), "s", round(float(lufs(x)), 1), "LUFS")


if __name__ == "__main__":
    main()
