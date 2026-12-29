#!/usr/bin/env python3
"""Packs what Twitch asks for into build/: the extension's files as a zip, and
the pictures for its page: python3 build.py <picture of a card on stream>"""
import pathlib, sys, zipfile
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE / "build"
OUT.mkdir(exist_ok=True)
with zipfile.ZipFile(OUT / "relay-cards.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted((HERE / "src").iterdir()):
        z.write(f, f.name)
logo = Image.open(HERE.parents[1] / "launcher/stream/art/app-icon.png").convert("RGBA")
logo.resize((100, 100), Image.LANCZOS).save(OUT / "logo-100x100.png")
shot = Image.open(sys.argv[1]).convert("RGB")
cover = Image.new("RGB", (300, 200), "#0B0F1A")
face = logo.resize((150, 150), Image.LANCZOS)
cover.paste(face, (75, 25), face)
cover.save(OUT / "discovery-300x200.png")
shot.save(OUT / "screenshot.png")
