# 0.17.4: exchange, garrison and split army in the new look (#851)

Rendered by the game on Windows in emulated window sizes, not on a phone.

- `before-after.jpg`: 390x844, before (0.17.3) and after.
- `320x568.jpg`, `844x390.jpg`: the same six states after the change.

`tests/exchange_look_acceptance.gd` opens them at 320x568, 375x667, 390x844, 844x390, 768x1024 and 1280x800. On the 320-point
screen seven places share a row and are narrower than 44 points, as before, but always at least 44 points tall.
