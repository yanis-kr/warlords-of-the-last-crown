# Fonts (TAD v0.13 section 3)

| File | Face | Use | Source | Licence |
| --- | --- | --- | --- | --- |
| `pirata-one.ttf` | Pirata One Regular (Latin + Latin-1 subset) | short display titles only | github.com/google/fonts `ofl/pirataone` | SIL OFL 1.1 (`OFL-pirataone.txt`) |
| `gelasio-regular.ttf`, `gelasio-bold.ttf` | Gelasio static instances at wght 400 and 700 (Latin + Latin-1 subset) | body text and numerals (lining figures enabled with the `lnum` feature in the theme) | github.com/google/fonts `ofl/gelasio` | SIL OFL 1.1 (`OFL-gelasio.txt`) |

Subset and instanced with fontTools (`pyftsubset` options: U+0020-007E, U+00A0-00FF, dashes, quotes, bullet, ellipsis, minus, times). Total about 89 KB against the 200 KB budget.
