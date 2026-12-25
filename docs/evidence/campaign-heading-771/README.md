# Campaign menu heading with the widest map seed (#771)

Godot 4.7.2 renders of a Large campaign with seed 2000000000, the widest-drawn seed of those compared in the heading's font: 390x844, 320x568 and 568x320 points. Not a physical device.

Where "Large Campaign · Map seed …" does not fit on one line, the seed moves to a second line. Where it fits, nothing changes.

`tests/v015_maps_acceptance.gd` checks all four map sizes at these three screen sizes with that seed.
