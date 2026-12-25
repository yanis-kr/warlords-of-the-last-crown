# Main menu, new layout with the present painting (#787)

Rendered by the engine on a PC, not photographed on a phone.

- `phones.jpg`: 390x844, 390x664 and 320x568 with a saved campaign; 390x844 without one.
- `wide.jpg`: 844x390, 1280x720 and 820x1180.

| Limit from #787 | Measured |
|---|---|
| Title and emblem at most 30% of the height at 390x844 | 132 of 844 points, 16% |
| Buttons at least 44 points high at 320x568 | checked by `tests/menu_acceptance.gd` at six sizes, with every message |
| Text contrast at least 4.5 to 1 | title words 4.5 or more against the painting around them at every size (worst 1% of the pixels, 320x568); the small crown is decoration and is lower in places |
| Menu pictures at most 900 KB | 274 KB: only the landscape. Title, buttons and icons are drawn; the crest, plates and old icons (501 KB) are left out of the game pack |

Still open in #787: new paintings, the app icon, and the owner's view of this screen on their iPhone.
