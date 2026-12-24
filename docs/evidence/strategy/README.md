# Investment and invasion trials (#736)

The comparison starts with #734 at 147d1ec (same gameplay as main e64509d). Use the candidate's tests/invasion_benchmark.gd on both checkouts. The first six columns of campaigns.csv are the arguments in order. For example, run

```
godot --headless -s tests/invasion_benchmark.gd -- standard passive 8901 30 2 1 trace
```

Omit trace for a compact JSON line. Use separate APPDATA and XDG_DATA_HOME for concurrent jobs. Difficulty 0/1/2 means Easy/Normal/Hard. Seat 1 moves first. Other seats are computer rivals. Standard and Large can continue long after the human loses the capital. Invasion is the first resolved assault against a human settlement. Capital is the first loss of the human starting gate. First capture includes neutral towns and first loss counts any occupied rival town changing hands. Empty dates mean unobserved. Retakes include rival-on-rival captures. Idle counts army turns with legal moves left and no movement spent, including defensive holds. Returns count two-turn reversals. Recruitment, spend on troops, chests and Markets count computer actions. Day 10 means average across sampled rivals at their turn ends, summing field Army Power per rival. Rejections cover monitored commands only.

## Experiments

A 102-pair development sweep used 8901 and 9201, both seats, all five layouts and three difficulties. On Standard the passive capital fell on days 12 and 20 on Hard. Neither Normal rival group took it by day 30. The first scouting pilot missed even on Hard. Sending the lead force across its starting flank and splitting later scouts across other sectors reached both on day 6. On authored Small a day 11 sighting of the enemy gate at (5,5) was followed by both scouts heading back south. Reinforced armies now revisit remembered gates. A second probe on 41073 exposed displaced factions with no place to hire, prompting Tavern recovery. The final unseen seed was 51829. No further tuning used its results.

The CSV retains 72 matched pairs, including selected development cases, recovery trials and the unseen seed. It combines incremental runs. The final chest guard was added after finding two rejected merges in Easy Small 8901 seat 2. That case was replayed with zero rejections and the same day 26 Crown result. The no-neutral cases were rerun to permit friendly recruitment mid-turn. All retained rows have zero monitored rejections. Caps count independently of completed results.

| Scripted side | Cases | Prior wins / losses / cap | Candidate wins / losses / cap |
|---|---:|---:|---:|
| All | 72 | 6 / 29 / 37 | 5 / 43 / 24 |
| Hard subset | 62 | 6 / 25 / 31 | 5 / 39 / 18 |
| Economy first | 8 | 1 / 4 / 3 | 0 / 6 / 2 |
| Military first | 8 | 1 / 2 / 5 | 1 / 6 / 1 |
| Expert proxy | 9 | 2 / 4 / 3 | 1 / 5 / 3 |
| All-in rush | 4 | 0 / 2 / 2 | 0 / 4 / 0 |

Mean finished day fell from 20.6 to 16.3. Crown finishes rose from 11 to 18. Hard passive Standard capitals fell by day 10 in four of five cases, previously zero. Normal took two of three by day 20, previously zero by day 30. On 41073 Hard hit a construction-only capital on day 7. Home development with recruitment held until day 12 and recruitment alone until day 13. Authored Small remained slow (Hard days 20 and 30). Large has limited samples. The Easy checks left all chests intact. Easy can still win by Crown.

All five script wins came from first seat on generated Small across two seeds. Artifact hunting, mixed development, military first and skipping income or neutral hiring each won once. The expert proxy concentrates troops, buys reserves, takes local fights and detours for treasure. It knows the opposing start like a returning player, uses simple routing and does not optimize a whole faction. The omissions are paired behavior probes, not proof that a system is dispensable. The first-seat skew, high cap count and increase in idle army turns (364/5073 to 516/4097) warrant follow-up. No claim of human difficulty calibration.

## Economy and remaining risks

Starting gold of 400 now covers a Market and the initial 12 available Spearmen for 370. An Archery Range costs 200 and delivers eight purchasable archers a day later for another 200. Range first still matters under pressure. Market, Town Hall and the incremental City Hall upgrade previously took 9, 10 and 13 elapsed days to pay back including construction. They now take 6, 8 and 10. A Market ordered on day 1 yields net +150 by day 10 instead of zero. A secondary town with fewer than six productive days ahead cannot recover it. Captures, occupation and delayed recruitment can erase this advantage. Economy-first did not dominate and remains a weak forced opening in short matches.

No changes to yields, weekly batches, troop prices, movement or combat. Fully developed 275/day still funds the five regular batches (1,375 per five days). Archers give four attack per 25 gold behind cheap Spearmen. Cavalry and Eagles buy speed that mixed columns sacrifice, Ballistas slow a column, and Dragon recruitment requires 20 leadership. The trials do not isolate late units, individual artifacts or site rewards well enough to reprice them. Hard keeps #734's documented advantages. Its earlier invasions also reduce chest collection and can leave rivals short of field strength. On Standard 41073 the displaced third rival in the turn sample went from one hero, 9,060 idle gold and 144 leadership of stock in the recovery probe to three heroes, 1,838 gold and zero stock after restoring hiring and revisiting gates. Hero limits and getting troops to distant armies still constrain spending.

For human checks, reverse seats on generated Small 41073, compare Market and Range starts under Hard pressure on Standard 8901, then try a defensive Normal Standard campaign on 51829 and relaxed Easy exploration on authored Small. Record dates of first contact, first lost battle and recovery.
