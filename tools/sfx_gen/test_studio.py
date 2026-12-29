"""Silent generator regressions. Run python tools/sfx_gen/test_studio.py."""
import tempfile
import unittest
import wave
from pathlib import Path

import numpy as np

import build
import studio
from kits import kessler


class StudioTest(unittest.TestCase):
    def test_triangle_harmonics(self):
        # One full cycle, starting at phase zero.
        x = studio.tone(441, 1 / 441, "tri", -2 * np.pi / 100)
        spectrum = np.fft.rfft(x)
        np.testing.assert_allclose(spectrum[1:6] / spectrum[1],
                                   [1, 0, -1 / 9, 0, 1 / 25], atol=1e-10)
        with self.assertRaises(ValueError):
            studio.tone(441, 0.1, "typo")

    def test_telemetry_fades_through_last_beep(self):
        for count, gap in [(9, 0.075), (8, 0.13)]:
            x = kessler.blip(studio.rng_for("test"), n=count, gap=gap, sag=1)
            starts = [round(i * gap * studio.SR) for i in range(count)]
            levels = [np.linalg.norm(x[i:i + studio.n_of(0.038)]) for i in starts]
            self.assertTrue(all(a > b > 0 for a, b in zip(levels, levels[1:])), levels)

    def test_supernova_export(self):
        name = "skins/corona_sun_king_r"
        build.load_kits()
        self.addCleanup(setattr, build, "ROOT", build.ROOT)
        with tempfile.TemporaryDirectory() as root:
            build.ROOT = root
            build.make(name)
            with wave.open(str(Path(root, "audio/sfx", name + ".wav"))) as wav:
                self.assertEqual(wav.getnframes(), studio.n_of(1.2))
                samples = np.frombuffer(wav.readframes(wav.getnframes()), dtype="<i2")
            end = studio.n_of(1.1)
            self.assertTrue(samples[end - 441:end].any())
            self.assertFalse(samples[end:].any())


if __name__ == "__main__":
    unittest.main()
