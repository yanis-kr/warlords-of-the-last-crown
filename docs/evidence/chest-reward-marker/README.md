# Chest reward marker evidence

Controlled Godot 4.7.2 renderer captures for the `codex/artifact-discovery-landmarks` change, based on the 12 × 8 grass test map with seed 297. The fixture puts lesser and ultimate artifact markers beside a chest landmark to compare the chest with the previous artifact reward slice. The `*-before.png` captures use the same script and unmodified parent commit `a79d2bd9153e2d5da881465c0f8fe231aeb1b194`; the un-suffixed captures use the new sprite.

- `reward-markers-desktop-before.png` and `reward-markers-phone-before.png`: parent build with the original four-cell, 64-pixel chest marker.
- `reward-markers-desktop.png`: 960 × 640, all three reward landmarks visible.
- `reward-markers-phone.png`: 390 × 844, same map at phone portrait dimensions.
- `reward-markers-phone-explored.png`: chest tile explored but outside current vision; the remembered icon remains dimmed.
- `reward-markers-phone-fog.png`: same phone view after the chest tile is made unexplored; its sprite must disappear with the fog.

These are local renderer captures, not screenshots of a deployed build or physical-device test. The main CI and deployed build should be cited separately after merge.
