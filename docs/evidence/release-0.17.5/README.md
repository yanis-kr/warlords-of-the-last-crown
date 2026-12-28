# 0.17.5: battle and reports in the new look (#852)

Rendered by the game on Windows in emulated window sizes, not on a phone. The states are filled with example data.

- `before-after.jpg`: 390x844, before (0.17.3) and after.
- `battle-sideways.jpg`: the battle report at 844x390. Before, its buttons were below the edge of the screen. After: as it opens from the
  map, after a round, with the result, and in the Guided Tutorial.
- `320x568.jpg`, `844x390.jpg`: the same screens after the change.

`tests/battle_look_acceptance.gd` opens them at 320x568, 375x667, 390x844, 844x390, 768x1024 and 1280x800.
