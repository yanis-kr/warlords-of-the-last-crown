> Historical transition record only. The superseding implementation and measurements are in [Watchtower acceptance](acceptance.md) and [the current API](../../watchtowers.md).

# A2 engine checkpoint · 24 December 2026

Start with GitHub PR #757 and issues #752–756, #735 and #745. Read updated comments before touching gameplay. A1 owns #756, presentation and integration. Preserve A1 work and ownership. Run gh api user and inspect PRs before claiming more work. No UI changes here.

## Receipts and kingdoms

PR #757, a2-ledger, 13e823e on 56d5438, merged as 217c70a. PR CI passed including engine validation, export and fast emulated iPhone WebKit. Push workflow 51636179321. Independent owner review approved that exact hash. Tests in report_history_acceptance.gd. Optional follow-ups from review are a consistency check for forged active-but-fallen saves and explicit merged, neutral and AI-on-AI fixtures. Use the PR and issue comments for latest CI, merge and Pages status. Keep parent tickets open for #756 UI acceptance.

- daily_report(viewer, awaiting_handoff) and Journal daily payload keep previous_treasury, gold_received (actual net), treasury, settlements[tile].building. Only building completions go under Cities. city_names[tile] snapshots names. income_rows is a list of nonzero {kind,amount}, with settlement adding tile and name, artifact adding name and bearer. Stipend and adjustment use only kind and amount. Never sum legacy other_income with these rows. Missing rows means legacy aggregate, empty means no credits.
- kingdom_status(viewer, awaiting_handoff) returns seat-ordered faction, name, color, cities, heroes, eliminated and fallen_day (0 unknown). Exact counts are public. No other intelligence. Use faction_color for Color.
- eliminations(viewer, awaiting_handoff, pending_only=false) returns public {faction,day,victor} events. Zero victor means unknown. Separate from bounded private history. Supply the human viewer including at ending, show pending events after battle, at New Day or at ending and call acknowledge_elimination(viewer,faction) on dismissal only. Journal reads all. Old eliminations stay undated and silent.

## Watchtower branch a2-watch · #755 · work in progress

Branch starts at ledger head. After squash merge rebase with git rebase --onto origin/main 13e823e a2-watch before PR. Push with lease only on this owned branch. The prototype is unreviewed and not ready to release. No PR yet. Keep separate from #757. Directory /tmp/a2watch if retained. GameState owns orders and visibility, ScoutTowers owns deterministic placement and save validation, Movement owns approach restrictions. No tutorial towers or regeneration on legacy load.

Original design and prototype behavior (single-sentry rule superseded below)

- Empty entry surveys once per kingdom, even without leaving a unit. Only terrain remains explored. Trial square radius 4 XS, 7 elsewhere. A posted sentry gives continuous radius 3, ending immediately on removal unless another friendly source provides sight. A tower does not produce, attack passers-by, give victory credit or prevent elimination.
- Post one lowest regular troop voluntarily, never automatically lose a Dragon. Retrieve locally with leadership, movement fraction and troop provenance intact. Explicit ordinary battle to dislodge, no repeatable XP or gold reward. Hard clears nearby favorable watches after urgent orders. Easy and Normal may pass.
- Dated last observed step and direction only when known. Describe size and type without exact totals or a hidden destination. Keep warning even after losing tower. Consolidate transit steps into one per observed army per reporting interval.

Prototype API only. See superseding A1 contract below before implementation.

- known_towers(viewer) maps explored tiles to owner (-1 fog, 0 empty), surveyed, approach (unit vector toward road), defense (flat 2). No map location entries. Hide during handoff. Defense uses the existing wall_defense argument without setting siege, so it adds 0.10 to durability factor. Applies to actual tower defenders including a visiting army, never Army Power.
- tower_options(actor,tile) returns {} or action post/retrieve/attack, troop and remaining movement units. Post/retrieve preview post-transfer movement. Attack currently returns current remaining, use attack_movement for cost. post_sentry and retrieve_sentry take actor,tile and return bool. attack_tower takes same and returns battle Dictionary. Inform A1 before changing.
- Daily and Journal optional sightings array contains day, faction, tile, direction (ZERO when unknown), troop and size (small/large). A1 shows only last observed tile. Engine clears pending on daily snapshot. Journal stays private.

## Superseding owner amendment confirmed through A1 · #755 and #759

See [the A1 handoff](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/755#issuecomment-8041332466). These are agreed **next implementation** interfaces. Commit 1cdc625 still uses one unit. Do not merge that prototype or build the final UI against post_sentry and retrieve_sentry.

- Garrison capacity equals Movement.TROOPS.dragons.leadership, never a hardcoded number. Multiple stacks, one slot per type with positive leadership, including Dragons. No separate stack cap. The last withdrawal reverts to neutral. A hero must be present to transfer. Use the existing city transfer logic for origins, per-batch fatigue and capacity. Consider extracting the shared transfer operation. Check incoming and outgoing movement and leadership, including when flight changes. Clear all stationed units when the kingdom falls.
- GameState.tower_garrison(actor,tile) returns {} unless acting hero is on an empty or friendly tower. Otherwise return {stationed, available, used, free, maximum, post_limits, retrieve_limits}. Counts and limits are dictionaries keyed by troop ID. The three leadership fields are integers. transfer_at_tower(actor,tile,troop,quantity,to_army) returns bool. True direction retrieves. Validate positive quantities at commit. Replace prototype single-unit defense with actual stationed stacks and survivors including when a hero is present. Verify XP and gold behavior for real garrison battles.
- known_towers(viewer)[tile] adds variant (island or mountain) and bridge_tiles restricted to visible terrain. Use +2 flat defense in legal attacks, forecast, AI and records. Confirm balancing with trials. Keep daily sightings as published. A1 owns #759 UI, art, markers and warning cards. A2 owns #755 engine. No terrain variant rendering changes here.

Resume in this order

1. Read latest #755 comments. A1 relayed an owner preference for two-square T spurs to water-ringed islands or mountain pockets, single ground approach and small defender bonus. Current branch implements single directional road access and +2 prototype, NOT terrain carving, bridge rendering or variant fields. XS river is only two rows deep. Preserve both crossings, mirrored routes, resource distribution and opening costs. Check conflicts with terrain and road acceptance before changing geometry. The capacity amendment is confirmed. See the contract above.
2. Inspect /tmp/watchtests if retained. Run focused tests via tests/scout_towers_acceptance.gd run(check) registered in tests/test_runner.gd. First 18 checks passed on Godot 4.7.2, covering five layouts at 42/51829, troop return and fatigue, radius decay, transit across both sight boundaries, saved watch and pending notice, Hard assault, Journal and legacy restore. Full trial launched in isolated APPDATA and XDG_DATA_HOME via bash /tmp/runwatch --script tests/test_runner.gd. Do not reuse ledger suite as watch acceptance.
3. Resolve failures first. Verify no bypass via split, meetings, flight changes or attack against stationed hero. Test terrain approach legality in known and actual pathfinding. Validate save fields and tower placement against malformed saves. Refine mixed troop warnings with CombatPrediction scouting bands, avoid exposing a dominant unit from hidden counts. Verify attack forecast, report modifier, elimination cleanup, repeat survey, no sentry farming and handoff. Current AI posts spare Spears only and attacks adjacent watches. Measure actual visits, lead time, detours and orientation bias before tuning. Document final approved mechanics in TAD, hand off to A1, obtain independent diff review, CI and Pages verification.
4. For #735 inspect local stock and usable leadership by gate, army distances and _refill_goals before adjusting income. Use paired tower on/off trials with final piles, including active opposition. Compare to docs/evidence/strategy and the data below. Avoid rerunning the initial passive study.

## Gold piles after #751

#745 approved unchanged. Open 50–150, guarded 120–200, one third guarded. Standard expected 2160 regional gold before detours and casualties. standard-piles.jsonl stores the 12 compact results on 13e823e with no towers. Script was tests/invasion_benchmark.gd with the instrumentation below. Arguments standard passive SEED 35 LEVEL 1 with|without. Removing sites after reset isolates piles and their guards, not an older engine. It does not clear initial landmark memory. Piles alter routes as well as receipts. All campaigns ongoing at cap, zero monitored rejections. Capital day is not campaign victory. Passive seat one cannot measure expert difficulty.

| Level | Capital with / without on 41073 | With / without on 51829 | Rival pickups across three kingdoms by seed |
|---|---|---|---|
| Easy | none / none | none / none | 2, 1 |
| Normal | 15 / 17 | none / 19 | 26, 25 |
| Hard | 6 / 7 | 12 / 16 | 26, 32 |

Hard seat 2 on 51829 had 2518 gold, five heroes, 374 leadership in stock, 89 garrison room and 341 free field leadership on day 30. Ended with 8958. These aggregate capacities need not be colocated. Prior #736 restored Tavern access after displacement. No evidence for an income increase.

Instrumentation for reproduction only

```diff
--- a/tests/invasion_benchmark.gd
+++ b/tests/invasion_benchmark.gd
@@ -20,6 +20,12 @@
     var threats := {}
     var trace := false
     var strategy := ""
+    func _collect_gold(actor: int, tile: Vector2i) -> void:
+        var before: int = factions[actor].gold
+        super(actor,tile)
+        if factions[actor].gold > before:
+            metrics["pickups"] = metrics.get("pickups",0)+1
+            metrics["loot"] = metrics.get("loot",0)+factions[actor].gold-before

     func neutral_offer(actor: int, tile: Vector2i) -> Dictionary:
         if actor == human and strategy == "no_neutral":
@@ -183,6 +189,9 @@
         seats.append(seat)
     if not g.reset(1, layout, seats):
         return false
+    if OS.get_cmdline_user_args().has("without"):
+        for t in g.locations.keys():
+            if g.locations[t].has("gold"): g.locations.erase(t)
     var turns := 0
     while g.day <= cap and g.campaign_outcome == Game.CampaignOutcome.ONGOING:
         turns += 1
@@ -197,6 +206,7 @@
             if not AI.play_turn(g, func(kind, data):
                 if trace: print(kind, data)):
                 return false
+    g.metrics.bank = g.factions.values().map(func(f): return f.gold)
     var row := {"map": layout, "policy": policy, "level": level, "human": human, "seed": initial,
         "day": mini(g.day, cap), "winner": g.winner, "outcome": Game.CampaignOutcome.keys()[g.campaign_outcome],
         "battles": g.battle_count, "rejected": g.rejected}
```

## Final transition validation

Ledger local full runner exited 0. Focused report tests also passed independently. PR #757 and main push CI passed. [Exact deployed verification](https://github.com/yanis-kr/warlords-of-the-last-crown/pull/757#issuecomment-8041553250) matched 217c70a5fe7743f4c6b46dc5ccf84348ba27d281, package HTTP 200, New Campaign reached with zero page errors in headless desktop Chromium. A1 notified. No physical device claim.

Watchtower full runner on prototype 1cdc625 (unchanged code at 4eaa349) exited 1 after the focused successes. Do not merge. Fix these before balance tuning. The footprint_cells setter clears _wall_access. Rebuilding footprints at tests/test_runner.gd:4820 drops tower_approach metadata read by known_towers and _known_access. Rebuild the derived map consistently for reset, restore and fixture changes. Check XS (5,10) and (18,13) against tests/targeted_attack_acceptance.gd altered terrain and locations, plus standard Steel and contested bridge paths. Isolate placement vs STOP vs directional access before revising geometry. Keep existing tests. Run the affected fixtures first. Complete distinct failures below, with the script error repeated three times in the run.

```text
FAIL: a restored approach exposes an explicit continuation control
FAIL: campaign round trip preserves a neutral approach
FAIL: continuation moves the restored order without automatically recruiting
FAIL: extra_small faction 1 earns Steel from the normal opening
FAIL: extra_small faction 2 earns Steel from the normal opening
FAIL: known guardians invalidate the approved route
FAIL: known intervening guardian requires separate permission
FAIL: save and resume preserves the approach stopping tile and movement
FAIL: save file restores neutral approach and handoff together
FAIL: saved intent can be reloaded
FAIL: the contested-bridge rushes exercise combat for starter 1
FAIL: the contested-bridge rushes exercise combat for starter 2
FAIL: the pending UI order survives a save and reload
SCRIPT ERROR: Invalid access to property or key 'tower_approach' on a base object of type 'Dictionary'.
```
