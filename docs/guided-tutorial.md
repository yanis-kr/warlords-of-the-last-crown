# Guided Tutorial

The rules are in [TAD 37.3](TAD.md#373-guided-tutorial-644-741-897-955). This page says where things are.

| File | What it does |
| --- | --- |
| `scripts/core/guided_scenario.gd` | The campaign of the lesson and the list of steps |
| `scripts/core/guided_tutorial.gd` | Which step is reached, back to the beginning of a step, leaving and resuming |
| `scripts/ui/guided_lesson.gd` | What to tap next, read from the screen the player is on, and the words for it |
| `scripts/ui/guided_tutorial_bar.gd` | The card: step, instruction, Next, Exit |
| `scripts/ui/guided_coach.gd` | The ring, the arrow and the shown tap |
| `scripts/ui/main.gd`, `_guided_*` | Connects them |

**A new step** needs a row in `STEPS`, its result in `GuidedTutorial.reached()` and what to tap in `GuidedLesson`. A step ends when the campaign has reached the result, so `reached()` only looks at the campaign.

**The way through the lesson (#741)** is a loop around the castle: the chest, the patrol, the Dragon Lair, where Mara falls and comes back (#955), the Eagle Nest, the Mercenary Camp and the Free Riders, then the city, the exchange and the merge with Rowan, the five places that improve a hero, the Sword and a rival castle, then back west for the Ring, the four obelisks, the dig and the Ancient Forge (#897). The burial site lies in the dark when the last obelisk is read, so the lesson shows Burial Site and then `DIG_ROAD`, from where the site is seen. `EXILE` is a rival hero in a far corner, so that taking the castle does not end the campaign. Three armies take part: `army()` is the one with the first hero, `vanguard()` Mara's and `ally()` Rowan's while they go their own ways. Mara's troops are chosen so that she falls at any luck and leaves one or two Dragons; `guided_acceptance.gd` checks that again when unit values change. A new kind of place that improves a hero belongs in `PLACES` as well; a test fails when it is missing. The patrol stands two squares or more from the way to the chest, because guards stop everyone who passes next to them.

**A new or changed screen** that the lesson passes through needs its button in `GuidedLesson`. A screen without a part in the lesson is closed by Next.

**Tests**: `tests/guided_acceptance.gd` (steps), `tests/guided_ui_acceptance.gd` (Next only on four screen sizes, the first three steps by hand, leaving, troops given away, open questions, stray taps), `tests/web/guided-lesson.spec.cjs` (iPhone) and `tests/web/platforms/lesson.spec.cjs` (iPad, desktop, Android Chrome).
