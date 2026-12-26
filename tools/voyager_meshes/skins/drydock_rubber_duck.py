"""Rubber Duck (Dock): Drydock as a bath toy."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["cab"], change=toy)
    s.draft(change=bright)
    s.light("torso", (0, .62, -.47), .5)


def toy(p):
    if p["role"] == "rgb:FFFFFF+ink" and p["color"]((0, 0, 0))[0] > .85:
        p["role"] = "rgb:FFFFFF+bright+ink"


def bright(i, p):
    p["c"] = {"FFD62A": "FFC400b", "F2801A": "FF6A00b"}.get(p["c"], p["c"])
