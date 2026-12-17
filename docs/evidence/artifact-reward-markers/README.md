# Artifact reward marker comparison

The previous map renderer used the single reliquary icon in the first cell of [`landmark-rewards.png`](../../../assets/map-markers/landmark-rewards.png) for every artifact. The updated screenshots show separate lesser and ultimate reward silhouettes from [`artifact-rewards.png`](../../../assets/map-markers/artifact-rewards.png); both remain in the same map cell and use the renderer's existing explored-tile tint.

![Updated artifact markers at a desktop map scale](artifact-tier-map-desktop.png)

![Updated artifact markers at a 390 × 844 phone viewport](artifact-tier-map-phone.png)

Capture is reproducible from the source tree with Godot 4.7.2 and `Godot_v4.7.2-stable_win64_console.exe --path . --script tests/tools/capture_artifact_markers.gd`. It uses seed 297 to create a controlled 12 × 8 grass map with a lesser relic at (6, 3), an ultimate relic at (9, 3), and all map cells visible. The capture is a local working-copy render based on main `ca68a05`; it is not deployed-build evidence.
