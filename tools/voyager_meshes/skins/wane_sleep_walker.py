"""Sleep Walker (Orbit): Wane."""

from skinkit import Skin


def build(b):
    s = Skin(b, __file__)
    s.body()
    s.draft()
    # On her raised palm, as she stands at rest.
    s.bring("hand_r", shift=(0, .09, .02), held=((.957, .182, .226), (.290, -.578, -.763), (-.008, .796, -.606), (-.401, 1.941, .465)))
    s.band("torso", (0, .055, 0), .315, thick=.018)
    s.band("hips", (0, -.80, 0), .485, thick=.016)
