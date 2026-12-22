"""Numbers and a picture for the sounds of one kit, since nobody can listen
in the cloud. Reads the finished files, changes nothing in the game.

Run:  python3 tools/sfx_gen/check.py <kit> [picture.png] [old git ref]

For each sound: length, loudness (LUFS), how much is lost on a laptop speaker
(nothing under 250 Hz; more than about 6 dB lost is too bassy), when the
loudest moment comes, and the same for the old file at the git ref (default
origin/beta/nebula-touched). The picture shows each sound's spectrum over
time, old above new. It needs matplotlib, the numbers don't.
"""
import io
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build  # noqa: E402
import studio  # noqa: E402

ROOT = os.path.abspath(build.ROOT)


def read(f):
    with wave.open(f) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
        return x.reshape(-1, w.getnchannels()).mean(1)


def old(path, ref):
    r = subprocess.run(["git", "show", "%s:%s" % (ref, path)], cwd=ROOT, capture_output=True)
    return read(io.BytesIO(r.stdout)) if r.returncode == 0 else None


def numbers(x):
    loud = studio.loudness(x)
    return "%5.2fs %6.1f LUFS  small %+5.1f  peak %.2fs" % (
        len(x) / studio.SR, loud, studio.loudness(studio.hp(x, 250, 4)) - loud, np.abs(x).argmax() / studio.SR)


def main():
    kit = sys.argv[1]
    ref = sys.argv[3] if len(sys.argv) > 3 else "origin/beta/nebula-touched"
    pairs = []
    for name, s in build.load_kits().items():
        if s["kit"] != kit:
            continue
        path = "audio/sfx/%s.wav" % name
        new, was = read(os.path.join(ROOT, path)), old(path, ref)
        print("%-34s %s%s" % (name, numbers(new), "" if was is None else "   old " + numbers(was)))
        pairs.append((name, was, new))
    if len(sys.argv) > 2:
        picture(pairs, sys.argv[2])


def picture(pairs, out):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig, axes = plt.subplots(2, len(pairs), figsize=(3.2 * len(pairs), 6), squeeze=False)
    for i, (name, was, new) in enumerate(pairs):
        for ax, x in ((axes[0][i], was), (axes[1][i], new)):
            if x is None:
                ax.axis("off")
                continue
            ax.specgram(x + 1e-7, NFFT=1024, Fs=studio.SR, noverlap=768, vmin=-130, vmax=-35)
            ax.set_yscale("log")
            ax.set_ylim(40, 14000)
        axes[1][i].set_title(name.split("/")[-1], fontsize=9)
    fig.tight_layout()
    fig.savefig(out, dpi=60)


if __name__ == "__main__":
    main()
