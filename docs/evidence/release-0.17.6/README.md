# 0.17.6: map controls in the new look (#853)

Rendered by the game on Windows in emulated window sizes, not on a phone. The states are filled with example data.

- `before-after.jpg`: 390x844, before (0.17.5) and after.
- `320x568.jpg`, `844x390.jpg`: the same states after the change.

`tests/map_look_acceptance.gd` opens them at 320x568, 375x667, 390x844, 844x390, 768x1024 and 1280x800. The 690 button and panel
positions recorded at those sizes are the same before and after.
