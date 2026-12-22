# Settlement engine contract

The stable key is the gate coordinate. `GameState.footprint_cells` maps each
occupied cell to its gate, including the gate itself.
`GameState.settlement_gate_facing(gate)` returns the outward cardinal direction.
Use the existing cell visibility and scouting rules when drawing or picking the
settlement. Draw the visiting army icon over the gate; artwork bounds do not
determine legal movement.

[#406](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/406)
centers the one gate on an edge of the settlement's plot, which is 3 × 3 since
TAD v0.13 (`scripts/core/footprints.gd`). Only the three outward cardinal or
diagonal steps are legal. Legal diagonal gate steps bypass ordinary corner
blocking and retain the usual costs. The other eight cells
block all movement, including flight. A path ends when it enters a gate, and
hostile entry still requires conquest. The existing viewer-specific pathfinder
and command revalidation share this step rule. Generated plots must have a
reachable ground approach from the surrounding map.

An army's saved tile determines occupancy. Use `visiting_army_id(gate)` for the
visitor. `world_army_id_at(faction, tile)` excludes visitors, while `army_id_at`
includes them for selection and management. Garrisons remain separate. Movement,
merging, splitting, recruitment, capture and removal share the same occupancy.

Version 12 records 3 × 3 plots and checks the cell-to-gate index on load.
Settlements in older saves (3 × 2 or 2 × 3) are rebuilt as 3 × 3. Older saves
with an index first validate it against the original plot.
Migration keeps each gate, army, landmark, loot bag and fallen-hero position.
Where it fits, it chooses another centered edge to avoid newly blocking a
saved object. A legacy layout with no compatible validated placement reports
the save as unavailable and leaves the file untouched. Affected movement
previews still undergo normal revalidation.

## Roads

`Footprints.connect_roads` runs once, when a new map is created
([#547](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/547)).
Saved terrain is never changed. After it runs:

- The tile in front of every gate is a road.
- All roads outside the plots form one network. Steps are up, down, left or
  right, never diagonal, and no road crosses a plot.
- No road leads nowhere. Every road end is a gate or a landmark the player can
  see. A road that ends at the buried relic is removed, because it would reveal
  the relic.
- New road is kept short, with few bends. It reuses existing road and goes round
  landmarks where it can.
- On maps whose two halves mirror each other, the roads mirror each other too.

If water or mountains leave no route, a gate keeps only its own road tile.

Two castles facing each other, and two that do not (`#` wall, `G` gate,
`=` road, `L` landmark):

```text
###........###      ###...........
##G========G##      ##G====.......
###........###      ###...=.......
                    ......=..L....
                    ......=..=....
                    ......=======.
                    .........###=.
                    .........##G=.
                    .........###..
```

The rules are tested in `tests/test_runner.gd` (`_test_settlement_roads_connected`)
on every scenario, for every pair of gate directions, and at the map edges.
