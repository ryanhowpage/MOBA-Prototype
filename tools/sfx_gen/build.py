"""Writes the new-look sounds (kits/*.py, made with studio.py).

Run:  python3 tools/sfx_gen/build.py [kit or sound name ...]

Each file in kits/ owns the sounds it lists and nothing else, so two people
can work on two Voyagers at once. A sound is a function of its own random
generator, registered with @sound(name, kind, takes, loop):

  name   the file under audio/sfx/, without .wav
  kind   how loud it is: a row of LEVEL, or a loudness of its own (studio.loudness)
  takes  how many versions; the extra ones are <name>_v2.wav, <name>_v3.wav
         and the game picks one at random, never the same twice in a row
  loop   seamless loop (its .wav.import gets loop_mode 2)
  silent_tail   seconds of authored silence at the end of a one-shot

A higher tier skin's sounds are a kit in kits/skins/, one file per skin, named
"skins/<skin id>_<slot>" (visuals/skin_kit.gd).
"""
import importlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.join(HERE, "..", "..")

## Loudness by kind of sound, so nothing sticks out of a fight. How loud each
## kind plays in the game is the MIX table in core/audio.gd.
LEVEL = {"cast": -12.0, "ult": -11.0, "land": -11.0, "ult_land": -9.5, "attack": -12.5, "hit": -13.0,
         "soft": -14.0, "step": -15.0, "loop": -20.0}

SOUNDS = {}

# Kits import `build`; this file run as a script is `__main__` (or
# `__mp_main__` in a worker on Windows), so they all share one table.
sys.modules.setdefault("build", sys.modules[__name__])


def sound(name, kind="cast", takes=1, loop=False, silent_tail=0.0):
    def add(fn):
        SOUNDS[name] = dict(fn=fn, lufs=LEVEL.get(kind, kind), takes=takes, loop=loop, silent_tail=silent_tail,
                            kit=fn.__module__.split(".")[-1])
        return fn
    return add


def load_kits():
    for f in sorted(os.listdir(os.path.join(HERE, "kits"))):
        if f.endswith(".py") and not f.startswith("_"):
            importlib.import_module("kits." + f[:-3])
    # Higher tier skins: skins/<skin>_<slot>, and _2 or _3 after it for a form's own.
    skins = os.path.join(HERE, "kits", "skins")
    for f in sorted(os.listdir(skins)) if os.path.isdir(skins) else []:
        if f.endswith(".py") and not f.startswith("_"):
            importlib.import_module("kits.skins." + f[:-3])
    return SOUNDS


def owned():
    """Every file name (under audio/sfx/, no .wav) a kit makes, extra takes too."""
    out = set()
    for name, s in load_kits().items():
        out.update(files_of(name, s["takes"]))
    return out


def files_of(name, takes):
    return [name] + ["%s_v%d" % (name, i) for i in range(2, takes + 1)]


def make(name):
    import studio
    if not SOUNDS:  # a fresh worker process
        load_kits()
    s = SOUNDS[name]
    for f in files_of(name, s["takes"]):
        x = s["fn"](studio.rng_for(f))
        if s["loop"]:
            x = studio.master_loop(x, s["lufs"])
        else:
            x = studio.master(x, s["lufs"], silent_tail=s["silent_tail"])
        path = os.path.join(ROOT, "audio", "sfx", f + ".wav")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        studio.write(path, x)
        if s["loop"]:
            _mark_loop(path + ".import")
    return name


def _mark_loop(path):
    """Godot reads the loop from the .import file, made by its first import."""
    if os.path.exists(path):
        t = open(path, encoding="utf-8").read()
        open(path, "w", encoding="utf-8", newline="\n").write(t.replace("edit/loop_mode=0", "edit/loop_mode=2"))


def main():
    from concurrent.futures import ProcessPoolExecutor
    load_kits()
    want = sys.argv[1:]
    names = [n for n, s in SOUNDS.items() if not want or s["kit"] in want or n in want or n.split("/")[-1] in want]
    if not names:
        sys.exit("nothing called %s" % want)
    with ProcessPoolExecutor() as pool:
        for n in pool.map(make, names):
            print("wrote", n)


if __name__ == "__main__":
    main()
