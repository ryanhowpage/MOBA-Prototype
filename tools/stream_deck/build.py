#!/usr/bin/env python3
"""Writes the plugin's manifest and key pictures from the list below, then
packs com.relaymoba.stream.streamDeckPlugin with Elgato's own tool.
Needs Node, and `npm i @elgato/cli` in the folder given as the first argument."""
import json, pathlib, subprocess, sys
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
PLUGIN = HERE / "com.relaymoba.stream.sdPlugin"
IMG = PLUGIN / "img"
VERSION = "1.6.0.0"

# id, name, tooltip. The order is the order in the Stream Deck list.
ACTIONS = [
    ("match", "Match", "Your Voyager and score while you play."),
    ("live", "Go Live", "Hold for a second to go live, or to end the stream. Shows how long you have been live."),
    ("hide", "Hide Screen", "Covers the whole picture at once. Press again to go back."),
    ("clip", "Save Clip", "Saves the last 30 seconds of a match."),
    ("record", "Record", "Starts or stops recording."),
    ("mic", "Mic", "Turns your microphone on or off for viewers."),
    ("game", "Game Sound", "Turns the game's sound on or off for viewers."),
    ("step", "Next Step", "Ticks off the current step on the development scenes."),
    ("starting", "Starting Soon", "Shows the Starting Soon scene."),
    ("gameplay", "Gameplay", "Shows the Gameplay scene."),
    ("claude", "Claude Big", "Shows the Claude window large, with your camera and chat beside it."),
    ("both", "Claude + Demo", "Shows Claude and your demo side by side."),
    ("demo", "Demo Big", "Shows your demo large, with Claude beside it."),
    ("tools", "Design Tools", "Shows Relay Design Tools large, with your camera and chat beside it."),
    ("break", "Break", "Shows the Break scene."),
    ("ending", "Ending", "Shows the Ending scene."),
    # For The Relay Spectator (core/caster_deck.gd), while a match is open in it.
    ("castauto", "Auto Camera", "The Relay Spectator: the camera follows the biggest fight by itself."),
    ("castfight", "Go To Fight", "The Relay Spectator: goes to the fight that is forming."),
    ("castkill", "Replay Kill", "The Relay Spectator: shows the last kill again on the broadcast."),
    ("castrecent", "Replay 10s", "The Relay Spectator: shows the last 10 seconds again on the broadcast."),
    ("castspeed", "Replay Speed", "The Relay Spectator: replays at 0.25x, 0.5x or 1x."),
    ("castback", "Back To Live", "The Relay Spectator: ends a replay."),
    ("castclean", "Clean Shot", "The Relay Spectator: hides every panel, or brings them back."),
    ("castteam", "Team Stats", "The Relay Spectator: each team's gold, towers, damage and objectives. Press again to put it away."),
    ("castplayer", "Player Card", "The Relay Spectator: a card for the player you picked. Press again to put it away."),
    ("castduel", "Head To Head", "The Relay Spectator: the player you picked against a second one. Press again to put it away."),
    ("castdamage", "Damage", "The Relay Spectator: every player's damage to Voyagers. Press again to put it away."),
    ("castgold", "Gold Story", "The Relay Spectator: the gold lead over the whole match. Press again to put it away."),
    ("castsources", "Gold Sources", "The Relay Spectator: where each team's gold came from. Press again to put it away."),
    ("caststandings", "Standings", "The Relay Spectator: the tournament's standings, full screen. Press again to go back."),
    ("castcam1", "Camera 1", "The Relay Spectator: goes to your first saved camera."),
    ("castcam2", "Camera 2", "The Relay Spectator: goes to your second saved camera."),
    ("castcam3", "Camera 3", "The Relay Spectator: goes to your third saved camera."),
    ("castcam4", "Camera 4", "The Relay Spectator: goes to your fourth saved camera."),
]


def main():
    icons = json.loads(subprocess.check_output(["node", "-e", "process.stdout.write(JSON.stringify(require('./icons.js')))"], cwd=PLUGIN))
    resting = json.loads(subprocess.check_output(["node", "-e", "const f = require('./face.js'); process.stdout.write(JSON.stringify(Object.fromEntries(Object.keys(f.NAMES).map(k => [k, [f.NAMES[k], f.svg(k)]]))))"], cwd=PLUGIN))
    assert {k: v[0] for k, v in resting.items()} == {k: n for k, n, _ in ACTIONS}, "the names here and in face.js differ"
    IMG.mkdir(exist_ok=True)
    for key, *_ in ACTIONS:
        shape = icons[key]
        (IMG / f"{key}-list.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="22 10 100 100"><g fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" stroke-linejoin="round">{shape}</g></svg>\n')
        (IMG / f"{key}.svg").write_text(resting[key][1] + "\n")
    logo = Image.open(HERE.parents[1] / "launcher/stream/art/app-icon.png").convert("RGBA")
    for size, name in ((256, "plugin"), (512, "plugin@2x")):
        logo.resize((size, size), Image.LANCZOS).save(IMG / f"{name}.png")
    (IMG / "category.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="22 10 100 100"><g fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" stroke-linejoin="round">{icons["live"]}</g></svg>\n')
    manifest = {
        "$schema": "https://schemas.elgato.com/streamdeck/plugins/manifest.json",
        "UUID": "com.relaymoba.stream", "Name": "Relay Stream", "Version": VERSION, "Author": "Relay",
        "Description": "Runs your stream of The Relay from your Stream Deck. Works with The Relay Spectator on the same PC, for playing and for casting.",
        "Category": "Relay Stream", "CategoryIcon": "img/category", "Icon": "img/plugin",
        "CodePath": "plugin.js", "Nodejs": {"Version": "24"}, "SDKVersion": 2,
        "Software": {"MinimumVersion": "7.1"}, "OS": [{"Platform": "windows", "MinimumVersion": "10"}],
        "Actions": [{"UUID": f"com.relaymoba.stream.{k}", "Name": n, "Tooltip": t, "Icon": f"img/{k}-list",
                     "Controllers": ["Keypad"], "DisableAutomaticStates": True, "UserTitleEnabled": False, "SupportedInMultiActions": k != "match",
                     "States": [{"Image": f"img/{k}"}]} for k, n, t in ACTIONS],
    }
    (PLUGIN / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    out = HERE / "build"
    out.mkdir(exist_ok=True)
    cli = pathlib.Path(sys.argv[1]).resolve() / "node_modules/.bin/streamdeck"
    subprocess.check_call([cli, "pack", str(PLUGIN), "--output", str(out), "--force"])


if __name__ == "__main__":
    main()
