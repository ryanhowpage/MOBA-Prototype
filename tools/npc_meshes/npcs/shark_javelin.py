"""The Javelin of Jarvis, in Sharkbite's hand, on his back while he rides and
on the thrown shot (Sharkbite's javelin_prop()). Made by Opus 5.6 (Dec 2026).
The shape is in voyagers/_shark.py, beside the fin it was broken from."""

from voyagers import _shark as s


def build(b):
    # _make_javelin()'s parts: grip light, ring light, ground edge.
    s.javelin(b, "", b.bone("0"), "part:2", "part:1", "part:4")
