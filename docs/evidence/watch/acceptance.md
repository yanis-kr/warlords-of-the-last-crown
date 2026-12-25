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
