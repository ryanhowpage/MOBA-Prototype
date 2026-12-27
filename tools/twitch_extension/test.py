#!/usr/bin/env python3
"""Opens the overlay in Chrome with a stand-in for Twitch and checks it like a
viewer would: python3 test.py <tips.json> <game picture> <folder for pictures>
tips.json is a list of {slot, text, box} as the game sends it. Needs playwright."""
import base64, json, pathlib, sys, zlib
from playwright.sync_api import sync_playwright

SRC = pathlib.Path(__file__).parent / "src"
tips, picture, out = json.loads(pathlib.Path(sys.argv[1]).read_text()), sys.argv[2], pathlib.Path(sys.argv[3])
HELPER = """window.fake = {}; window.Twitch = { ext: {
  onContext: f => { fake.context = f; }, listen: (t, f) => { fake.message = m => f(t, 'application/json', m); },
  onAuthorized: f => f({ channelId: '12345' }) } };"""


def pack(cards, n, of=1):
    z = zlib.compressobj(9, zlib.DEFLATED, -15)
    d = base64.b64encode(z.compress(json.dumps(cards).encode()) + z.flush()).decode()
    size = -(-len(d) // of)
    return [json.dumps({"v": 1, "n": n, "i": i, "of": of, "d": d[i * size:(i + 1) * size]}) for i in range(of)]


def check(ok, what):
    print(("ok   " if ok else "FAIL ") + what)
    if not ok:
        sys.exit(1)


with sync_playwright() as p:
    b = p.chromium.launch(executable_path="/usr/bin/google-chrome")
    page = b.new_page(viewport={"width": 1280, "height": 720})
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
    page.route("**/twitch-ext.min.js", lambda r: r.fulfill(body=HELPER, content_type="text/javascript"))
    page.route("http://ext.test/**", lambda r: r.fulfill(path=picture if r.request.url.endswith("game.png") else SRC / r.request.url.rsplit("/", 1)[1]))
    page.goto("http://ext.test/video_overlay.html")
    page.evaluate("document.body.style.background = 'url(game.png) center / contain no-repeat #000'")

    def send(cards, n, of=1):
        for m in pack(cards, n, of):
            page.evaluate("m => fake.message(m)", m)

    zones = lambda: page.locator(".zone").count()
    page.evaluate("fake.context({hlsLatencyBroadcaster: 1, videoResolution: '1920x1080', arePlayerControlsVisible: true})")
    send(tips, 1, 2)
    page.wait_for_timeout(300)
    check(zones() == 0, "cards wait for the video's delay")
    page.wait_for_timeout(1000)
    check(zones() == len(tips), "one zone for each icon, from a message in two parts")
    page.evaluate("fake.context({hlsLatencyBroadcaster: 0})")
    for slot in ("Q", "item2", "relic", "spell1", "passive"):
        tip = next(t for t in tips if t["slot"] == slot)
        x, y, w, h = tip["box"]
        page.mouse.move(1280 * (x + w / 2), 720 * (y + h / 2))
        page.wait_for_timeout(120)
        card = page.locator("#card")
        title = {"Q": "Tow Cable", "passive": "Full Escort"}.get(slot, tip["text"].split("\n")[0].replace("  (Relic)", ""))
        check(card.is_visible() and card.locator("h1").inner_text() == title, f"hovering {slot} shows {title}")
        r = card.bounding_box()
        check(r["x"] >= 0 and r["y"] >= 0 and r["x"] + r["width"] <= 1280 and r["y"] + r["height"] <= 720 * y, "the card is on screen, above its icon")
        page.screenshot(path=out / f"card-{slot}.png")
    send([{**t, "text": t["text"] + "\nNow stronger"} for t in tips], 2)
    page.wait_for_timeout(150)
    check("Now stronger" in page.locator("#card").inner_text(), "an open card updates in place")
    page.mouse.move(600, 200)
    page.wait_for_timeout(100)
    check(not page.locator("#card").is_visible(), "the card closes when the mouse leaves")
    send([{"slot": "Q", "text": "<img src=x onerror=alert(1)>", "box": [.4, .1, .1, .1]}, {"slot": "W", "text": "bad", "box": [2, 0, 1, 1]}, None], 3)
    page.wait_for_timeout(150)
    check(zones() == 1, "broken cards are left out")
    page.mouse.move(1280 * .45, 720 * .15)
    page.wait_for_timeout(100)
    check(page.locator("#card img").count() == 0, "text is never read as HTML")
    r = page.locator("#card").bounding_box()
    check(r["y"] >= 720 * .2, "an icon near the top gets its card below")
    page.set_viewport_size({"width": 1280, "height": 900})
    page.wait_for_timeout(100)
    z = page.locator(".zone").bounding_box()
    check(abs(z["y"] - (90 + 72)) < 1.5, "black bars around the video don't move the zones")
    send([], 4)
    page.wait_for_timeout(150)
    check(zones() == 0 and not page.locator("#card").is_visible(), "an empty message clears everything")
    page.evaluate("fake.message('nonsense')")
    page.wait_for_timeout(50)
    check(len(errors) == 1 and "The Relay Cards" in errors.pop(), "a broken message only leaves a note in the console")
    page.goto("http://ext.test/config.html")
    check(page.locator("#channel").inner_text() == "12345", "the setup page shows the channel number")
    page.screenshot(path=out / "setup.png")
    check(not errors, f"no page errors {errors}")
    b.close()
