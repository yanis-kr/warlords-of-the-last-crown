# 0.17.11: low and narrow screens (#862)

Rendered by Godot on Windows in emulated window sizes, not on a phone. The army has two heroes and stands where all five place buttons apply. Before is 0.17.10.

- `before-after-844.png` and `before-after-568.png`: a phone held sideways with the movement dial open; before above, after below.
- `before-after-390.png`: a phone held upright; before left, after right. The strip of the selected hero is 17 points higher.
- `lair.png`: 844x390 and 568x320 with the three buttons of a Dragon Lair, set by hand in the same scene. The wide Recruit Dragons leaves room for Map and the compass.

Limits with the movement dial open:

- The buttons can cover the selected hero's square: at 568x320 with five buttons, at 667x375 with the hero in the middle and four or five buttons, and at 844x390 in some positions or beside a notch.
- At 320x568 with five buttons and the hero low on the right, Collect Loot covers 12x16 points of the Cities list. Before, that place was free; the higher strip takes the room.
