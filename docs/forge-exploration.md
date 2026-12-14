# Unknown Forge exploration

When one computer hero holds the complete Crown and the Forge remains unknown, the carrier first applies the existing scouting score to legal destinations that reveal new cells this turn. If none reveal new ground, it targets the least expensive known route to a scouting position beyond today's range. The carrier uses routes that avoid known guardian zones when they can advance exploration. Stable coordinate order breaks ties. With no accessible frontier it can still revisit explored terrain, since the Forge can appear after the first visit. It learns the location only through existing knowledge and still needs the explicit forge command.

The regression in tests/forge_frontier_acceptance.gd uses two otherwise identical maps with different undiscovered Forge coordinates. Run the usual headless suite. To repeat the selected Large cases from #213 under Godot 4.7.2 use the commands below sequentially from the repository root.

```sh
godot --headless --script res://tests/forge_replay.gd -- 9201
godot --headless --script res://tests/forge_replay.gd -- 9202
godot --headless --script res://tests/forge_replay.gd -- 9205
```

The original seat order is Blue, Orange, Purple, Green, Rose, Yellow with alternating Human and Orc civilizations. Seat 1 starts human and switches to Normal immediately after initialization for simulation only. The Hard seat is 3 for 9201 and 4 for 9202 and 9205. Every other seat runs Normal. Each run stops at victory or after Day 180. The output reports elapsed milliseconds, individual faction turns, turns starting with a complete carrier and unknown Forge, result and checkpoints. Faction rows contain ID, survival, settlements, rival capitals, maximum relics on one hero and Forge knowledge. Checkpoints are sampled at the handoff after the indicated day. These are selected stress cases and cannot estimate general campaign completion or difficulty.

For a synthetic distant-frontier performance probe run `godot --headless --script res://tests/forge_replay.gd -- profile`. It measures five decisions in microseconds on the same Large seed 9201 state, with 88 explored columns and a complete carrier. Compare targets as well as runtimes. Host load affects timings.
