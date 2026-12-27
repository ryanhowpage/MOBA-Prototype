"""Checks the Manager Night pages' files. Run with python3 -m unittest discover -s deploy/events."""
import importlib.util
import json
import re
import shutil
import subprocess
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
PAGES = HERE / "static" / "managers"
FIX = "Run python3 tools/events/export_managers_page.py and commit what it writes."
# What the service agrees to serve under /static/.
SERVED = re.compile(r"(?:[A-Za-z0-9_-]+/)*[A-Za-z0-9_-][A-Za-z0-9_.-]*\.(?:css|js|json|webp|woff2)")

spec = importlib.util.spec_from_file_location("export_managers_page", ROOT / "tools/events/export_managers_page.py")
export = importlib.util.module_from_spec(spec)
spec.loader.exec_module(export)


def read(path):
    return path.read_text(encoding="utf-8")


class Voyagers(unittest.TestCase):
    def setUp(self):
        self.listed = {v["id"]: v for v in json.loads(read(PAGES / "voyagers.json"))}
        self.game = {v["id"]: v for v in export.voyagers()}

    def test_every_voyager_is_listed(self):
        self.assertGreater(len(self.game), 50)
        missing = sorted(set(self.game) - set(self.listed))
        self.assertEqual(missing, [], f"Voyagers missing from voyagers.json. {FIX}")
        for voyager, row in self.game.items():
            self.assertEqual(self.listed[voyager], row, FIX)

    def test_no_voyager_is_listed_that_is_gone(self):
        # LIVE leaves out held Voyagers' data (tools/release/promote.py), so those may be extra.
        rows = json.loads(read(ROOT / "tools/accounts/progression.json"))["voyagers"]
        held = {v["id"] for v in rows if v.get("held")}
        self.assertEqual(sorted(set(self.listed) - set(self.game) - held), [], FIX)

    def test_every_portrait_is_there_and_small(self):
        for voyager in self.listed:
            path = PAGES / "portraits" / f"{voyager}.webp"
            self.assertTrue(path.is_file(), f"{path.name} is missing. {FIX}")
            head = path.read_bytes()[:12]
            self.assertEqual((head[:4], head[8:]), (b"RIFF", b"WEBP"), path.name)
        self.assertLess(sum(f.stat().st_size for f in PAGES.rglob("*") if f.is_file()), 1_000_000)


class Pages(unittest.TestCase):
    html = sorted(PAGES.glob("*.html"))
    scripts = sorted(PAGES.glob("*.js"))

    def test_nothing_the_security_policy_blocks(self):
        for path in self.html:
            text = read(path)
            self.assertNotRegex(text, r"<style|\sstyle=|\son[a-z]+=|javascript:", path.name)
            for tag in re.findall(r"<script[^>]*>[^<]*", text):
                self.assertRegex(tag, r'^<script type="module" src="/static/[a-z]+\.js">$', path.name)

    def test_nothing_from_another_host(self):
        for path in [*self.html, *self.scripts, PAGES / "managers.css"]:
            text = read(path).replace("http://www.w3.org/2000/svg", "")
            self.assertNotRegex(text, r"https?://|[\"'(]//", path.name)

    def test_server_text_never_becomes_html(self):
        for path in self.scripts:
            self.assertNotRegex(read(path), r"innerHTML|outerHTML|insertAdjacentHTML|document\.write|\beval\(|DOMParser", path.name)

    def test_every_file_a_page_asks_for_is_served(self):
        for path in [*self.html, *self.scripts]:
            for name in re.findall(r"[\"'`]/static/([^\"'`$]+)[\"'`]", read(path)):
                self.assertTrue((PAGES / name).is_file(), f"{path.name} asks for {name}")
                self.assertRegex(name, f"^{SERVED.pattern}$")
        for name in re.findall(r'url\("([^"]+)"\)', read(PAGES / "managers.css")):
            self.assertTrue((PAGES / name).is_file(), name)
            self.assertRegex(name, f"^{SERVED.pattern}$")

    def test_wording(self):
        label = re.compile(r'(?:button|link|makeDialog|copyBox)\("([^"]+)"|el\("(?:h1|h2|h3|summary|th|legend)", \{[^}]*\}, "([^"]+)"'
                           r'|(?:title|label): "([^"]+)"|<(?:h1|button|a|label)[^>]*>([^<{]+)<')
        for path in [*self.html, *self.scripts]:
            text = read(path)
            self.assertNotRegex(text, "[\u2014\u2013\u2190-\u21ff\u2022\u00b7]", path.name)
            for found in label.finditer(text):
                words = next(filter(None, found.groups())).strip()
                for word in words.split():
                    self.assertFalse(word[0].islower(), f'{path.name}: "{words}" needs a capital on every word')

    @unittest.skipUnless(shutil.which("node"), "Node is not installed")
    def test_rules(self):
        check = """
        import assert from "node:assert/strict";
        const player = (name, a, b, c, d) => ({name, lane: "top", skills: {farming: a, reactions: b, fight_sense: c, map_sense: d}, style: 3, pool: []});
        const sheet = {players: ["A", "B", "C", "D", "E"].map(n => player(n, 3, 3, 3, 3)), plan: {}, bans: []};
        assert.equal(pointsUsed(sheet), 40);
        assert.equal(sheetProblem(sheet), "");
        sheet.players[0].skills.farming = 4;
        assert.match(sheetProblem(sheet), /2 points over/);
        sheet.players[1].skills.farming = 1;
        assert.equal(sheetProblem(sheet), "");
        sheet.players[4].name = " A ";
        assert.match(sheetProblem(sheet), /Two players are named A/);
        sheet.players[4].name = "Bad<name>";
        assert.match(sheetProblem(sheet), /isn't allowed/);
        assert.deepEqual(moved(["a", "b", "c"], 0, 2), ["b", "c", "a"]);
        assert.deepEqual(moved(["a", "b", "c"], 2, 0), ["c", "a", "b"]);
        assert.ok(same({a: [1, {b: 2}], c: 3}, {c: 3, a: [1, {b: 2}]}) && !same({a: [1, 2]}, {a: [2, 1]}) && !same([], {}));
        assert.equal(clock(1090.7), "18:10");
        assert.deepEqual([0, 420, 2000, -6000, 1500].map(goldText), ["Even", "+420", "+2k", "-6k", "+1.5k"]);
        assert.deepEqual([0, 1800, 6100, 350, 9000].map(roundUp), [0, 2000, 8000, 400, 10000]);
        assert.equal(leadAt([[0, 0], [30, 30], [60, -30]], 45), 0);
        assert.equal(safeLink("javascript:alert(1)") + safeLink("") + safeLink("nothing"), "");
        assert.equal(safeLink("http://example.test/a.rrep"), "http://example.test/a.rrep");
        console.log(JSON.stringify([COST.slice(1), BUDGET, MAX_POOL, MAX_BANS, SKILLS.map(s => s[0]), PLAN.map(p => p[0])]));
        """
        done = subprocess.run(["node", "--input-type=module"], input=read(PAGES / "rules.js") + check, capture_output=True,
                              text=True, encoding="utf-8")
        self.assertEqual(done.returncode, 0, done.stderr)
        try:
            import manager_night as night
        except ModuleNotFoundError:
            self.skipTest("The night service isn't here yet")
        self.assertEqual(json.loads(done.stdout), [list(night.COST.values()), night.BUDGET, night.MAX_POOL, night.MAX_BANS,
                                                   list(night.SKILLS), list(night.PLAN)])


if __name__ == "__main__":
    unittest.main()
