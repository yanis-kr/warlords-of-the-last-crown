# Settlement engine contract

The stable key is the gate coordinate. `GameState.footprint_cells` maps each
occupied cell to its gate, including the gate itself.
`GameState.settlement_gate_facing(gate)` returns the outward cardinal direction.
Use the existing cell visibility and scouting rules when drawing or picking the
settlement. Draw the visiting army icon over the gate; artwork bounds do not
determine legal movement.

[#406](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/406)
centers the one gate on a long edge of a 3 × 2 or 2 × 3 plot. Only the three
outward cardinal or diagonal steps are legal. Legal diagonal gate steps bypass
ordinary corner blocking and retain the usual costs. The other five cells
block all movement, including flight. A path ends when it enters a gate, and
hostile entry still requires conquest. The existing viewer-specific pathfinder
and command revalidation share this step rule. Generated plots must have a
reachable ground approach from the surrounding map.

An army's saved tile determines occupancy. Use `visiting_army_id(gate)` for the
visitor. `world_army_id_at(faction, tile)` excludes visitors, while `army_id_at`
includes them for selection and management. Garrisons remain separate. Movement,
merging, splitting, recruitment, capture and removal share the same occupancy.

Version 10 records the centered orientation and checks the cell-to-gate index
on load. Older saves with an index first validate it against the original plot.
Migration keeps each gate, army, landmark, loot bag and fallen-hero position.
Where it fits, it chooses another centered edge to avoid newly blocking a
saved object. A legacy layout with no compatible validated placement reports
the save as unavailable and leaves the file untouched. Affected movement
previews still undergo normal revalidation.
