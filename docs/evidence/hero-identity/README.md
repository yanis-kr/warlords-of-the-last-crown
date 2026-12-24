# Hero portrait audit · #764

![Resolver matrix](matrix.png)

Chromium contact sheet of Godot ArtAssets.hero_portrait results at native size. These are representative name/class combinations, including alternate classes for coverage. This is a fixture, not a campaign screenshot or physical-device test.

- Tavern.NAMES preserves the original ordered Human and legacy Orc pools. Presentation is character metadata. It costs no random draw. Rowan in the guided scenario uses the same entry. The six named founders and their collision suffixes share the founder catalog.
- New offers, recruits and named founders carry portrait_variant in their existing dictionaries. Snapshot serialization, death and resurrection carry the same data. Old active, pending, offered and fallen records resolve lazily from saved names without modifying the snapshot. Unknown names and exhausted Candidate N slots retain the original class art. Explicit Orc context selects the legacy class set.
- ArtAssets owns the only bust lookup, including callers through HeroPresentation. This covers Tavern, HUD, split, exchange, settlement tabs, management, details, kingdom history, power, level and revival notices, New Day and attack confirmation. Class-only enemy scouting never discloses a personal face. Battle reports use text and troop illustrations. Guide examples are static. Missing Human art leaves the face empty. The previous atlas could silently contradict the identity.
- Original Warlord, Warden and Ranger busts remain. The matching alternate busts use the same costumes and framing. See assets/raven_crown/portraits/manifest.json for generation sources and license.
- TerrainBoard uses mounted class markers for the viewer’s lead hero and a generic opposing marker. The Warden is helmeted. The Warlord has a visible beard and the hooded Ranger reads as feminine at source scale. Mounted variants remain a separate art task. Enemy markers must preserve scouting privacy.
