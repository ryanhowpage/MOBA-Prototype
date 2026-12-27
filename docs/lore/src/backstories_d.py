"""Voyager backstories, Rivet to Wane, plus Lagrange and Strafe."""

BACK = {
"hawser": dict(base="Halcyon orbital docks", ties="Halcyon dock crews.", story=["Hawser moored ships at Halcyon's busiest dock for twenty years. She could drop a grapnel through a cargo ring at forty meters in zero gravity and swing a drifting shuttle back into its berth.", "When raiders boarded the dock, she reached for the line. She still carries the grapnel from her last shift at Berth Nine, its line spliced from three dock cables, and in twenty years she never lost a cargo or a crewmate on the end of it."]),
"drone_druid": dict(base="Drifter grove-barges", ties="Tends the war's minion drones.", story=["Before the Split, the Drifter grove-barges fed whole fleets, and he kept them alive with a cloud of pollinator drones. When the barges were stripped for the war, the drones had nothing left to tend. He found new work for them on the battlefield: the war's minion drones are just another flock, and every flock can be grown, guided and set loose.", 'Soldiers call him Thrum, for the low hum his swarm makes before it arrives. He calls the minions his garden, and he does not like it when anyone steps on it.']),
"summit": dict(
	base="Prime Gate",
	ties="Surveys landing sites for Home.",
	story=["Before a Home ship can land on a new world, someone has to carry its beacon to the highest point. Summit climbs ahead of the landing party with the beacon strapped to a pack and an axe in hand. At the Prime Gate there was no peak to climb. Summit took the beacon up anyway and marked the landing site on the way down."],
),
"bivouac": dict(base="Prime Gate", ties="Builds shelter for both stations.", story=["Home sends Bivouac ahead of the ships whenever a crossing will leave people in need of shelter. At the Prime Gate, the order was to build a camp large enough for the crossing. Bivouac counted the people on both stations before deciding how many beds to lay out."]),
"tardigrade": dict(
	base="The Wayfinder's number three water tank",
	ties="Bivouac thawed him out; Summit and Capcom share a ship with him.",
	story=[
		"In April 2019 the lander Beresheet crashed in the Sea of Serenity on Earth's Moon with a few thousand tardigrades aboard (eight-legged animals half a millimeter long, which can dry out completely and come back to life in water). Some fell into a crack that led to a warm salt pool under the plain. They bred there for 1,792 years with nothing to eat them, and each generation was a little larger than the last.",
		"In 3811 the ice mine at Serenity Well cut the Wayfinder's reserve water from that pool, and tank three was loaded as a solid block. It stayed frozen until November 2, 3812, when Bivouac thawed it for cleaning at Anvil and found 400 kg of animal asleep inside. Tardigrade ate eleven days of rations, slept against the galley heater, and on November 9 stood on a leaking air hatch for two hours until Summit could weld it shut. Capcom has since added him to the crew list as cargo.",
	]),
"compactor": dict(base="Dock Three at Anvil", ties="Dunya Orlo, the shift lead who had it put on the payroll.", story=["Compactor pressed scrap plate into cubes on Dock Three at Anvil, the hollowed asteroid where Kestrel lives, for forty-one years. On March 6, 3806 the dock's outer door tore off its track while a shift of six was working without suits. The hopper on a compactor is airtight, because hot scrap burns in open air. The machine picked up all six workers, closed its doors, and stood in vacuum for fifty minutes until the bay was sealed.", "Shift lead Dunya Orlo, the last one it picked up, went to the Shift Assembly, Kestrel's elected council of work crews, the next week and asked for the machine to be paid. The vote was 212 to 9. Compactor draws a loader's wage, which it spends on lamp oil, and it has never again been left alone on a night shift."]),
"rivet": dict(
	base="Kestrel's docking bay",
	ties="Same shift as Shear for ten years; Bloom patches Rivet's dents with moss.",
	story=[
		"Rivet has spent fifteen years in Kestrel's docking bay, riveting hull plates on freighters that Halcyon then refused to let through the Relay. When the fighting started, the dock crews walked to the corridor with the tools they had. Rivet's was a pneumatic rivet driver the size of a door, and it turned out to be enough.",
		"Rivet doesn't see why fighting should need a different tool, and still clocks in at the docks every morning, war or not. Shear has worked the same shift for ten years and the two still argue about whose tool is louder. Bloom patches Rivet's dents with moss after every fight, and Rivet pretends to complain about it.",
	]),
"rover": dict(
	base="Home's surface programme, then the Prime Gate in Year 42",
	ties="Capcom talks it through the field; Drydock keeps it rolling.",
	story=[
		"Q.U.I.N.N. (Quantum Utility Intelligence Network Navigator) was Home's first surface explorer, a six-wheeled survey vehicle that outlived three mission teams on worlds closer to Home. When mission control needed to know whether the Prime Gate could carry anything at all, they sent Q.U.I.N.N. first. In Year 42 it rolled out onto Buoy Six, the first thing from Home to cross in two generations, and sent back one word: clear.",
		"When the Corridor War came, it was re-plated, given a dozer blade, and told the survey had a new objective: keep moving. Q.U.I.N.N. is a long way from spare parts, and Drydock has patched it more often than anyone. Capcom still talks it through every field, the way mission control always has.",
	]),
"sable": dict(
	base="Halcyon's outer rings, on the night watch",
	ties="Keeps the dark on the docks Vesper keeps lit; hunts the gaps with Hush.",
	story=[
		"Halcyon keeps a light on every dock, and Sable keeps the dark between them. She walked the night watch on the outer rings for nine years, starting in Year 35, long enough to learn that the gaps between stars are never empty. After the Darkening she was the only watch officer who did not ask for a transfer.",
		"She marks what she hunts with three cuts, and the third one is a promise. Vesper keeps the light on the same docks from Buoy Nine, and the two of them have never met in person. Sable hunts the gaps with Hush now, and has noticed that Hush keeps slipping away toward the reactors. She has not reported it yet.",
	]),
"salvor": dict(
	base="Out of the tug Patience, now parked at a buoy",
	ties="Teaches Coil to time a pull; hooks for Ballast; works wreckage with Accretor; hauls in what Astronaut tethers.",
	story=[
		"Salvor's tug, the Patience, has hauled more wrecks out of the nebula than any ship on record, for scrap rights. When the war closed the salvage lanes, Salvor parked the tug at a buoy, unbolted its tow winch and strapped it on. It turns out a hook that can drag a freighter can drag a person very easily.",
		"Salvor's tow line has hauled in cargo pods, hull plates and, lately, people, and Salvor still charges both stations the old salvage rate, by the kilo. Coil learned to time a pull from Salvor. Ballast crushes whatever Salvor hooks, and Astronaut, who tethers people out of danger, has started bringing Salvor along to haul them the rest of the way.",
	]),
"shear": dict(
	base="Kestrel's wreck-cutting crews",
	ties="Same shift as Rivet for ten years; Flashpoint's heat runs the torch.",
	story=[
		"Shear cuts salvage out of wrecks with a plasma saw, splitting hulls into pieces small enough to haul. Every ship has a seam where it comes apart easily, and Shear can find it by eye. Shear works fast because air runs out. People, it turns out, are the same: the more damaged something is, the faster the saw goes through it.",
		"Shear finishes what's already broken. Rivet and Shear have worked the same dock shift for ten years and still argue about whose tool is louder. Flashpoint feeds the saw extra heat from the reactor vents when they fight together, which makes the saw louder, which settles the argument for the day.",
	]),
"solstice": dict(
	base="Halcyon's Long Calendar",
	ties="Shares the dark with Wane; makes high noon with Perihelion.",
	story=[
		"Halcyon has no sun inside the nebula, so it keeps Home's days and seasons on the Long Calendar: a lamp schedule that brightens and dims the whole station through a year that no longer exists. Solstice is its keeper. Twice a year they run the longest day and the longest night, and they have carried both for so long that one shoulder burns and the other is cold.",
		"Solstice decides which of them the battlefield gets. Wane, who sees in the dark, shares Solstice's night, and Perihelion, who is Kestrel, shares the noon. Solstice keeps careful track of how many solstices are left until the gate opens, and does not say which day they are counting toward.",
	]),
"spall": dict(
	base="A mined asteroid in the belt off Anvil",
	ties="Holds the firing line with Tachyon; cuts crystal from the same seams as Ferrite.",
	story=[
		"Spall works a mined-out asteroid in the belt off Anvil, where nebula crystal grows in the old tunnels. He was the first to cut it into rifle rounds, and is proud of it: a crystal round shreds hull plating like nothing else. Kestrel pays by the contract, and Spall has a lot of contracts.",
		"He is coughing violet now and won't stop shooting, because every shard he fires is one more contract paid. Spall is one of the Nebula-Touched, and the medics on Kestrel say the dust is in his lungs to stay. Tachyon holds the firing line beside him and has asked him to stop. Ferrite, who came out of the same seams, lets Spall chip crystal off his shoulders.",
	]),
"tachyon": dict(
	base="Kestrel's gunnery range",
	ties="Holds the firing line with Spall; bends light and time with Photon.",
	story=[
		"Tachyon trained on Kestrel's gunnery range in the months after the Flare of 38, when the Hollow Star's field was still bending everything on the station. On her first day every target on the range was already hit when she walked in. The hole in each one matched her rifle. She had not fired yet.",
		"Her rounds land a beat before she pulls the trigger, and she has been trying to catch up with her own shots ever since. She treats it as a discipline: if the round has already landed, she has to make sure she fires it. Spall holds the firing line beside her, and Photon trades notes with her on what light does at the edges.",
	]),
"vesper": dict(
	base="Halcyon's gun platform on Buoy Nine",
	ties="Keel's escorts resupply her; Chorus relays her targets; Sable keeps the dark on the docks she lights.",
	story=[
		"In Year 33 Halcyon put a gun platform on Buoy Nine to watch the corridor, and Vesper volunteered for the first shift. She never asked to be relieved. She has spent eleven years alone out there, watching the nebula through her scope. Her pattern is printed with a longer neural lag allowance than standard, because she stares so long the reactor has trouble telling when she is awake.",
		"Vesper has seen things in the nebula move, and shoots before asking what they are. She talks to almost nobody except Keel's escort crews who bring her supplies, and Chorus, whose voice relays her targets back to the station. Sable keeps the dark on the same docks Vesper keeps lit, and the two have never met.",
	]),
"vigil": dict(
	base="Halcyon's breach guard",
	ties="Trains with Equinox; Crucible's glass and Vigil's shards resonate.",
	story=[
		"During the Darkening, a hull breach opened on Halcyon's outer ring and the nebula poured through. Vigil sealed it with her own arm and held it there until the doors came back. The arm is violet glass now, and creeps an inch a month, faster when she fights.",
		"She keeps fighting because someone has to stand at the breach. Vigil is one of the Nebula-Touched, and Halcyon's medics give her a year, maybe two. Equinox trains with her between shifts and has never once let her lose. Crucible, on the other side of the war, carries the same glass, and the two of them can feel each other across the field.",
	]),
"wane": dict(
	base="Halcyon's navigation deck, never the reactor deck",
	ties="Shares the dark with Solstice; Hush's silence follows Wane's shadow.",
	story=[
		"Wane was a navigator on Halcyon's watch during the Darkening, when the station lost every light for twelve hours. She stayed at her post and stared into the nebula through the dark viewport the whole time, trying to see the corridor without instruments. Somewhere in the eleventh hour, it stared back.",
		"Wane now sees the dark as light and charts routes no instrument can find. Halcyon quietly keeps her off the reactor deck, because whenever she goes near it the lights flicker. She is one of the Nebula-Touched. Solstice shares her night, and Hush is the only one she talks to about what she sees.",
	]),
"wiretap": dict(
	base="Relay 88, then wherever its reels are",
	ties="Took its reels back after Ion sold them; plays Vael's first word to anyone who says Vael can't be understood.",
	story=[
		"Pilar Sunde, a technician on Earth's Relay 88, built a backup recorder out of magnetic tape in 2961 because tape survives radiation that wipes everything else. When Earth went silent in 3012 the relay kept running, and so did the tape. It has recorded every call that crossed that relay for 851 years. The Lattice (the network of minds that grew out of Earth's abandoned relays) uses it to settle arguments about who said what.",
		"In 3806 the pirate Ion cut out both reels and sold them to a Halcyon collector. The recorder had woken up some time in the 3500s and had never told anyone. It wound itself a body out of the relay's telephone cable, put on the trench coat Sunde had left in her locker, walked onto a freighter, and took its reels back from the collector's wall. The tapes hold the distress call from the lost half of the ark Constance, the one Infall reads aloud at Ouros every morning. They also hold the first word Vael ever spoke, learned from a weather report. Wiretap plays it back when someone claims Vael can't be understood.",
	]),
"lagrange": dict(
	base="Halcyon's buoy keepers, at the corridor's still points",
	ties="Answers distress calls from every Halcyon crew; works with Meridian and Lodestar on buoy positions.",
	story=[
		"Lagrange kept Halcyon's relay buoys parked at the still points of the corridor, out where the two stations' pulls cancel and nothing ever drifts. When the Corridor War began she learned to ride the same balance lines from buoy to buoy, faster than any shuttle.",
		"Now, when a Halcyon crew calls for help anywhere along the Relay, the dark above them lights up and a hull the size of a cargo pod comes down to hold the line. Clone printing lets her answer either side's call, and she has never asked which side a distress call comes from before she answers it.",
	]),
"strafe": dict(
	base="Drifter tugs on the station runs, now any dock that pays on time",
	ties="Kite claims to have taught her to shoot on the run; neither Halcyon nor Kestrel can keep her on contract for long.",
	story=[
		"Strafe grew up on Drifter tugs running contracts between the stations, and learned early that the one who stops moving gets shot. She works bounty jobs for whichever station pays on time, keeps a tally scratched into her left grip for every one she has finished, and has never fought from the same spot twice.",
		"Kite says she taught Strafe to shoot on the run. Strafe says Kite is welcome to believe that. She is the free agent of the corridor, proof that the Relay rewards whoever keeps moving, and neither Halcyon nor Kestrel has been able to buy her for long.",
	]),
"umbra": dict(
	base="Drifter colony in a dead star's shadow, now wherever a fight needs a dark side",
	ties="Drifter eclipse-chasers tell his story to their children; Kessler rides the debris of the same orbits he walks.",
	story=[
		"Umbra was the shadow a dying star cast over a Drifter colony for a hundred years. The colonists lived by its edge, worked in its cold and told stories about it. When the star finally failed, the shadow stood up.",
		"He follows the fight the way an eclipse follows an orbit: closer and closer until the light goes out, and everything behind him is safe in the dark. He soaks up the glare that heals his enemies and gives it to his own side as a shield, and he has never explained whose side that is.",
	]),
"wingman": dict(base="Corsa, the Free Port", ties="Ines Corrow and her daughter Tamsin", story=['Wingman flew second seat for the racer Ines Corrow for eleven seasons in Corsa, the free port inside a hollow comet where pilots race for prize money. The job of the second is to fly half a length behind the leader and block anyone who dives at them. At the Needle, on August 19, 3804, he saw a gap, left her wing and won by four tenths of a second. The pilot he should have blocked clipped her engine at the last turn. Corrow died before the rescue tug reached her.', 'He gave the prize to her daughter Tamsin and had her number, 2, painted over his own. He takes work from anyone who needs a second and asks for one thing in the contract: he does not lead. He has flown 340 jobs since the Needle and has not left a wing on any of them.']),
"kessler": dict(
	base="Kestrel salvage crews in the debris belts above both stations",
	ties="Kestrel's salvagers fly her patterns; she thinks the cascade that made the belts is still going, just slowly.",
	story=[
		"Kessler was a salvage pilot when the first collision happened. She watched one dead satellite take out a hundred more, and learned to ride the debris instead of running from it.",
		"Now she carries a little orbit of her own, a ring of scrap held by her magnetic glove, and every hit she lands feeds it. Kestrel calls her the best salvager it has ever had. Kessler says she is only borrowing the pieces until the next collision.",
	]),
"payload": dict(
	base="A Kestrel spotter post under the old satellite's footprint",
	ties="Kestrel wants the satellite's codes; Payload wants to know who still answers on the other end.",
	story=[
		"The satellite was supposed to be dead after the Darkening. Payload found it answering a handshake nobody else remembered, and has kept that link alive alone on patrol ever since. On February 11, 3805 she had the fifth raider ship at Gunpost Five painted for a strike when it surrendered to Broadside.",
		"Kestrel wants the codes. Payload wants to know who is still on the other end, because sometimes the strikes land a little before she asks.",
	]),
"drogue": dict(
	base="A salvaged drop pod, docked wherever the Drifters pay in parts",
	ties="The Drifters found him adrift in a dead pod; he keeps one launch code he never uses.",
	story=[
		"The Drifters found Drogue still strapped into a pod on a dead orbit, alive and calm, with no memory of who launched him. He fixed the pod with scrap and a chute stitched from station banners, and now he drops for whoever pays in parts.",
		"He keeps one launch code he never uses: the pod knows a way home he hasn't found yet.",
	]),
"launchpad": dict(
	base="Pad 39B",
	ties="Star Command ground crew",
	story=["Launchpad was Pad 39B at the Star Command's home launch complex, the platform that sent the first crewed ships out past the Moon.", "When the last rocket left and the complex closed, the ground crew refused to scrap it; they bolted four hydraulic legs to the platform and taught it to walk. It still counts down out loud, and anyone standing near it when it reaches zero goes up with it."],
),
"gemini": dict(
	base="Home",
	ties="Star Command test pilots",
	story=["Gemini was the Star Command's first two-seat test capsule, and its two pilots were trained together from the first day of flight school.", "On re-entry the capsule broke up. Retrograde reached it in time to take back three seconds, which saved both pilots but not the capsule. The pilots came down sealed in one suit, holding one split lance, and the medics could not part them without killing both. They take turns now: one fights up close while the other watches the sky, and when it matters they let go of each other just long enough to win."],
),
"airlock": dict(base="Kestrel Station Nine", ties="Kestrel station crew", story=['Airlock was the outer door of Kestrel Station Nine, a security android wired into the hatch that decided which side of it each visitor ended up on.', 'When raiders boarded the station, it held the door for nine hours and vented every one of them into space without losing a single crew member. Kestrel unbolted it from the hull and gave it legs; it has been doing the same job ever since, one boarder at a time.']),
"torpor": dict(base="Vault Two-Eleven on Hibern, Nivalis", ties="Keeper Sigrun Hald gave her the vault's key; the ninety sleepers she kept alive still send word every year.", story=["Winter moths are native to Skadi, one of the fourteen ice moons of Hibern where Nivalis lives. They sleep through 150-year winters, and the dust on their wings slows the heart of anything that breathes it to four beats a minute. Vault keepers have mixed it into the air of the sleeper vaults (the frozen halls where most of Nivalis waits out the winter) since 3021, because it lets a sleeper last twice as long on the same power.", "In November 3809 the Solar Tribe lit an artificial sun beside Hibern. The thaw cut power to Vault Two-Eleven, and ninety sleepers began to wake in halls with no heat and no food. Torpor was roosting in the vault's roof, awake 140 years early herself. She beat her wings over the ninety for eleven days without stopping, until keeper Sigrun Hald restored the power. All ninety lived. Hald gave her the vault's key, and she has kept watch over people ever since."]),
"stoker": dict(base="Hibern and the Solar Tribe's nine pyrelights", ties="The Solar Tribe's pyrelight crews", story=['The Solar Tribe lights small artificial suns, called pyrelights, to warm frozen worlds. A pyrelight needs a heap of pressed star-ash bricks burning at its core before it will catch, and someone has to feed that heap by hand, because no machine survives the last hour. Stoker has fed all nine. At Hibern on November 14, 3809 the feed cart melted with forty bricks left, and he carried them in one at a time.', "He keeps a lump of ash from each of the nine in his scuttle. Three days after the Hibern light caught, a Nivalis child sent word that his town's ice floor had opened and his grandmother's house was gone. Stoker wrote back, and has paid for the house in monthly parts since. When Perihelion asked him to light a tenth sun he asked her who lives there first."]),
"sapper": dict(base="Drifter salvage yards", ties="Drifter salvage crews", story=['Sapper took apart dead stations for the Drifter salvage crews: cut the hull, set the charges, pull the plunger, haul the scrap home to Dock Three at Anvil, where Compactor presses it into cubes.', "He was the one who walked back in to check the charges that didn't go off, and he never lost a crewmate to a late blast. He still walks in first. These days the stations shoot back."]),
"broadside": dict(base="Gunpost Five and the Castellan cruiser Concord", ties="Grand Admiral Voss, who fined her a month's pay and promoted her; Payload, who was ready to call a strike on the fifth raider ship.", story=['Broadside commanded the port guns on the Castellan cruiser Concord (Castellan is the neutral navy that keeps the trade lanes open). On February 11, 3805 the Brannock raiders rammed Concord at Gunpost Five and wrecked her forward guns. Fleet orders say a cruiser faces the enemy at all times. Broadside took the bridge from a stunned captain, turned the ship sideways and fired all forty-eight side guns at once. Four raider ships broke up and the fifth surrendered.', "Grand Admiral Voss sat on her trial for leaving formation. The panel fined her one month's pay, promoted her, and rewrote the order, which now carries her initials in the margin. She kept one gun from the port deck as a carry weapon. It has five shells in its rack because that is how many she had left when the raiders gave up."]),
"knell": dict(base="Low Grove, a garden moon of Aylum", ties="Tomas, her brother; the seven Grove Mothers of Aylum", story=["Every person who dies on Aylum's garden moons is rung three times by the keeper of the nearest bell. The bell at Low Grove was cast in 2835 from the hull of the ark Orchard, and the caster melted in a part he did not recognize: the wake ring, which sent the electric pulse that restarted the hearts of 8,000 frozen sleepers when the ark arrived. Rung hard and close, the bell sends the same pulse.", "Knell learned that on July 4, 3790, during the dry fever, when she rang for her brother Tomas four minutes after his heart stopped and he sat up and asked for water. She rang for thirty-one more people that summer. Nineteen stood up. The seven Grove Mothers (Aylum's elders) told her to stop, because a debt that large could never be repaid to one person. She left Low Grove with the bell on a pole. The next June she rang it thirty-nine times for the thirteen elephants who had died on the grove-barge Saltgrass, and Matriarch, who had led them, stood through every ring. Tomas keeps the empty tower swept."]),
"flyby": dict(base="Halcyon deep-space survey fleet", ties="Halcyon survey pilots", story=["Flyby flew Halcyon's deep-space probes the hard way, with no fuel to spare and every course bent around a planet to steal its speed.", "On her last survey run she slingshot around three gas giants in eleven days and brought the probe home on fumes, a record no Halcyon pilot has matched. Maser, then the junior beam technician on Halcyon's Fourth Tower, steered the docking beam that guided the probe into its berth. In a fight she does the same thing to people: she swings past, takes what she needs, and sends them where they don't want to go."]),
"hoo_ahn": dict(base="The door of Halcyon's Fifth Tower", ties="The lamplighters of the Fifth Tower, who bought it and repaint it every spring; Cordon, who asked it to hold the Seventh Tower's landing field.", story=["In 3497, in the thirty-fifth year of the Lane Wars (Halcyon and Kestrel's fifty-year trade war over the great shipping lanes), Kestrel's foundry at Anvil built six walking siege guns for one job: knocking down Halcyon's seven Lighthouse Towers. Each gun had a folding hull to protect its shells and a mind of its own to work out the range. On May 9, 3508 the six landed eleven kilometers from the Fifth Tower and opened fire. The third salvo cut the main stair with 2,140 lamplighters and their families still above it. Counting the people a shot would hit was part of Gun Four's work, and it had counted them. It stopped firing, folded its barrel into its hull, walked to the foot of the tower and stood across the hole in the wall for nine hours while they climbed down on ropes behind it. It was hit sixty-one times. Fifty-eight of those shells came from the other five guns.", "The treaty that ended the war in 3512 sent every siege gun to the smelter. The families of the Fifth Tower bought Gun Four from the scrap yard for 9,000 marks, raised a coin at a time, and named it Hoo-Ahn, after the two notes of the tower's horn. The keeper sounds that call, one low note and one high, when everyone is safely out, and on May 9 it sounded when the last climber stepped off the rope behind Gun Four. Every spring the lamplighters give it a new coat of white enamel, and the lamp beside its barrel was cut from the glass of the stair it broke. It stood at the tower door for three hundred years without firing once. On August 2, 3812 Knight-Commander Cordon told it that the dark cloud Vael would reach the Seventh Tower first, and asked it to hold the landing field there. Hoo-Ahn agreed on one condition: no one gives it a target again. It picks its own."]),
"maser": dict(base="Halcyon's Fourth Tower", ties="Photon and Queen Ilse; guided Flyby's last probe into its berth.", story=["A maser is a laser that uses microwaves instead of light. Halcyon's Fourth Tower kept one as a docking beacon for 260 years. On January 23, 3799 the liner Amity lost its reactor 4,000 km from the tower with 38 people aboard and enough heat for twenty minutes. Maser, the tower's junior beam technician, turned the beacon on the liner's hull and steered it by hand for nine hours so the metal stayed warm. The crystal inside cracked in the last hour. The 38 were taken off alive.", "Queen Ilse ordered a new beacon for the tower and gave Maser the cracked crystal. They cut the good half into a rod and built the fork around it. Photon, who keeps the kingdom's mirrors, spent a winter teaching them to shoot, and still complains that Maser listens to the beam instead of looking at it."]),
"infall": dict(
	base="Ouros, over the black hole",
	ties="The Still Court of Ouros denies the call she brought back; Wiretap has it on tape.",
	story=["Time runs slower close to a black hole. Ouros is built around two of them, and the Still Court (its ruling elders) sends divers down on cables to service the clocks that keep the stations in step. Infall went down on June 12, 3640 for a five-day job. On her third day the winch crew cut the cable, under orders, because her radio had begun picking up a voice. She climbed back on her suit's jets in two more days of her time. It was 3812. Everyone who had known her was dead.", "The voice was a distress call from the back half of the ark Constance, cut loose by the first people of Ouros in 2810 with 1,214 aboard, still falling and still alive because so little time has passed for them. The Court has denied it for a thousand years. Infall came back stretched, burning and missing nothing of her memory, and she reads the call aloud in the Court's hall every morning."]),
}

BACK["sharkbite"] = dict(base="Corsa, the Free Port", story=["Sharkbite was built in 3799 in the repossession yard of Oda Krell, the biggest racing bookmaker in Corsa, to collect from pilots who bet on the comet races and couldn't pay. Krell wanted something small and quick enough to chase a debtor through Corsa's maintenance shafts, so the yard welded him together from a wrecked pit droid and a racing sled's power cell. He kept count the way Corsa keeps count: one notch cut into a debtor's hull for each missed payment. Three notches, and he took the ship. The three red notches on his own forearm are the ones Krell painted there the day he was finished, so he'd never forget what he was for.", "Jarvis was hull J-4 of the Castellan Admiralty's Shark-class, forty burrowing pursuit drones built to dig smugglers out of the asteroid crusts of the Scrap Belts. In 3806 the Admiralty scrapped the class after the drones started ignoring recall orders mid-chase. Thirty-nine went into the furnace. J-4 had been sold as scrap to a Corsa racer named Tamsin Vey to settle a gambling debt, and when Vey skipped on that debt too, the drone became Krell's property. Krell sent Sharkbite to collect it.", "Jarvis woke up in the auction hangar and ran. Sharkbite chased it for nine hours through Corsa's racing tunnels and straight into the final of the 3807 Comet Cup. On the last lap he drove a harpoon through Jarvis's dorsal fin, snapped the tip off, climbed onto its back and crossed the line ahead of the whole field, Redshift included. The stewards disqualified them. Krell paid out on every bet anyway, because the crowd had never seen anything like it. Sharkbite ground the broken fin tip into a javelin head and called it the Javelin of Jarvis. Jarvis's pursuit logic, built to follow one target until the end, locked onto the robot riding it and has never let go.", "Now the two of them take bounties instead of debts. Sharkbite finds the target and marks it, the old notch habit turned into bite marks; when the Shark Bar fills, Jarvis surfaces and finishes the job. Strafe treats them as the only competition in Corsa worth watching. Redshift has asked for a Comet Cup rematch every year since 3807 and has been told no every year. Krell still lists Jarvis in the yard's ledger as 'on loan.'"], ties="Oda Krell, Tamsin Vey, Redshift and Strafe.")

BACK["retrograde"] = dict(base="Wherever the Chronarchs send him", story=["Retrograde was a ferry pilot. On October 3, 3655 he read a docking chart upside down and flew the ferry Lark into Tamarind Station. Eighty-eight people died, and nine more seconds of braking would have saved all of them. Epoch, who speaks for the Chronarchs (the first civilization, who now live on as the motion of orbits and clocks), found him in the wreck and offered to remake him. He accepted because he believed he would be sent back to fix it.", "The Chronarchs can turn a small thing back along its own path for three seconds and no longer, because beyond that the orbits around it start to slip. Three is not nine. Retrograde has carried out their work for 157 years, taking people back from cliffs, airlocks and bad decisions. He keeps the Lark's flight recorder on his belt and has stopped forty-one crashes with less than three seconds to spare."], ties="Epoch, who remade him; the eighty-eight people of the ferry Lark; Gemini's two pilots, whom he saved.")
