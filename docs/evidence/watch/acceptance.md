# Watchtower engine acceptance · #755

Use [the UI contract](../../watchtowers.md) for #759. The original snapshot branch and the single-sentry commands recorded in the transition README are obsolete. The tower layer stays absent in older saves. The engine branch is for combined integration under A1, not a separate deployment.

## Reproduction

Use Godot 4.7.2 headless, separate APPDATA and XDG_DATA_HOME per concurrent process. Run the normal tests/test_runner.gd for regression coverage. Run tests/watch_benchmark.gd with arguments after -- in the order layout, first seat, difficulty (0 Easy through 2 Hard), seed, day cap. For example

    godot --headless --script tests/watch_benchmark.gd -- standard 1 2 42 15

Each invocation emits a pair. [All compact results](towers.jsonl) include exact inputs. Both arms use identical new terrain, protected approaches, resources and initial seats. The control removes tower interaction, including the stop on the tower itself. This isolates interaction on the new geography. These are AI campaigns with each kingdom at the same difficulty. This short sample measures early use and routing. It cannot rank human difficulty, estimate win rates or separate seat effects from seed and difficulty.

| Engine | Road steps / walking steps | Completed | Capped |
|---|---|---|---|
| Control | 5276 / 7642 (69.0%) | XS Crown day 13 | 9 |
| Watches | 5625 / 8015 (70.2%) | XS Crown day 14, generated Small Steel day 20 | 8 |

Zero monitored rejections and zero failed turns. Audit covers construction, hiring, recruitment, assaults, field and neutral attacks and tower transfers. 31 surveys added 2720 explored squares at entry across kingdoms, before ordinary arrival sight updates. Both XS cases added zero at entry because those approaches were already scouted. 34 postings and eight assaults (all Hard) produced 61 delivered sightings. For 13 subsequent assaults by a previously reported kingdom the last notice arrived the same day six times and 1–4 days earlier seven times. This measures kingdom pairs and can include another army from the same kingdom. A sighting does not guarantee timely defense. Easy XS had 26 reports total. Check density and readability on phones during #759.

## Geometry and balance

On seeds 42 and 51829 compute Movement.reachable from each capital using ground units, the map's gate and spur access, no army or guardian blocking and 1200 movement units, then take minimum cost to any tower. Four internal units equal one MP.

| Layout | Count | Nearest costs by seat, seed 42 | Seed 51829 |
|---|---|---|---|
| XS | 2 | 29,29 | 29,29 |
| Small | 2 | 51,51 | 51,51 |
| Generated Small | 2 | 45,45 | 46,46 |
| Standard | 4 | 62,62,64,64 | 61,61,63,63 |
| Large | 7 | 57,42,42,42,42,57 | 44,44,51,51,44,44 |

Opposite river spurs use two bridge tiles plus the tower, costing 3 MP one way from the road. Mountain approaches cost 2 MP. Large has the largest spread (3.75 MP). Even the closest needs more than an opening infantry turn on that map. Extra Small has first-mover risk, mitigated by paired approaches and short survey range. Keep an eye on aggressive starts there.

In 500 Battle.resolve trials (seeds 0–499) with identical hero-free forces of 10 Spearmen and 5 Archers, defender wins for flat defense 0/1/2/3 were 225/335/436/480. Use +1, the smallest positive integral modifier. The prototype +2 was too strong in close fights. Larger force and terrain combinations remain playtest topics.

## Regression history

Prototype land towers covered a scripted route and conflicted with rebuilt terrain in save fixtures. Rebuilt footprints also dropped the approach map. Towers now branch away from through traffic and the footprint setter regenerates approach access. Both XS Steel starts and all 24 contested rush battles succeeded after the fix. The gold-only map comparator builds the same tower layer on the control map before comparing all terrain and sites. A new gold placement made a computer army bypass a nearby Library. It now prefers the cheaper nearby permanent upgrade when considering the loose-gold detour. The existing Library and gold checks both pass.

## Acceptance follow-up

The deterministic acceptance suite also checks empty-army surveying and repeated entry, posting and retrieving the last troop, and hostile capture followed by recapture and restaffing. For each of the five layouts and seeds 42 and 51829, it compares ground movement from every capital with all towers blocked against movement on the same generated terrain with towers open. All previously reachable non-tower tiles remain reachable within the 1200-unit budget. This checks that staffed towers do not become mandatory transit points in those samples; it does not compare the terrain before tower generation or establish that every objective was reachable in the first place.

The paired simulations above remain the available per-size routing and warning evidence; they are not seat-controlled experiments. The geometry table shows symmetric closest-tower costs on the two-player layouts in these seeds and up to 3.75 MP spread on Large. It does not establish the effect on win rates or rule out a material starting-seat disadvantage. Explicit simultaneous overlapping-visibility checks, objective reachability against a suitable pre-placement control, broader orientations and procedural seeds, AI objective priority, and seat-controlled simulations remain outstanding under #755. Further force and subjective balance work remains in #763; physical-device checks are tracked separately in #227.

## Remaining acceptance, 25 December 2026

Measured on the rules after #775 (neutral guards, wider view from a tower). `tests/watch_edges_acceptance.gd` keeps the short checks in the suite.

**Overlapping watches.** Two watches of one kingdom over the same road make one report for one army, with its last place and direction. Sight ends only when the last of them is gone, and the report survives both. Watches of two kingdoms each get their own report; the walker and the other kingdoms get none.

**Objectives before and after placement.** The control is the same generated map as it was before the towers were built. On 42 maps (8 Extra Small, 8 Small, 12 generated Small, 8 Standard, 6 Large; seeds 1, 7 to 12, 42, 977, 41073, 51829 and 900001 as far as each size used them), every city, hamlet, relic, fragment, camp, lair and the burial place can be reached from every capital, both before the towers and with every tower hostile and impassable. Only two maps have a longer way: generated Small with seed 42 (1 movement point more, two pairs) and seed 12 (2 points more, two pairs). The first player changes neither the map nor the towers.

**Distance to the nearest tower by seat.** Equal on 49 of 50 generated Small maps (seeds 1 to 50); seed 1 has a single tower that is 2 movement points nearer to one side. The spread is half a point on 12 Standard maps and 0.5 to 2.25 points on 6 Large maps.

**What a Hard rival does first.** A relic in sight comes before an empty watch, and an open enemy capital falls before the watch is visited. A detour to a watch is never longer than 3 squares, and an empty watch is surveyed once.

**Starting seat controlled.** [22 pairs of campaigns](seats.jsonl), Hard in every seat, with and without towers on the same map. Every seat of a map starts once: Extra Small, Small and generated Small on seeds 42 and 51829 to day 20, Standard on seed 42 to day 12, Large on seed 42 to day 10.

| Map | Pairs | Road share without / with | Steps per day without / with | Assaults | Sightings | Days from the last sighting to an attack | Army Power of the first / other seats, without | with | Won by first / other seat, without | with |
|---|---|---|---|---|---|---|---|---|---|---|
| Extra Small | 4 | 55% / 58% | 23 / 20 | 12 | 23 | 1, 6 | 129 / 175 | 164 / 121 | 1 / 2 | 2 / 2 |
| Small | 4 | 46% / 44% | 29 / 25 | 8 | 3 | 1, 1 | 457 / 226 | 297 / 165 | 0 / 0 | 1 / 0 |
| Generated Small | 4 | 69% / 57% | 28 / 28 | 5 | 13 | 0, 1, 1, 1, 2 | 338 / 320 | 415 / 318 | 0 / 1 | 0 / 0 |
| Standard | 4 | 81% / 81% | 75 / 75 | 22 | 26 | 0, 1, 1, 1, 1, 1, 2, 3, 4, 4, 4 | 296 / 333 | 255 / 244 | 0 / 0 | 0 / 0 |
| Large | 6 | 83% / 87% | 82 / 90 | 27 | 1 | none | 202 / 216 | 254 / 239 | 0 / 0 | 0 / 0 |

No command was rejected in either sample. In these 22 pairs the first seat's lead in Army Power was larger with towers in 13 and smaller in 9, so a further sample was played to look at that alone: [48 more pairs](seats-more.jsonl) on the two-player maps, seeds 101 to 108, Hard, day 20, each seat starting once. The first seat's share of both kingdoms' Army Power on the last day:

| Map | Pairs | Without towers | With towers | Mean change per pair (standard error) |
|---|---|---|---|---|
| Extra Small | 16 | 0.45 | 0.48 | +0.03 (0.08) |
| Small | 16 | 0.70 | 0.63 | -0.07 (0.06) |
| Generated Small | 16 | 0.58 | 0.72 | +0.14 (0.08) |
| All | 48 | 0.58 | 0.61 | +0.04 (0.04) |

Over all maps no effect of towers on the starting seat is established. On generated Small a moderate shift toward the first seat is possible: it is nearly two standard errors, one of three maps looked at. The first seat's advantage on Small exists without towers as well.

In the first sample 18 of 20 attacks with an earlier sighting came at least one day after it, in the larger one 19 of 29 (generated Small: 9 of 16), together 37 of 49. Rivals do not leave the roads for towers: the lower road share on generated Small in the first sample is not repeated in the larger one (77% without, 76% with towers).

**Limits.** One or two maps per size and computer players only. Over all maps together this rules out a gross advantage, not a small one. Generated Small stays open: its shift of 0.14 with a standard error of 0.08 is compatible with up to about 0.3, and its wins point the same way (first / other seat 3 / 1 without towers, 6 / 0 with them). None of it says how people play. Large is too short to judge warnings. The owner's impression is asked for in #794.

**Force compositions (#763).** `tests/watch_force_benchmark.gd`, 500 battles per row. "Estimate" is the word by which a computer kingdom decides.

The neutral guard has 20 leadership in every new campaign. A new Warlord's starting army has 24, so it meets a comparable force:

| Army | Guard | Estimate | Tower taken | Troops lost, median |
|---|---|---|---|---|
| 10 spearmen | 20 spearmen | Even | 43% | 10 of 10 |
| 10 spearmen | 8 spearmen, 6 archers | Risky | 0% | 10 of 10 |
| 15 spearmen | 20 spearmen | Favorable | 100% | 10 of 15 |
| 15 spearmen | 8 spearmen, 6 archers | Even | 100% | 15 of 15 |
| 20 spearmen | 20 spearmen | Favorable | 100% | 8 of 20 |
| 20 spearmen | 8 spearmen, 6 archers | Favorable | 100% | 11 of 20 |
| 30 spearmen | 20 spearmen | Favorable | 100% | 6 of 30 |
| 30 spearmen | 8 spearmen, 6 archers | Favorable | 100% | 8 of 30 |
| 12 spearmen, 4 archers | 20 spearmen | Favorable | 100% | 6 of 16 |
| 12 spearmen, 4 archers | 8 spearmen, 6 archers | Favorable | 100% | 8 of 16 |
| 16 spearmen, 8 archers | 20 spearmen | Favorable | 100% | 4 of 24 |
| 16 spearmen, 8 archers | 8 spearmen, 6 archers | Favorable | 100% | 5 of 24 |
| 5 cavalry | 20 spearmen | Favorable | 99% | 5 of 5 |
| 5 cavalry | 8 spearmen, 6 archers | Even | 26% | 5 of 5 |
| 10 spearmen, 5 cavalry | 20 spearmen | Favorable | 100% | 4 of 15 |
| 10 spearmen, 5 cavalry | 8 spearmen, 6 archers | Favorable | 100% | 6 of 15 |
| 4 giant eagles | 20 spearmen | Favorable | 100% | 3 of 4 |
| 4 giant eagles | 8 spearmen, 6 archers | Even | 75% | 4 of 4 |

An army a little larger than the guard always wins, and for about the same number of troops a few Archers halve the losses; for the same leadership they save about a quarter. An army of half the size does not. A small group of Cavalry or Eagles pays with most of its troops. The guard is therefore a price in troops on the first days and no obstacle later.

A posted watch adds 1 flat defense. With equal forces and no heroes, this is how often the tower holds:

| Both sides | 0 | 1 | 2 | 3 |
|---|---|---|---|---|
| 5 spearmen | 44% | 78% | 95% | 99% |
| 20 spearmen | 47% | 79% | 95% | 99% |
| 10 archers | 44% | 61% | 74% | 87% |
| 8 spearmen, 6 archers | 46% | 67% | 84% | 95% |
| 5 cavalry | 39% | 58% | 75% | 90% |
| 3 giant eagles | 37% | 49% | 65% | 81% |
| 1 heavy shooters, 8 spearmen | 22% | 43% | 65% | 85% |
| 1 dragons | 11% | 20% | 34% | 52% |

One point is worth most to cheap infantry (44% to 78% with 5 Spearmen) and little to strong units (11% to 20% with a Dragon, 37% to 49% with Eagles). Two points would already make an equal infantry fight nearly certain for the tower. This supports keeping 1. No tuning value was changed.
