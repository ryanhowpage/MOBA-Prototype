"""split_build.py on a small made-up build: every file lands in one pack, a
pack changes only with its own files, and each way a build can go wrong is
caught."""
import contextlib
import io
import pathlib
import re
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import split_build

VERSION = (4, 4, 7, 1)
MADE = ".godot/imported/%s-0123"


def imported(name):
    return ('[remap]\n\nimporter="texture"\npath="res://%s"\n' % (MADE % name)).encode()


# path in the pack: (contents, the pack it belongs in)
FILES = {
    "project.binary": (b"settings", ""),
    "core/game.gdc": (b"code 1", ""),
    "icon.png.import": (imported("icon.png"), ""),
    MADE % "icon.png": (b"icon", ""),
    "art/look.tres": (b"a material", ""),
    "art/voyager_meshes/bulwark.res": (b"mesh" * 9, "models"),
    "art/splash/bulwark.jpg.import": (imported("bulwark.jpg"), "pictures"),
    MADE % "bulwark.jpg": (b"splash", "pictures"),
    "audio/sfx/hit.wav.import": (imported("hit.wav"), "sounds"),
    MADE % "hit.wav": (b"hit", "sounds"),
    "audio/music/theme.ogg.import": (imported("theme.ogg"), "music"),
    MADE % "theme.ogg": (b"theme", "music"),
    "art/menu/loop.ogv": (b"film", "music"),
}


class SplitBuild(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = pathlib.Path(tmp.name)

    def export(self, name, changes=None):
        """An exported build as Godot leaves it: the exe and one .pck."""
        folder = self.root / name
        folder.mkdir(exist_ok=True)
        files = {k: v[0] for k, v in FILES.items()}
        files.update(changes or {})
        exe = folder / "Game.exe"
        exe.write_bytes(b"engine")
        split_build.write_pack(str(folder / "Game.pck"), VERSION,
                               [(k, lambda v=v: v) for k, v in files.items() if v is not None])
        return str(exe)

    def split(self, name, changes=None):
        exe = self.export(name, changes)
        split_build.split(exe)
        return exe

    def packs(self, exe):
        folder = pathlib.Path(exe).parent / "packs"
        found = {"": pathlib.Path(exe).with_suffix(".pck")}
        found.update({p.stem: p for p in folder.glob("*.pck")})
        return found

    def rewrite(self, path, change):
        """Rewrites a pack after change(files) edited its {path: bytes}."""
        pack = split_build.Pack(str(path))
        with open(path, "rb") as f:
            files = {e.path: pack.read(f, e) for e in pack.entries}
        change(files)
        split_build.write_pack(str(path), pack.version, [(k, lambda v=v: v) for k, v in files.items()])

    def test_every_file_is_in_the_right_pack_once(self):
        exe = self.split("a")
        self.assertEqual(split_build.check(exe), [])
        found = {}
        for name, path in self.packs(exe).items():
            pack = split_build.Pack(str(path))
            with open(path, "rb") as f:
                for e in pack.entries:
                    self.assertNotIn(e.path, found)
                    found[e.path] = (pack.read(f, e), name)
        found.pop(split_build.LIST)
        self.assertEqual(found, FILES)

    def test_a_code_change_changes_only_the_pck(self):
        old, new = self.packs(self.split("a")), self.packs(self.split("b", {"core/game.gdc": b"code 2, longer"}))
        self.assertEqual([n for n in old if old[n].read_bytes() != new[n].read_bytes()], [""])

    def test_a_picture_changes_its_own_pack_and_the_list(self):
        old, new = self.packs(self.split("a")), self.packs(self.split("b", {MADE % "bulwark.jpg": b"new splash"}))
        self.assertEqual(sorted(n for n in old if old[n].read_bytes() != new[n].read_bytes()), ["", "pictures"])

    def test_export_order_does_not_matter(self):
        files = [(k, lambda v=v: v[0]) for k, v in FILES.items()]
        a, b = self.root / "a.pck", self.root / "b.pck"
        split_build.write_pack(str(a), VERSION, files)
        split_build.write_pack(str(b), VERSION, files[::-1])
        self.assertEqual(a.read_bytes(), b.read_bytes())

    def test_packs_of_an_earlier_export_are_removed(self):
        self.split("a")
        exe = self.split("a", {k: None for k, v in FILES.items() if v[1] == "sounds"})
        self.assertEqual(split_build.check(exe), [])
        self.assertNotIn("sounds", self.packs(exe))

    def test_splitting_twice_is_refused(self):
        exe = self.split("a")
        with self.assertRaisesRegex(split_build.PackError, "already split"):
            split_build.split(exe)

    def assertProblem(self, exe, pattern, project=None):
        problems = split_build.check(exe, project)
        self.assertTrue(any(re.search(pattern, p) for p in problems), problems)

    def test_check_finds_a_file_in_two_packs(self):
        exe = self.split("a")
        self.rewrite(self.packs(exe)[""], lambda files: files.update({MADE % "hit.wav": b"hit"}))
        self.assertProblem(exe, "hit.wav-0123 is in two packs")

    def test_check_finds_a_file_in_no_pack(self):
        exe = self.split("a")
        self.rewrite(self.packs(exe)["sounds"], lambda files: files.pop(MADE % "hit.wav"))
        self.assertProblem(exe, "hit.wav-0123 is in no pack")
        self.assertProblem(exe, "sounds.pck is not the one")

    def test_check_finds_a_project_file_the_export_left_out(self):
        project = self.root / "project"
        for path in ("art/splash/bulwark.jpg.import", "art/voyager_meshes/bulwark.res", "audio/sfx/lost.wav.import"):
            (project / path).parent.mkdir(parents=True, exist_ok=True)
            (project / path).write_bytes(b"")
        self.assertEqual(split_build.check(self.split("a"), str(project)), ["audio/sfx/lost.wav.import is in no pack"])

    def test_check_finds_missing_damaged_and_old_packs(self):
        exe = self.split("a")
        self.packs(exe)["music"].unlink()
        self.assertProblem(exe, "music.pck is missing")
        exe = self.split("b")
        models = self.packs(exe)["models"]
        data = bytearray(models.read_bytes())
        data[115] ^= 1  # inside the first file
        models.write_bytes(data)
        self.assertProblem(exe, "bulwark.res is damaged")
        exe = self.split("c")
        self.packs(exe)["pictures"].write_bytes(
            self.packs(self.split("d", {MADE % "bulwark.jpg": b"SPLASH"}))["pictures"].read_bytes())
        self.assertProblem(exe, "pictures.pck is not the one")

    def test_check_refuses_a_build_that_was_not_split(self):
        self.assertProblem(self.export("a"), "was not split")

    def test_command_line(self):
        exe = self.export("a")
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(split_build.main(["split", "--exe", exe]), 0)
            self.assertEqual(split_build.main(["check", "--exe", exe]), 0)
            self.packs(exe)["music"].unlink()
            self.assertEqual(split_build.main(["check", "--exe", exe]), 1)

    def test_the_game_loads_packs_before_any_other_autoload(self):
        text = (pathlib.Path(split_build.__file__).resolve().parents[1] / "project.godot").read_text(encoding="utf-8")
        first = text.split("[autoload]", 1)[1].split("=", 1)[0].strip()
        self.assertEqual(first, "Packs")


if __name__ == "__main__":
    unittest.main()
