# Ryan's Relay: lore consistency review

Contradictions and loose ends found across the in-game lore, bonds, README, primer, the concept dossier page and the Lagrange design, with their fixes. Reviewed 30 November 2026 against `beta/nebula-touched`; Ryan approved the fixes the same day and the in-game ones shipped on DEV (see the DEV patch notes).

| # | Area | Conflict | Sources | Fix | Status |
| --- | --- | --- | --- | --- | --- |
| C1 | Home arrivals | Astronaut is "the first person to come through the relay from the home side", but Capcom and Q.U.I.N.N. are also from Home. | In-game lore: Astronaut, Capcom, Q.U.I.N.N. | Canon order: Q.U.I.N.N. crosses first, uncrewed (Year 42); Astronaut is the first person (Year 43); Capcom follows him. Capcom's lore now says Capcom followed Astronaut through the gate. | Fixed on DEV |
| C2 | Who knows the gate's limit | Astronaut's line says nobody has told him the relay carries only one station. Capcom ran Home's mission desk and would know. | In-game lore: Astronaut, Capcom | Made into a story hook: Capcom knows and is keeping it from him (Capcom's backstory). | Fixed in the bible |
| C3 | Two stars | Corona's in-game line says the star is "dead" and at the nebula's heart. The concept dossier says she logs flares from "the dim sun beyond the nebula". | In-game lore: Corona. Concept page: Corona | Both exist: the Hollow Star (a magnetar, the dead star's core, at the heart) and the Pale Sun (the living star outside). Corona bottled a Hollow Star flare. | Fixed in the bible; concept page marked superseded |
| C4 | Vesper's posting | In-game: eleven years alone on Halcyon's outer gun platform. Concept page: on Buoy Nine for two years. | In-game lore: Vesper. Concept page: Vesper | Eleven years (since Year 33), and the platform is on Buoy Nine. | Fixed in the bible; concept page marked superseded |
| C5 | Keel's ship | In-game: the escort ship was lost in the nebula. Concept page: Keel still runs the escort. Bond Homeward Escort: Keel flew the first escort for the visitor from Home. | In-game lore: Keel. Concept page: Keel. Bond: Homeward Escort | The Steadfast escorted Astronaut in from the gate in Year 43 and was lost on the way back. All in-game text fits. | Fixed in the bible; concept page marked superseded |
| C6 | Rivet's tenure | In-game: fifteen years in the docking bay. Concept page: twenty years. | In-game lore: Rivet. Concept page: Rivet | Fifteen years. | Fixed in the bible; concept page marked superseded |
| C7 | Monolith's origin | In-game: a derelict station's core that walked to Kestrel. Concept page: an older core buried in Kestrel's ore rock. | In-game lore: Monolith. Concept page: Monolith | Merged: the derelict is the First Station, buried in Anvil before the colony came. | Fixed in the bible |
| C8 | Lagrange's color | Lagrange is Halcyon (cyan), but her lore said the dark above a crew "lights up amber", which is Kestrel's color. | data/lagrange.tres, Lagrange design PDF | "amber" removed: the dark simply lights up (in the caller's team color). | Fixed on DEV |
| C9 | Days and nights on a station | Equinox ("days when night and day are the same length") and Solstice (longest day and night) need a sun cycle, but Halcyon sits inside a dark nebula. | In-game lore: Equinox, Solstice | Halcyon's Long Calendar: a lamp schedule that keeps Home's days and seasons. | Fixed in the bible |
| C10 | A desert in space | Mirage kept a relay station "on the desert rim of the corridor". | In-game lore: Mirage | The Glare: a hot, sun-facing rock on the corridor rim. | Fixed in the bible |
| C11 | The third team | The Delta has three teams, but the setting has two stations. | README, primer | On The Delta the third side is a Drifter crew printing its own Voyagers. | Fixed in the bible |
| C12 | Twin Suns bond | The bond called Corona and Flashpoint "Kestrel's two solar mages". Flashpoint is a reactor technician, not a solar mage. Four bonds (Twin Suns, Cutting Heat, Photosynthesis, Shipwright's Shift) also said attack damage and ability power instead of KIN and NRG. | data/synergies/*.tres | Twin Suns now reads "Kestrel's star-watcher and reactor venter burn brighter together"; the four bonds say KIN and NRG. | Fixed on DEV |
| C13 | Chorus as comms officer | Duet and Harmonic Repair call Chorus "the comms officer", but Chorus is an AI array. | Bonds: Duet, Harmonic Repair | Canon: Chorus holds the comms officer post, the first AI to do so. | Fixed in the bible |
| C14 | Same ability name on two Voyagers | Seven core abilities shared a name with another Voyager's: Broadcast (Cadence R, Chorus R), Ram (Parsec Q, Q.U.I.N.N. Q), Tow Cable (Keel Q, Q.U.I.N.N. E), Fade (Mirage E, Null E), Frost Shell (Comet W, Rime E), Step (Equinox E, Sable E), Afterburn (Cinder passive, Kite W). About 30 talent names also repeat; those are left as they are. | data/<voyager>.tres | Renamed the newer of each pair (display names and the text that mentions them; keys, icons, sounds, saves and bot data use Q/W/E/R and are unchanged): Cadence R Open Channel (talents Long Channel, Far Channel), Q.U.I.N.N. Q Dozer Push, Q.U.I.N.N. E Winch Line, Mirage E Heat Fade, Comet W Coma Shell, Sable E Night Step, Kite W Boost Pack. | Fixed on DEV |
| C15 | Titles that name mechanics | 17 titles were mechanic labels from the design form (Pickups, Reflect, Entangled, Supply Drops and so on), while the rest are roles or epithets. | Voyager select, dossier | New titles in the next table. | Fixed on DEV |
| C16 | Home or home | "home" meant Earth in some lines and the idea of home in others: Astronaut's title "Visitor from home", Goobler "sent out from home", Orrery "the home system", bond Homeward Escort "the visitor from home". | In-game lore and bonds | Home is capitalized when it means Earth or its mission: Visitor from Home, sent out from Home, the Home system, the visitor from Home. | Fixed on DEV |
| C17 | Out-of-date concept page | The concept dossier page (champion-lore/index.html) uses old ability names (Phase Hop, Escort Burn, Magnet Grab, Repel, Displacement, Regrowth), old bond rules (Bloom with Ballast, Glass's mark for Null, Keel resetting Vesper's Overclock), and says "champions" and "Dark Relay". | /mnt/project-files/champion-lore/index.html | A banner at the top now marks it superseded and points to the world bible. | Fixed (project file) |
| C18 | Primer wording | The primer says every Voyager has "a home station (Halcyon, Kestrel, or Drifter)", leaving out Home, and calls them champions. | Ryan's Relay primer, page 14 | Next primer edition: add Home and say Voyagers. The primer is a PDF without a source file in the project, so it is not edited here. | Open: next primer edition |
| C19 | Pronouns | 17 Voyagers have no stated pronoun in any lore (Ballast, Beepis, Bloom, Breach, Capcom, Coil, Cordon, Equinox, Glass, Hush, Kite, Mirage, Rime, Rivet, Salvor, Shear, Solstice). | All lore sources | This bible uses they or the name. Ryan can assign pronouns if he wants them. | Open: Ryan's choice |
| C20 | Too many couriers | Beepis, Cinder and Redshift are all Drifter couriers, and Perihelion flies a courier run. | In-game lore | Tied together: the Courier Ring, with Cinder and Redshift as rivals and Beepis as its senior pilot. | Fixed in the bible |
| C21 | Two ice-haulers | Comet and Oort are both "Drifter ice-haulers". | In-game lore | Oort taught Comet to haul. | Fixed in the bible |
| C22 | Lyra rename | Checked for leftover references to Lyra in lore and data. | Repo search | None outside the rename notes. Cadence is clean. | Nothing to fix |

## Title changes (applied)

Titles should be a role or an epithet, never a mechanic name.

| Voyager | Old title | New title |
| --- | --- | --- |
| Accretor | Pickups | The Gathering Orbit |
| Albedo | Reflect | The Polished Sail |
| Ansible | Entangled | The Paired Signal |
| Cadence | Signal Chords | Signal-keeper |
| Capcom | Supply Drops | Voice of mission control |
| Cinder | Burn Trails | The White-Hot Courier |
| Magnetar | Field Lines | The Collapsed Star |
| Meridian | Routes | Chief cartographer |
| Mirage | Decoys | Keeper of the Glare |
| Oort | Icebelt | The Icebelt Hauler |
| Orrery | Planets | The Wound Model |
| Perihelion | Closest pass | The Sun-Grazer |
| Photon | Mirror Array | Lighthouse keeper |
| Quasar | Charge Beam | The Hungry Core |
| Q.U.I.N.N. | Momentum | Home's first explorer |
| Solstice | Day and Night | Keeper of the Long Calendar |
| Tachyon | Pre-fire | The Early Shot |
