# 0.17.3: the small windows in the new look (#850)

Rendered by the game on Windows in emulated window sizes, not on a phone.

- `before-after.jpg`: twelve windows at 390x844, before (0.17.2) and after.
- `320x568.jpg`, `844x390.jpg`: all twenty-one windows after the change.

`tests/small_windows_look_acceptance.gd` opens all twenty-one at 320x568, 375x667, 390x844, 844x390, 768x1024 and 1280x800. It checks
that no wood, parchment or brass plate is left, that they fit, that every button can be touched, that text has a contrast of at
least 4.5 and that at most one answer is gold. The map's own controls around the windows follow in #853.
