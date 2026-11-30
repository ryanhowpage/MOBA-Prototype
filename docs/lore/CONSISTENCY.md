# Ryan's Relay: lore consistency review

Contradictions and loose ends found across the in-game lore, bonds, README, primer, the concept dossier page and the Lagrange design, with proposed fixes. Reviewed 30 November 2026 against `beta/nebula-touched`. Rows marked "Yes" change in-game text and wait for Ryan's okay; nothing in the game has been changed.

| # | Area | Conflict | Sources | Proposed fix | In-game change |
| --- | --- | --- | --- | --- | --- |
| C1 | Home arrivals | Astronaut is "the first person to come through the relay from the home side", but Capcom and Rover are also from Home. | In-game lore: Astronaut, Capcom, Rover | Canon order: Rover crosses first, uncrewed (Year 42); Astronaut is the first person (Year 43); Capcom follows him. All three lines already fit. Optional: add "followed Astronaut through the gate" to Capcom's line. | Optional |
| C2 | Who knows the gate's limit | Astronaut's line says nobody has told him the relay carries only one station. Capcom ran Home's mission desk and would know. | In-game lore: Astronaut, Capcom | Make it a story hook: Capcom knows and is keeping it from him (now in Capcom's backstory). No text change. | No |
| C3 | Two stars | Corona's in-game line says the star is "dead" and at the nebula's heart. The concept dossier says she logs flares from "the dim sun beyond the nebula". | In-game lore: Corona. Concept page: Corona | Both exist: the Hollow Star (a magnetar, the dead star's core, at the heart) and the Pale Sun (the living star outside). Corona bottled a Hollow Star flare. Update the concept page. | No |
| C4 | Vesper's posting | In-game: eleven years alone on Halcyon's outer gun platform. Concept page: on Buoy Nine for two years. | In-game lore: Vesper. Concept page: Vesper | Eleven years (since Year 33), and the platform is on Buoy Nine. Update the concept page. | No |
| C5 | Keel's ship | In-game: the escort ship was lost in the nebula. Concept page: Keel still runs the escort. Bond Homeward Escort: Keel flew the first escort for the visitor from home. | In-game lore: Keel. Concept page: Keel. Bond: Homeward Escort | The Steadfast escorted Astronaut in from the gate in Year 43 and was lost on the way back. All in-game text fits. Update the concept page. | No |
| C6 | Rivet's tenure | In-game: fifteen years in the docking bay. Concept page: twenty years. | In-game lore: Rivet. Concept page: Rivet | Fifteen years. Update the concept page. | No |
| C7 | Monolith's origin | In-game: a derelict station's core that walked to Kestrel. Concept page: an older core buried in Kestrel's ore rock. | In-game lore: Monolith. Concept page: Monolith | Merge: the derelict is the First Station, buried in Anvil before the colony came. No text change. | No |
| C8 | Lagrange's colour | Lagrange is Halcyon (cyan), but her design PDF says the dark above a crew "lights up amber", which is Kestrel's colour. | Lagrange design PDF, lore row | Change to "lights up" (team colour) before Lagrange is built. Fixed in this bible's entry. | Before build |
| C9 | Days and nights on a station | Equinox ("days when night and day are the same length") and Solstice (longest day and night) need a sun cycle, but Halcyon sits inside a dark nebula. | In-game lore: Equinox, Solstice | Halcyon's Long Calendar: a lamp schedule that keeps Home's days and seasons. No text change. | No |
| C10 | A desert in space | Mirage kept a relay station "on the desert rim of the corridor". | In-game lore: Mirage | The Glare: a hot, sun-facing rock on the corridor rim. No text change. | No |
| C11 | The third team | The Delta has three teams, but the setting has two stations. | README, primer | On The Delta the third side is a Drifter crew printing its own Voyagers. No text change. | No |
| C12 | Twin Suns bond | The bond calls Corona and Flashpoint "Kestrel's two solar mages". Flashpoint is a reactor technician, not a solar mage. | data/synergies/twin_suns.tres | Suggested: "Kestrel's star-watcher and reactor venter burn brighter together". | Yes (bond text) |
| C13 | Chorus as comms officer | Duet and Harmonic Repair call Chorus "the comms officer", but Chorus is an AI array. | Bonds: Duet, Harmonic Repair | Canon: Chorus holds the comms officer post, the first AI to do so. No text change. | No |
| C14 | Same ability name on two Voyagers | Seven core abilities share a name with another Voyager's: Broadcast (Cadence R, Chorus R), Ram (Parsec Q, Rover Q), Tow Cable (Keel Q, Rover E), Fade (Mirage E, Null E), Frost Shell (Comet W, Rime E), Step (Equinox E, Sable E), Afterburn (Cinder passive, Kite W). About 30 talent names also repeat or match a core ability. | data/<voyager>.tres | Suggested renames for the newer of each pair: Cadence R Broadcast > Full Chorus; Rover Q Ram > Dozer Push; Rover E Tow Cable > Winch Line; Mirage E Fade > Heat Fade; Comet W Frost Shell > Coma Shell; Sable E Step > Night Step; Kite W Afterburn > Boost Pack. | Yes (kit text) |
| C15 | Titles that name mechanics | 17 titles are mechanic labels from the design form (Pickups, Reflect, Entangled, Supply Drops and so on), while the rest are roles or epithets. | Voyager select, dossier | Proposed replacements in the next table. | Yes (titles) |
| C16 | Home or home | "home" means Earth in some lines and the idea of home in others: Astronaut's title "Visitor from home", Goobler "sent out from home", Orrery "the home system", bond Homeward Escort "the visitor from home". | In-game lore and bonds | Capitalise Home when it means Earth or its mission: Visitor from Home, sent out from Home, the Home system, the visitor from Home. | Yes (capitalisation) |
| C17 | Out-of-date concept page | The concept dossier page (champion-lore/index.html) uses old ability names (Phase Hop, Escort Burn, Magnet Grab, Repel, Displacement, Regrowth), old bond rules (Bloom with Ballast, Glass's mark for Null, Keel resetting Vesper's Overclock), and says "champions" and "Dark Relay". | /mnt/project-files/champion-lore/index.html | Mark it superseded by this bible, or regenerate it from VOYAGERS.md. | No (project file) |
| C18 | Primer wording | The primer says every Voyager has "a home station (Halcyon, Kestrel, or Drifter)", leaving out Home, and calls them champions. | Ryan's Relay primer, page 14 | Next edition: add Home and say Voyagers. | No (doc) |
| C19 | Pronouns | 17 Voyagers have no stated pronoun in any lore (Ballast, Beepis, Bloom, Breach, Capcom, Coil, Cordon, Equinox, Glass, Hush, Kite, Mirage, Rime, Rivet, Salvor, Shear, Solstice). The concept page used "they" for Breach and avoided pronouns for the rest. | All lore sources | This bible uses they or the name. Ryan can assign pronouns if he wants them. | No |
| C20 | Too many couriers | Beepis, Cinder and Redshift are all Drifter couriers, and Perihelion flies a courier run. | In-game lore | Tie them together: the Courier Ring, with Cinder and Redshift as rivals and Beepis as its senior pilot. No text change. | No |
| C21 | Two ice-haulers | Comet and Oort are both "Drifter ice-haulers". | In-game lore | Oort taught Comet to haul. No text change. | No |
| C22 | Lyra rename | Checked for leftover references to Lyra in lore and data. | Repo search | None outside the rename notes. Cadence is clean. | No |

## Proposed titles

Titles should be a role or an epithet, never a mechanic name.

| Voyager | Current title | Proposed title |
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
| Rover | Momentum | Home's first explorer |
| Solstice | Day and Night | Keeper of the Long Calendar |
| Tachyon | Pre-fire | The Early Shot |
