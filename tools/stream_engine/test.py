#!/usr/bin/env python3
"""Runs a built engine through everything it is for, with ffmpeg as a stand-in for Twitch.

  python3 test.py path/to/RelayEngine[.exe] [--ffmpeg ffmpeg] [--out folder] [--only name]

Needs Python 3.9 and ffmpeg, no graphics card, webcam or microphone. On Linux it
needs a screen (xvfb-run is enough). On Windows it also checks web pages and
window capture. Nothing leaves this computer.
"""
import argparse, base64, hashlib, json, os, pathlib, shutil, socket, struct, subprocess, sys, threading, time, zlib

WINDOWS = os.name == "nt"
KEY = "live_secret_key_for_the_test"
failures = []


def check(ok, what):
    print(("PASS  " if ok else "FAIL  ") + what, flush=True)
    if not ok:
        failures.append(what)
    return ok


def until(f, seconds, step=0.1):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        v = f()
        if v:
            return v
        time.sleep(step)
    return f()


class Refused(Exception):
    def __init__(self, code, comment):
        super().__init__(f"{code} {comment}")
        self.code, self.comment = code, comment


class Remote:
    """A program that drives the engine: obs-websocket 5 with nothing but Python."""

    def __init__(self, port, password, events=0xFFF):
        self.s = socket.create_connection(("127.0.0.1", port), 5)
        self.s.settimeout(60)
        key = base64.b64encode(os.urandom(16)).decode()
        self.s.sendall(f"GET / HTTP/1.1\r\nHost: 127.0.0.1\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n".encode())
        self.buf = b""
        while b"\r\n\r\n" not in self.buf:
            self.buf += self.s.recv(4096)
        head, self.buf = self.buf.split(b"\r\n\r\n", 1)
        want = base64.b64encode(hashlib.sha1((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest())
        assert b"101" in head and want in head, head
        self.closed, self.id, self.events, self.answers = None, 0, [], {}
        self.pictures = []  # (when, JPEG)
        self.rest = 0       # seconds to sit still after each picture
        self.wake = threading.Condition()
        hello = self.read()["d"]["authentication"]
        h = lambda t: base64.b64encode(hashlib.sha256(t.encode()).digest()).decode()
        self.send(1, {"rpcVersion": 1, "eventSubscriptions": events, "authentication": h(h(password + hello["salt"]) + hello["challenge"])})
        first = self.read()
        if first is None:
            raise Refused(self.closed, "closed")
        assert first["op"] == 2, first
        self.s.settimeout(None)
        threading.Thread(target=self.listen, daemon=True).start()

    def take(self, n):
        while len(self.buf) < n:
            got = self.s.recv(65536)
            if not got:
                raise ConnectionError
            self.buf += got
        out, self.buf = self.buf[:n], self.buf[n:]
        return out

    def read(self):
        a, n = self.take(2)
        if n > 125:
            n = int.from_bytes(self.take(2 if n == 126 else 8), "big")
        data = self.take(n)
        if a & 15 == 8:
            self.closed = int.from_bytes(data[:2], "big")
            return None
        if a & 15 == 2:
            return {"op": 2, "picture": data}
        return json.loads(data)

    def send(self, op, d):
        data = json.dumps({"op": op, "d": d}).encode()
        n, mask = len(data), os.urandom(4)
        size = bytes([0x80 | n]) if n < 126 else b"\xfe" + n.to_bytes(2, "big") if n < 65536 else b"\xff" + n.to_bytes(8, "big")
        self.s.sendall(b"\x81" + size + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))

    def listen(self):
        try:
            while True:
                m = self.read()
                if m is None:
                    break
                with self.wake:
                    if "picture" in m:
                        self.pictures.append((time.monotonic(), m["picture"]))
                    elif m["op"] == 5:
                        self.events.append((m["d"]["eventType"], m["d"].get("eventData", {})))
                    elif m["op"] == 7:
                        self.answers[m["d"]["requestId"]] = m["d"]
                    self.wake.notify_all()
                if "picture" in m and self.rest:
                    time.sleep(self.rest)
        except (OSError, ConnectionError):
            pass
        with self.wake:
            self.closed = self.closed or -1
            self.wake.notify_all()

    def ask(self, request, **data):
        self.id += 1
        i = str(self.id)
        self.send(6, {"requestType": request, "requestId": i, "requestData": data})
        return i

    def answer(self, i, seconds=40):
        with self.wake:
            self.wake.wait_for(lambda: i in self.answers or self.closed, seconds)
            if i not in self.answers:
                raise ConnectionError(f"no answer (closed: {self.closed})")
            a = self.answers.pop(i)
        if not a["requestStatus"]["result"]:
            raise Refused(a["requestStatus"]["code"], a["requestStatus"].get("comment", ""))
        return a.get("responseData", {})

    def __call__(self, request, **data):
        return self.answer(self.ask(request, **data))

    def code(self, request, **data):
        try:
            self(request, **data)
            return 100
        except Refused as e:
            return e.code

    def looks(self, name, x, y, color):
        """Whether a source has a color at a spot; not while it has no picture yet."""
        try:
            return near(pixels(self, name)[y][x], color)
        except Refused:
            return False

    def saw(self, name, seconds=10, **fields):
        def look():
            return next((d for n, d in self.events if n == name and all(d.get(k) == v for k, v in fields.items())), None)
        with self.wake:
            self.wake.wait_for(look, seconds)
            return look()


class Program:
    """The engine, started in a folder of its own."""

    all = []

    def __init__(self, exe, folder, *extra, fps=30):
        self.folder = pathlib.Path(folder)
        self.data = self.folder / "data"
        self.data.mkdir(parents=True, exist_ok=True)
        if not (self.data / "profile.json").exists():
            (self.data / "profile.json").write_text(json.dumps({"Video": {"BaseCX": 1280, "BaseCY": 720, "OutputCX": 1280, "OutputCY": 720, "FPSNum": fps, "FPSDen": 1}}))
        self.out = open(self.folder / "console.log", "ab")
        self.file = self.data / "remote.json"
        old = self.file.read_text() if self.file.exists() else ""
        self.p = subprocess.Popen([str(exe), "--data", str(self.data), "--recordings", str(self.folder / "recordings"), "--no-import", "--verbose", *extra], stdout=self.out, stderr=self.out)
        Program.all.append(self.p)
        until(lambda: self.file.exists() and self.file.read_text() not in ("", old) or self.p.poll() is not None, 60)
        assert self.file.exists(), f"the engine did not start (exit code {self.p.poll()}):\n" + self.log()[-3000:]
        self.remote = json.loads(self.file.read_text())

    def log(self):
        f = self.data / "engine.log"
        return f.read_text(errors="replace") if f.exists() else (self.folder / "console.log").read_text(errors="replace")

    def link(self, **k):
        return Remote(self.remote["server_port"], self.remote["server_password"], **k)

    def close(self, link):
        link("Shutdown")
        t = time.monotonic()
        try:
            code = self.p.wait(30)
            print(f"      closed in {time.monotonic() - t:.1f} s with code {code}")
            return code
        except subprocess.TimeoutExpired:
            self.p.kill()
            return "stuck"


def pixels(link, name, width=320):
    """A picture of a source, as rows of (r, g, b)."""
    png = base64.b64decode(link("GetSourceScreenshot", sourceName=name, imageFormat="png", imageWidth=width)["imageData"].split(",")[1])
    at, idat = 8, b""
    while at < len(png):
        n, kind = struct.unpack(">I4s", png[at:at + 8])
        body = png[at + 8:at + 8 + n]
        if kind == b"IHDR":
            w, h = struct.unpack(">II", body[:8])
        if kind == b"IDAT":
            idat += body
        at += n + 12
    raw, line, rows = zlib.decompress(idat), w * 3, []
    before = bytearray(line)
    for y in range(h):
        kind, row = raw[y * (line + 1)], bytearray(raw[y * (line + 1) + 1:(y + 1) * (line + 1)])
        for x in range(line):
            a, b, c = row[x - 3] if x > 2 else 0, before[x], before[x - 3] if x > 2 else 0
            if kind == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                add = a if pa <= pb and pa <= pc else b if pb <= pc else c
            else:
                add = (0, a, b, (a + b) // 2)[kind]
            row[x] = row[x] + add & 255
        rows.append([tuple(row[i:i + 3]) for i in range(0, line, 3)])
        before = row
    return rows


def size(jpeg):
    """The width and height of a whole JPEG, or None."""
    if jpeg[:2] != b"\xff\xd8" or jpeg[-2:] != b"\xff\xd9":
        return None
    at = 2
    while jpeg[at + 1] not in (0xC0, 0xC1, 0xC2):
        at += 2 + int.from_bytes(jpeg[at + 2:at + 4], "big")
    h, w = struct.unpack(">HH", jpeg[at + 5:at + 9])
    return w, h


def near(a, b, off=24):
    return all(abs(x - y) <= off for x, y in zip(a, b))


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class StandIn:
    """Takes one stream, as Twitch would, and keeps it in a file."""

    def __init__(self, ffmpeg, port, file):
        self.file = file
        self.p = subprocess.Popen([ffmpeg, "-v", "error", "-y", "-f", "flv", "-listen", "1", "-i", f"rtmp://127.0.0.1:{port}/app/{KEY}", "-c", "copy", str(file)], stdin=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        time.sleep(1.5)

    def kill(self):
        self.p.kill()
        self.p.wait()


# ----------------------------------------------------------------------- tests

RED, BLUE = 0xFF0000FF, 0xFFFF0000  # OBS writes colors as ABGR


def test_scenes(o):
    """The remote control, scenes and what is kept"""
    e = Program(o.engine, o.out / "scenes")
    try:
        Remote(e.remote["server_port"], "wrong")
        check(False, "a wrong password is refused")
    except Refused as r:
        check(r.code == 4009, "a wrong password is refused")
    c = e.link()
    v = c("GetVersion")
    check(v["relayEngine"] and v["obsVersion"][0].isdigit(), f"says what it is: OBS {v['obsVersion']}, engine {v['relayEngineVersion']}")
    check(c.code("GetNothing") == 204 and c.code("GetSceneItemList", sceneName="None") == 600 and c.code("SetInputMute") == 401, "unknown requests and names get OBS's codes")
    game = e.link()
    c("BroadcastCustomEvent", eventData={"names": ["Zoë", "B"], "from": "app"})
    check(all(l.saw("CustomEvent", names=["Zoë", "B"]) == {"names": ["Zoë", "B"], "from": "app"} for l in (game, c)), "passes word between programs")
    check(c.code("BroadcastCustomEvent", eventData="x") == 401 and c.code("BroadcastCustomEvent") == 401, "only when it is an object")
    c("CreateSceneCollection", sceneCollectionName="First: Test/1")
    c("CreateScene", sceneName="Red")
    c("CreateScene", sceneName="Blue")
    check(c.code("CreateScene", sceneName="Red") == 601, "a second scene by the same name is refused")
    c("CreateInput", sceneName="Red", inputName="Red Box", inputKind="color_source_v3", inputSettings={"color": RED, "width": 1280, "height": 720})
    box = c("CreateInput", sceneName="Blue", inputName="Blue Box", inputKind="color_source_v3", inputSettings={"color": BLUE, "width": 640, "height": 480})["sceneItemId"]
    c("SetSceneItemTransform", sceneName="Blue", sceneItemId=box, sceneItemTransform={
        "positionX": 640, "positionY": 0, "alignment": 5, "boundsType": "OBS_BOUNDS_SCALE_OUTER", "boundsAlignment": 0, "boundsWidth": 640, "boundsHeight": 360, "cropToBounds": True})
    c("CreateSceneItem", sceneName="Blue", sourceName="Red Box", sceneItemEnabled=False)
    c("RemoveScene", sceneName="Scene")
    c("SetInputSettings", inputName="Red Box", inputSettings={"width": 1279})
    told = game.saw("InputSettingsChanged", inputName="Red Box")
    check(told and told["inputSettings"]["width"] == 1279 and told["inputSettings"]["color"] == RED, "tells the others about an input's new settings")
    c("SetInputSettings", inputName="Red Box", inputSettings={"width": 1280})
    c("SetCurrentProgramScene", sceneName="Blue")
    check(c.saw("CurrentProgramSceneChanged", sceneName="Blue") is not None, "tells about a switch")
    time.sleep(0.5)
    p = pixels(c, "Blue")
    check(near(p[45][240], (0, 0, 255)) and near(p[45][100], (0, 0, 0)) and near(p[120][240], (0, 0, 0)), "a source is cropped to its box, and a hidden one is hidden")
    check(near(pixels(c, "Red")[90][160], (255, 0, 0)), "a scene off the air can be seen too")
    names = [s["sceneName"] for s in c("GetSceneList")["scenes"]]
    check(names == ["Blue", "Red"], f"the newest scene comes first: {names}")

    # Slow questions don't hold up a switch.
    slow = [c.ask("GetSourceScreenshot", sourceName="Blue", imageFormat="png") for _ in range(4)]
    t = time.monotonic()
    c("SetCurrentProgramScene", sceneName="Red")
    t = time.monotonic() - t
    for i in slow:
        c.answer(i)
    check(t < 0.25, f"a switch during four pictures took {t * 1000:.0f} ms")

    c("SetStreamServiceSettings", streamServiceType="rtmp_common", streamServiceSettings={"service": "Twitch", "key": KEY})
    check(c("GetStreamServiceSettings")["streamServiceSettings"]["key"] not in ("", KEY), "says that there is a stream key, not which")
    c("CreateSceneCollection", sceneCollectionName="Second")
    check(c("GetSceneCollectionList")["currentSceneCollectionName"] == "Second" and c.code("GetSceneItemList", sceneName="Blue") == 600, "a new collection starts empty")
    # The same names in two collections stay apart.
    c("CreateScene", sceneName="Red")
    c("CreateInput", sceneName="Red", inputName="Red Box", inputKind="color_source_v3", inputSettings={"color": BLUE})
    for _ in range(10):
        c("SetCurrentSceneCollection", sceneCollectionName="First: Test/1")
        c("SetCurrentSceneCollection", sceneCollectionName="Second")
    c("SetCurrentSceneCollection", sceneCollectionName="First: Test/1")
    inputs = sorted(i["inputName"] for i in c("GetInputList")["inputs"])
    check(inputs == ["Blue Box", "Red Box"] and c("GetInputSettings", inputName="Red Box")["inputSettings"]["color"] == RED, f"20 switches between collections keep them apart: {inputs}")

    c("Shutdown")
    until(lambda: not e.file.exists(), 10, 0.005)
    n = Program(o.engine, o.out / "scenes")
    check(e.p.wait(30) == 0 and n.p.poll() is None, "closes when asked, and another can start right behind it")
    check(n.close(n.link()) == 0 and not n.file.exists(), "the address file goes with it")
    written = b"".join(f.read_bytes() for f in e.folder.rglob("*") if f.is_file())
    check(KEY.encode() not in written, "the stream key is in no file")
    e = Program(o.engine, o.out / "scenes")
    c = e.link()
    item = c("GetSceneItemTransform", sceneName="Blue", sceneItemId=box)["sceneItemTransform"]
    check(c("GetCurrentProgramScene")["sceneName"] == "Red" and item["positionX"] == 640 and item["cropToBounds"] and item["boundsType"] == "OBS_BOUNDS_SCALE_OUTER", "opens with the scenes as they were")
    second = subprocess.run([str(o.engine), "--data", str(e.data), "--no-import"], capture_output=True, timeout=30)
    check(second.returncode == 3 and e.file.exists(), "a second copy on the same scenes gives up")
    e.p.kill()
    e.p.wait()
    e = Program(o.engine, o.out / "scenes")
    c = e.link()
    check(len(c("GetSceneList")["scenes"]) == 2, "starts again after a crash")
    e.close(c)


def test_preview(o):
    """Live pictures for the app"""
    e = Program(o.engine, o.out / "preview", fps=60)
    c = e.link()
    check({"StartPreview", "StopPreview"} <= set(c("GetVersion")["availableRequests"]), "says that it has live pictures")
    c("CreateScene", sceneName="Red")
    c("CreateScene", sceneName="Blue")
    c("CreateInput", sceneName="Red", inputName="Red Box", inputKind="color_source_v3", inputSettings={"color": RED, "width": 1280, "height": 720})
    c("CreateInput", sceneName="Blue", inputName="Blue Box", inputKind="color_source_v3", inputSettings={"color": BLUE, "width": 640, "height": 480})
    c("SetCurrentProgramScene", sceneName="Red")
    big, cam, slow = e.link(events=0), e.link(events=0), e.link(events=0)
    check(big.code("StartPreview", sourceName="None") == 600 and big.code("StartPreview", fps=0) == 402, "refuses a source it doesn't know, and nonsense")

    def rate(link, seconds=3):
        """Pictures a second, the longest wait in ms and the sizes, from now on."""
        with link.wake:
            link.pictures.clear()
        time.sleep(seconds)
        got = link.pictures[:]
        gaps = [b[0] - a[0] for a, b in zip(got, got[1:])]
        return len(got) / seconds, max(gaps, default=9) * 1000, {size(p) for _, p in got}

    t = time.monotonic()
    big("StartPreview", imageWidth=960, fps=30, imageCompressionQuality=80)
    check(time.monotonic() - t < 0.2 and until(lambda: big.pictures, 3, 0.01), f"the first picture is there after {(time.monotonic() - t) * 1000:.0f} ms")
    # An unlinked source shows as well, as a webcam in a scene off the air does.
    cam("StartPreview", sourceName="Blue Box", imageWidth=320, fps=15)
    slow.rest = 0.5
    slow("StartPreview", imageWidth=960, fps=30)
    fps, gap, sizes = rate(big)
    check(27 < fps < 32 and sizes == {(960, 540)}, f"the program: {fps:.1f} pictures a second, longest wait {gap:.0f} ms, {sizes}")
    fps, gap, sizes = rate(cam, 2)
    check(13 < fps < 17 and sizes == {(320, 240)}, f"a source: {fps:.1f} pictures a second, longest wait {gap:.0f} ms, {sizes}")
    times = []
    for _ in range(20):
        t = time.monotonic()
        c("GetSceneList")
        times.append(time.monotonic() - t)
    check(max(times) < 0.1, f"others still get their answers within {max(times) * 1000:.0f} ms")
    if o.ffmpeg_here:
        def color(link):
            with link.wake:
                link.pictures.clear()
                link.wake.wait_for(lambda: link.pictures, 5)
                jpeg = link.pictures[-1][1]
            return tuple(subprocess.run([o.ffmpeg, "-v", "error", "-i", "-", "-vf", "crop=2:2:20:20,scale=1:1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], input=jpeg, capture_output=True).stdout)
        check(near(color(big), (255, 0, 0)) and near(color(cam), (0, 0, 255)), "each shows its own picture, in the right colors")
        c("SetCurrentProgramScene", sceneName="Blue")
        check(until(lambda: near(color(big), (0, 0, 255)), 3), "the program's picture follows a switch")
        c("SetCurrentProgramScene", sceneName="Red")

    big("StartPreview", imageWidth=640, fps=10)
    time.sleep(0.3)
    fps, gap, sizes = rate(big, 2)
    check(8 < fps < 12 and sizes == {(640, 360)}, f"a second start replaces the first: {fps:.1f} a second, {sizes}")
    big("StopPreview")
    time.sleep(0.2)
    check(rate(big, 1)[0] == 0 and big.code("StopPreview") == 100, "stops when asked")
    c("SetInputSettings", inputName="Blue Box", inputSettings={"width": 200})
    check(until(lambda: size(cam.pictures[-1][1]) == (200, 480), 3), "keeps up when a source changes size")
    c("RemoveInput", inputName="Blue Box")
    time.sleep(0.5)
    check(rate(cam, 1)[0] == 0, "a removed source goes silent, also in a scene off the air")
    # OBS lets go of it when it next draws that scene.
    c("SetCurrentProgramScene", sceneName="Blue")
    check(until(lambda: c.code("GetInputSettings", inputName="Blue Box") == 600, 3), "and nothing holds on to it")
    cam("StartPreview", imageWidth=320, fps=30)
    c("CreateSceneCollection", sceneCollectionName="Second")
    c("SetCurrentSceneCollection", sceneCollectionName=next(n for n in c("GetSceneCollectionList")["sceneCollections"] if n != "Second"))
    check(rate(cam, 1)[0] > 25, "goes on through a change of collection")
    for _ in range(15):  # hanging up in the middle, again and again
        x = e.link(events=0)
        x("StartPreview", imageWidth=960, fps=60)
        time.sleep(0.05)
        x.s.shutdown(socket.SHUT_RDWR)
    late = time.monotonic() - slow.pictures[-1][0]
    check(len(slow.pictures) > 5 and late < 1.5 and cam.code("GetStats") == 100, f"a slow program only gets fewer pictures ({len(slow.pictures)}), and hanging up harms nobody")
    t = time.monotonic()
    check(e.close(c) == 0 and time.monotonic() - t < 4, "closes while pictures are going out")


def flashes(o, file):
    """When the picture turns white and when the beep starts, in seconds."""
    def raw(*args):
        return subprocess.run([o.ffmpeg, "-v", "error", "-i", str(file), *args, "-"], capture_output=True, check=True).stdout
    probe = subprocess.run([o.ffmpeg, "-i", str(file)], capture_output=True, text=True).stderr
    start = float(probe.split("start: ")[1].split(",")[0]) if "start: " in probe else 0
    # Both against the file's own clock, gaps filled.
    video = raw("-map", "0:v:0", "-vf", "fps=240:start_time=0,scale=2:2,format=gray", "-f", "rawvideo")
    sound = struct.unpack
    pcm = raw("-map", "0:a:0", "-af", "aresample=48000:async=1:first_pts=0", "-ac", "1", "-f", "s16le")
    v = [video[i] for i in range(0, len(video), 4)]
    white = [i / 240 for i in range(1, len(v)) if v[i] > 128 >= v[i - 1]]
    n = 48  # one millisecond
    loud = [max(map(abs, sound(f"<{n}h", pcm[i:i + n * 2]))) > 3000 for i in range(0, len(pcm) - n * 2, n * 2)]
    beeps = [i / 1000 for i in range(200, len(loud)) if loud[i] and not any(loud[i - 200:i])]
    return white, beeps, start


def in_step(o, file, what, least):
    # OBS's video player starts its sound up to 80 ms off, so this only finds
    # larger mistakes. With OBS's own sync test sources (test/test-input) in its
    # place, a recording is a steady 13 ms off; OBS Studio's own, -31 to 6 ms.
    white, beeps, _ = flashes(o, file)
    offs = []
    for w in white:
        b = min(beeps, key=lambda b: abs(b - w), default=None)
        if b is not None and abs(b - w) < 0.4:
            offs.append((b - w) * 1000)
    offs.sort()
    ok = len(offs) >= least and max(abs(offs[0]), abs(offs[-1])) < 100
    check(ok, f"{what}: sound and picture in step ({len(offs)} flashes, sound {offs[0]:+.0f} to {offs[-1]:+.0f} ms)" if offs else f"{what}: sound and picture in step (no flashes found: {len(white)} white, {len(beeps)} beeps)")


def flash_scene(o, c):
    clip = o.out / "flash.mkv"
    if not clip.exists():
        subprocess.run([o.ffmpeg, "-v", "error", "-y", "-f", "lavfi", "-i", "color=black:s=640x360:r=60:d=60,drawbox=c=white:t=fill:enable='lt(mod(t\\,1)\\,0.1)'",
                        "-f", "lavfi", "-i", "aevalsrc='if(lt(mod(t\\,1)\\,0.1)\\,0.6*sin(2*PI*1000*t)\\,0)':s=48000:d=60", "-c:v", "libx264", "-preset", "ultrafast", "-g", "60", "-pix_fmt", "yuv420p", "-c:a", "pcm_s16le", str(clip)], check=True)
    item = c("CreateInput", sceneName="Scene", inputName="Flash", inputKind="ffmpeg_source", inputSettings={"is_local_file": True, "local_file": str(clip), "looping": True})["sceneItemId"]
    c("SetSceneItemTransform", sceneName="Scene", sceneItemId=item, sceneItemTransform={"boundsType": "OBS_BOUNDS_STRETCH", "boundsWidth": 1280, "boundsHeight": 720, "positionX": 0, "positionY": 0})
    check(until(lambda: c("GetMediaInputStatus", inputName="Flash")["mediaState"] == "OBS_MEDIA_STATE_PLAYING", 10), "plays a video with sound")


def test_live(o):
    """Going live, recording and clips at once, and a short outage"""
    e = Program(o.engine, o.out / "live", fps=60)
    c = e.link(events=0xFFF | 1 << 16)
    flash_scene(o, c)
    check(until(lambda: any(max(ch[1] for ch in i["inputLevelsMul"]) > 0.2 for n, d in c.events if n == "InputVolumeMeters" for i in d["inputs"]), 5), "sends sound levels")
    check(c.code("StartStream") == 604, "won't go live without a stream key")
    port = free_port()
    server = StandIn(o.ffmpeg, port, o.out / "live" / "part1.flv")
    c("SetStreamServiceSettings", streamServiceType="rtmp_custom", streamServiceSettings={"server": f"rtmp://127.0.0.1:{port}/app", "key": KEY})
    c("StartStream")
    check(until(lambda: c("GetStreamStatus")["outputActive"], 15), "goes live")
    check(c("GetStreamStatus")["outputEncoder"] in ("nvidia", "software"), "encoder: " + c("GetStreamStatus")["outputEncoder"])
    check(c.code("Shutdown") == 500, "won't close while live")
    check(c.code("SetVideoSettings", baseWidth=640) == 500, "keeps the picture's size while live")
    c("StartReplayBuffer")
    check(c("ToggleRecord")["outputActive"], "records at the same time")
    check(c.saw("RecordStateChanged", outputState="OBS_WEBSOCKET_OUTPUT_STARTED") is not None, "says that it records")
    time.sleep(12)
    c("SaveReplayBuffer")
    clip = c.saw("ReplayBufferSaved")
    check(clip and os.path.getsize(clip["savedReplayPath"]) > 10000, "saves a clip")
    server.kill()
    check(until(lambda: c("GetStreamStatus")["outputReconnecting"], 15), "notices an outage")
    check(c("GetStreamStatus")["outputActive"] and c("GetRecordStatus")["outputActive"], "still counts as live, and still records")
    server = StandIn(o.ffmpeg, port, o.out / "live" / "part2.flv")
    check(until(lambda: not c("GetStreamStatus")["outputReconnecting"], 40), "goes on by itself after the outage")
    check(c.saw("StreamStateChanged", outputState="OBS_WEBSOCKET_OUTPUT_RECONNECTED") is not None, "says so")
    time.sleep(8)
    done = c("StopRecord")["outputPath"]
    c("StopStream")
    c("StopReplayBuffer")
    check(until(lambda: not (c("GetStreamStatus")["outputActive"] or c("GetRecordStatus")["outputActive"] or c("GetReplayBufferStatus")["outputActive"]), 15), "stops everything")
    check(c("GetStreamStatus")["outputDuration"] == 0 and "outputError" not in c("GetStreamStatus"), "ends without an error")
    try:
        server.p.wait(10)
    except subprocess.TimeoutExpired:
        server.kill()
    s = c("GetStats")
    print(f"      frames missed: {s['renderSkippedFrames']} of {s['renderTotalFrames']} drawing, {s['outputSkippedFrames']} of {s['outputTotalFrames']} encoding")
    check(e.close(c) == 0, "closes")
    in_step(o, o.out / "live" / "part2.flv", "the stream", 4)
    in_step(o, done, "the recording", 12)
    in_step(o, clip["savedReplayPath"], "the clip", 6)
    check(KEY not in e.log(), "the stream key is not in the log")


def test_refused(o):
    """A server that hangs up, and one that isn't there"""
    e = Program(o.engine, o.out / "refused")
    c = e.link()
    port = free_port()
    c("SetStreamServiceSettings", streamServiceType="rtmp_custom", streamServiceSettings={"server": f"rtmp://127.0.0.1:{port}/app", "key": KEY})
    c("StartStream")
    gone = c.saw("StreamStateChanged", 60, outputState="OBS_WEBSOCKET_OUTPUT_STOPPED")
    check(gone and "can't be reached" in gone.get("outputError", ""), f"no server: {gone and gone.get('outputError')}")
    listener = socket.create_server(("127.0.0.1", port))

    def hang_up():
        while True:
            try:
                s, _ = listener.accept()
                s.recv(1024)
                s.close()
            except OSError:
                return
    threading.Thread(target=hang_up, daemon=True).start()
    c.events.clear()
    c("StartStream")
    gone = c.saw("StreamStateChanged", 60, outputState="OBS_WEBSOCKET_OUTPUT_STOPPED")
    check(gone and gone.get("outputError"), f"refused: {gone and gone.get('outputError')}")
    listener.close()
    check(e.close(c) == 0, "closes")


def test_parent(o):
    """Closes by itself once the app that started it is gone"""
    app = subprocess.Popen([sys.executable, "-c", "input()"], stdin=subprocess.PIPE)
    e = Program(o.engine, o.out / "parent", "--parent", str(app.pid))
    c = e.link()
    app.communicate(b"\n")
    time.sleep(12)
    check(e.p.poll() is None, "stays while a program is linked")
    c.s.shutdown(socket.SHUT_RDWR)
    try:
        check(e.p.wait(20) == 0, "closes when nobody is left")
    except subprocess.TimeoutExpired:
        check(False, "closes when nobody is left")
        e.p.kill()


def test_long(o):
    """An outage longer than OBS itself waits (2 minutes)"""
    e = Program(o.engine, o.out / "long")
    c = e.link()
    port = free_port()
    server = StandIn(o.ffmpeg, port, o.out / "long" / "part1.flv")
    c("SetStreamServiceSettings", streamServiceType="rtmp_custom", streamServiceSettings={"server": f"rtmp://127.0.0.1:{port}/app", "key": KEY})
    c("StartStream")
    until(lambda: c("GetStreamStatus")["outputActive"], 15)
    time.sleep(32)
    server.kill()
    time.sleep(75)
    s = c("GetStreamStatus")
    check(s["outputActive"] and s["outputReconnecting"] and s["outputDuration"] > 100000, "still trying after 75 seconds")
    server = StandIn(o.ffmpeg, port, o.out / "long" / "part2.flv")
    check(until(lambda: not c("GetStreamStatus")["outputReconnecting"], 20), "goes on within seconds of the end of the outage")
    c("StopStream")
    check(until(lambda: not c("GetStreamStatus")["outputActive"], 15), "stops")
    server.kill()
    check(e.close(c) == 0, "closes")


def test_windows(o):
    """Web pages, windows and devices on Windows"""
    e = Program(o.engine, o.out / "windows")
    c = e.link()
    kinds = c("GetInputKindList")["inputKinds"]
    for k in ["window_capture", "wasapi_process_output_capture", "dshow_input", "ffmpeg_source", "wasapi_input_capture", "wasapi_output_capture", "browser_source", "color_source_v3"]:
        check(k in kinds, f"has {k}")
    page = o.out / "windows" / "page.html"
    page.write_text("<body style='margin:0;background:transparent'><div style='width:640px;height:720px;background:#00ff00'></div><script>setTimeout(()=>document.querySelector('div').style.background='#ff00ff',3000)</script>")
    c("CreateInput", sceneName="Scene", inputName="Page", inputKind="browser_source", inputSettings={"is_local_file": True, "local_file": str(page), "width": 1280, "height": 720, "css": ""})
    ok = until(lambda: c.looks("Scene", 80, 90, (255, 0, 255)), 30, 0.5)
    check(ok and near(pixels(c, "Scene")[90][240], (0, 0, 0)), "shows a web page, see-through where it is empty, and its scripts run")
    title = f"Relay Test: {os.getpid()}"
    window = subprocess.Popen([sys.executable, "-c", f"import tkinter as t;w=t.Tk();w.title({title!r});w.geometry('640x360+40+40');w.configure(bg='#ff8000');w.mainloop()"])
    c("CreateScene", sceneName="Desk")
    c("CreateInput", sceneName="Desk", inputName="Window", inputKind="window_capture", inputSettings={"method": 2, "priority": 1, "cursor": False, "client_area": True})

    def find():
        rows = c("GetInputPropertiesListPropertyItems", inputName="Window", propertyName="window")["propertyItems"]
        return next((r["itemValue"] for r in rows if (r["itemValue"] or "").startswith(title.replace(":", "#3A"))), None)
    value = until(find, 20, 0.5)
    check(value, f"lists the open windows: {value}")
    if value:
        c("SetCurrentProgramScene", sceneName="Desk")
        for method, name in ((2, "Windows 10's way"), (1, "the old way")):
            c("SetInputSettings", inputName="Window", inputSettings={"window": value, "method": method})
            check(until(lambda: c.looks("Window", 80, 45, (255, 128, 0)), 15, 0.5), f"captures a window, {name}")
        c("CreateInput", sceneName="Desk", inputName="Sound", inputKind="wasapi_process_output_capture", inputSettings={"window": value, "priority": 1})
    for name, kind, field in (("Camera", "dshow_input", "video_device_id"), ("Mic", "wasapi_input_capture", "device_id"), ("PC", "wasapi_output_capture", "device_id")):
        c("CreateInput", sceneName="Desk", inputName=name, inputKind=kind, inputSettings={})
        rows = c("GetInputPropertiesListPropertyItems", inputName=name, propertyName=field)["propertyItems"]
        check(isinstance(rows, list), f"lists devices for {kind}: {len(rows)}")
    window.kill()
    time.sleep(2)
    check(len(c("GetSceneItemList", sceneName="Desk")["sceneItems"]) == 5, "goes on when the window closes")
    check(e.close(c) == 0, "closes")


def main():
    a = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    a.add_argument("engine", type=lambda p: pathlib.Path(p).resolve())
    a.add_argument("--ffmpeg", default="ffmpeg")
    a.add_argument("--out", type=lambda p: pathlib.Path(p).resolve(), default=pathlib.Path("build/test").resolve())
    a.add_argument("--only", help="scenes, preview, live, refused, parent, long or windows; the last two run only when named")
    o = a.parse_args()
    o.ffmpeg_here = shutil.which(o.ffmpeg)
    tests = {"scenes": test_scenes, "preview": test_preview, "live": test_live, "refused": test_refused, "parent": test_parent, "long": test_long, "windows": test_windows}
    for name in o.only.split(",") if o.only else ["scenes", "preview", "live", "refused", "parent"]:
        print(f"\n{tests[name].__doc__}", flush=True)
        shutil.rmtree(o.out / name, ignore_errors=True)
        (o.out / name).mkdir(parents=True)
        try:
            tests[name](o)
        except Exception as e:  # the others still run
            check(False, f"{name}: {type(e).__name__}: {e}")
        for p in Program.all:  # none is left behind by a failed test
            p.kill()
        Program.all.clear()
    print(f"\n{len(failures)} failed" if failures else "\nEverything passed")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
