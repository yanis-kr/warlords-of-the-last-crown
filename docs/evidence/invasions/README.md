# Invasion audit, #701

Godot 4.7.2 headless. Compare engine 1398b44 with 60ffcda. The #667 AI mirror games did not exercise the owner's plan. The main comparison uses seeds 8901, 9201 and 42. Two additional XS seeds (711, 2753) test the chosen policy with a longer horizon and additional instrumentation. These are engineering probes with small samples, deterministic openings and correlated cases. No human playtest or balance certification.

## Matched outcomes

Each cell gives **script wins / computer wins / capped**, including both seat assignments. A cap is unresolved. There were no draws. See [campaigns](campaigns.csv) and [grouped results](summary.csv) for timings, outcomes and counters by layout, level and strategy.

| Extra Small all-in | Before | After | Mean day of first loss before → after |
| --- | --- | --- | --- |
| Easy | 10 / 0 / 0 | 10 / 0 / 0 | 4.0 → 5.6 |
| Normal | 7 / 3 / 0 | 4 / 4 / 2 | 8.1 → 11.0 |
| Hard | 9 / 1 / 0 | 3 / 7 / 0 | 4.2 → 10.4 |

With the script moving first on Normal and Hard, it went from 10/10 wins to 4 wins, 4 losses and 2 caps. The AI took empty human-held sites 11 times versus 2 before, including recovery of abandoned gates. A rush can still win outright (Normal seed 711, first seat, day 4). Normal lost three of four additional-seed games, so the aggregate improvement is provisional. Easy is still very vulnerable.

| Other scripts, Extra Small and authored Small, 8901 | Before | After |
| --- | --- | --- |
| Capture and abandon | 8 / 1 / 3 | 8 / 2 / 2 |
| Expose capital | 1 / 5 / 6 | 2 / 3 / 7 |
| Balanced expansion | 6 / 2 / 4 | 3 / 3 / 6 |
| Build up for five days | 2 / 6 / 4 | 3 / 4 / 5 |
| Relic pursuit | 0 / 5 / 7 | 0 / 6 / 6 |
| Weakest observed gate | 8 / 1 / 3 | 7 / 2 / 3 |

All 126 pairs combined went from 53 / 25 / 48 to 46 / 31 / 49. Mean observed duration including caps rose from 12.4 to 13.1 days. Steel finishes rose from 56 to 65 and Crown finishes fell from 22 to 12. The occupation hold stops immediate empty-gate exchanges but territory can still change hands repeatedly. Secondary policies show mixed results. Larger maps mostly hit the opening audit limit. No inference about eventual completion or absence of strategic stalemate follows from legal turn completion.

## Execution versus decisions

- XS 8901, seat 1 script, Normal. Day 1 the rival at (19,19) has 39 reachable cells and deliberately builds the ranged line instead of scouting. Day 2 it leaves via (16,20) and (13,18). Day 3 from (12,17) it sees and attacks the invader at (12,18). The original hero really does act. In the baseline the replacement ignores the day 7 incursion at (13,14) and heads for relic territory. Day 8 a rival at (16,19) is visible but the new army leaves for (17,15). The gate falls on day 9. With the changes the first settlement loss is day 13 and the AI retakes a gate before losing on day 15.
- Same case, Hard. Day 1 both reach (12,17). Day 2 the AI sees (10,14), nine tiles from home. Previously 90 cells were reachable and the free pickup at (18,16) bypassed rival scoring. Both heroes moved away on day 3 and the city fell on day 4. Now 88 cells are reachable, the road warning and acceptable encounter outweigh the pickup, and the hero goes to (11,14) to strike (10,14). Day 3 it resumes collecting the item. First settlement loss is day 16. The script still wins on day 18 after another push.

The old three-cell warning could be crossed in one road march. Hires preceded spending on defenders. Chasing a point by straight-line distance did not price the legal side of a gate. Previously acquired cities already had saved ownership observations after loss, but visible-only goals ignored them. No evidence of a newly broken map generator, recruitment or attack command emerged. The new planner compares legal approaches, threat distance, combat estimates, last-city risk and recapture against normal objectives. The 3/7/10 warning distances approximate movement. They cannot forecast hidden routes. Hard mobilizes a share of sufficiently large reserves without slowing an existing column and establishes ranged production before optional hires. Existing difficulty resources and combat rules are unchanged. A complete Crown retains its planner. There is no secret check of an opponent's relic inventory, prediction of hidden carriers or persistent pursuit of an unseen army.

## Measurement and replay

Run from the project root with the same tests/invasion_benchmark.gd on both engines. For the baseline copy that script into a separate checkout of 1398b44. Give each concurrent process its own APPDATA and XDG_DATA_HOME. Append trace to see script positions, turn-start candidate goals, legal reach of the selected army and executed moves/attacks. Diagnostic data is never supplied to either policy.

```sh
godot --headless -s tests/invasion_benchmark.gd -- extra_small all 8901 18
godot --headless -s tests/invasion_benchmark.gd -- extra_small rush 9201 18
godot --headless -s tests/invasion_benchmark.gd -- extra_small rush 42 18
godot --headless -s tests/invasion_benchmark.gd -- extra_small rush 711 24
godot --headless -s tests/invasion_benchmark.gd -- extra_small rush 2753 24
godot --headless -s tests/invasion_benchmark.gd -- small all 8901 16
godot --headless -s tests/invasion_benchmark.gd -- seeded_small rush 8901 14
godot --headless -s tests/invasion_benchmark.gd -- standard rush 8901 12
godot --headless -s tests/invasion_benchmark.gd -- large rush 8901 12
```

Seat 1 moves first. The script plays seat 1 or 2. Levels 0/1/2 are Easy/Normal/Hard. Scripts know map objectives, use legal commands and can rehire. The rush buys 12 Spearmen as well as taking the ten guards. Abandon targets nearest known rivals and moves on after capture. Exposed diverts to central sites for six days. Balanced keeps the home guard and includes neutral gates. Weak uses observed troop-only upper bounds with a fallback when strength is hidden. XS has no neutral towns, so strategies can coincide. Relic seeks fragments, guarded relics and the burial site, with a simple central fallback and the shared final Crown assembly. It is a weak scout. None is an optimal human.

- First loss excludes neutral acquisitions. On four/six-seat maps all AI factions contribute, including AI-on-AI captures. Human losses count every human-held settlement lost. Rear counts captures of empty human-held settlements, including retakes. Openings count visible empty previously lost gates at turn start. Retakes count all actual recoveries, including defended and newly revealed gates. These are not a conversion ratio.
- Threats use the original visible radius three for comparison. Held means still owned on the next turn without intervening loss. Terminal turns can censor a defense. Held increased from 10/45 to 45/72. No failed turn, rejected monitored command or stationary route execution occurred. Unreachable destinations rejected during planning are not issued orders.
- Samples are surviving AI armies at end-turn. Power is summed in raw rows and averaged in summary. Recruited counts AI troops. Spare counts a reachable move left, idle also requires no movement spent. Those include deliberate defense and mobilization. Idle rose from 210/2620 to 284/3076 and two-turn position returns from 28 to 41. Neither proves a pathfinding loop. Repeated goal switching and unspent movement remain limitations.
- The primary monitor covers hires, construction, troop purchases and direct attacks. Additional seeds also audit AI capital transfers and merges, and count actual troop gold paid (4420 → 8140, over campaigns of differing length). Transfers went from 2 to 19. No merges occurred there, so an adjacent reserve fixture separately exercises merging. Blank instrumentation fields mean unmeasured. The current script emits those additional fields for every replay.
