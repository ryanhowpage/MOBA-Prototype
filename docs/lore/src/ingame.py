"""In-game story text that build.py --sync-data writes into data/<voyager>.tres:
story roles and one-line lore updates. Backstories come from backstories_*.py."""

STORY_ROLES = {
	"astronaut": "Narrator",
	"cordon": "Main character",
	"flashpoint": "Main character",
	"beepis": "Main character",
	"lumen": "Main character",
	"null": "Main character",
	"strafe": "The free agent",
}

LORE = {
	"astronaut": "The first person to come through the relay from the Home side, and the one telling this story. His field log says one thing on every page: home is waiting. He catalogs nebula samples for the trip back and fights only to keep people alive long enough to make it. Nobody has told him the relay can carry only one station's people.",
	"cordon": "Swore to protect Halcyon's colonists before the station was stranded. When Cordon seals off a corridor, nothing gets through, and lately Cordon has started asking why Kestrel's children don't count as colonists too.",
	"flashpoint": "Kept Kestrel's reactor from melting down for six years by venting the excess. The crew started calling them Flashpoint after the third time the vents caught fire. Since the Darkening the reactor runs hotter every month, and Flashpoint thinks something in the nebula is pulling on it.",
	"beepis": "Runs the relay corridor solo, carrying parts and messages for whichever station pays. Every station dockhand knows Beepis by the three-note beep the courier's ship sends on approach, and by the railgun that follows it if anyone shoots first. Beepis never opens a package, not even the one Capcom paid for in Year 43.",
	"lumen": "A medical intelligence with thousands of running copies. Both stations print Lumen units, and every one of them believes it is the original. Lately the copies have started to disagree about the night the crew voted to split.",
	"null": "Nobody has seen Null without the helmet, and no station registered their pattern, yet it is on file at both. They step through the dark as if it were a door, and whenever the Prime Gate stirs, Null is already there.",
}
