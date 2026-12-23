# v0.15 engine evidence · #667

Godot 4.7.2 headless, synthetic AI opponents. The [baseline](baseline.jsonl) uses a168a99 plus the engine changes in 28b4546, 388ab09 and d9128f7. Run the following from the project root with the desired engine revision. Use one invocation per layout. Passing HARD after the layout restricts a comparison to that difficulty.

```sh
godot --headless --script tests/v15_campaign_benchmark.gd -- standard
godot --headless --script tests/v15_power_calibration.gd
godot --headless --script tests/v15_map_coverage.gd
```

## Campaign results before frontier defense

Seeds 8901 and 9201, difficulties 0 Easy, 1 Normal and 2 Hard, through day 40. Seat 1 switches from human setup to AI after initialization and misses the Hard opening grant. All seats then use the same difficulty. These data cannot estimate a human player's win rate.

| Layout | Finished / 6 | Mean days among finishes | Seat 1 wins | Seat 2 wins | Battles |
| --- | ---: | ---: | ---: | ---: | ---: |
| extra_small | 6 | 12.2 | 3 | 3 | 70 |
| small | 5 | 26 | 3 | 2 | 85 |
| seeded_small | 1 | 25 | 1 | 0 | 99 |
| standard | 0 | — | 0 | 0 | 228 |
| large | 0 | — | 0 | 0 | 341 |

12/30 finished (40%), averaging 19 days. Easy finished 3/10, Normal 4/10, Hard 5/10. Crown accounted for 11 of 12 wins. Steel won generated Small on Hard seed 9201. The larger maps saw frequent sieges and changing ownership, with no winner by the cap. All 18 capped cases changed settlement counts or field troop leadership between days 30 and 40. No failed turns or turn-bound violations in 3,274 turns. This does not rule out longer strategic stalemates.

Of 5,314 audited commands, none were rejected. The harness counts construction, hero and troop recruitment, and direct settlement, neutral and army attacks. It does not classify movement previews or other internal actions. Siege commands (681) outnumbered field attacks (249) and direct neutral attacks (53). Spearmen and Archers led recruitment orders (513 and 442), followed by Cavalry (303), Giant Eagles (101) and Ballista Squads (60). These are orders, not quantities. Neither seed produced Dragon recruitment. This sample does not establish an optimal strategy.

## Defense and economy

On Standard Hard, seat 3 finished with 10 settlements and over 26,000 gold on both seeds. Inspection found that AI defense only bought garrison troops at the original capital. A controlled Small fixture confirmed the AI ignored 12 affordable Spearmen at an empty hamlet facing a visible enemy. The regression now requires reinforcement there and no purchase for an unseen rival. It uses the existing three-square threat range, production and affordability checks.

The [matched comparison](defense.jsonl) reruns Standard and Large Hard only. Standard 9201 seat 3 ended with 7,005 gold versus 26,358, and total battles rose from 44 to 47. Standard 8901 still ended with 26,453 gold for seat 3. Large had 69 battles on each seed both before and after. All four reached the cap with no rejected audited commands. This fixes a missed defensive action. Surplus gold and long campaigns remain balance observations.

## Power and geography

Across five troop mixes with a Warlord alone, equipped with the Sword, or joined by a Warden, compare each unequal rounded power pair in both directions for seeds 0–15. At least 10% apart, the stronger force won 2,189/2,336 (93.7%), lost 138 and tied 9. Below 10%, it won 726/992 (73.2%), lost 240 and tied 26. Ties are mutual eliminations. These are field outcomes without walls. Equal scores are excluded.

[Coverage](coverage.jsonl) measures passable ground reachable from a settlement or landmark using eight movement points, with terrain and gate restrictions but ignoring fog, combat and mobile occupants. It counts terrain-accessible destinations from each home separately. Standard offered 7–8 and Large 4–7. Large covered 71–72% of ground, Standard 76–82%, and Extra Small 98%. These travel ranges describe opportunities, not guaranteed safe routes. Keep scenario object counts per TAD §4.5. The lower southern Large counts warrant tracking in future map tuning.
