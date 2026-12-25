# How computer kingdoms judge a fight (#795)

Computer kingdoms decide on attacks by one word from `Battle.estimate`. The forecast shown to players is a different one: it comes from 200 simulated battles and did not change.

**Before:** total attack times the square root of total durability, compared with the enemy's. This ignores that troops fall one after another and take their attack with them.
**Now:** the word is also checked against the course of the fight with average luck, "Favorable" with luck one standard deviation worse, "Risky" with luck one better. It uses the same knowledge as before and never the battle's own random numbers.

Random pairs of forces, defense 0 to 3, 60 battles each. The two samples are different ones.

| Word | Rule | Pairs | Won more often than lost | Average won |
|---|---|---|---|---|
| Favorable | old | 1,158 (455) | 91% | 91% |
| Favorable | new | 1,057 (346) | 100% | 100%, lowest 93% |
| Even | old | 1,158 (316) | 46% | 45% |
| Even | new | 1,057 (231) | 78% | 76% |
| Risky | old | 1,158 (387) | 6% | 7% |
| Risky | new | 1,057 (480) | 0% | 0%, highest 15% |

The number in brackets is how many pairs got that word.

**In campaigns:** 240 games of two computer kingdoms, one with the old and one with the new rule, every map played twice with the seats changed, to day 30 (`tests/estimate_benchmark.gd`, all results in [games.jsonl](games.jsonl)).

| Map | Level | Games | Won by new / old | Strength share of new (standard error) | Attacks won, new | Attacks won, old |
|---|---|---|---|---|---|---|
| Extra Small | Normal | 40 | 20 / 20 | 0.55 (0.03) | 106 of 106 | 103 of 104 |
| Extra Small | Hard | 40 | 20 / 20 | 0.47 (0.04) | 88 of 97 | 86 of 107 |
| Small | Normal | 40 | 3 / 1 | 0.51 (0.02) | 213 of 213 | 206 of 207 |
| Small | Hard | 40 | 12 / 9 | 0.55 (0.03) | 155 of 163 | 155 of 178 |
| Generated Small | Normal | 40 | 7 / 5 | 0.55 (0.02) | 245 of 245 | 236 of 238 |
| Generated Small | Hard | 40 | 14 / 11 | 0.53 (0.04) | 242 of 255 | 236 of 263 |
| All | | 240 | 76 / 66 | 0.53 (0.01) | 1,049 of 1,079 | 1,022 of 1,097 |

The standard errors are for pairs of games with the seats changed; for single games they are about twice as large. Hard kingdoms waste fewer armies. The difference in strength is small, and in games won it is not established by this sample. No command was rejected. One estimate takes about 0.5 instead of 0.3 milliseconds; the mean turn in these games took 161 milliseconds with six games running at once.

**Dragon Lairs and camps:** a rival with weak scouting knows only "1 to 5 Dragons", expects 3 and now stays away with 20 Archers; the old rule called that Favorable. In 96 further games on Small and generated Small (Normal and Hard, 30 days) hiring at camps and lairs was rare under both rules: 4 kingdoms with each of them did it.

**Limits:** two kingdoms only, no Easy, and no people as opponents.
