# Native iOS: sizes in points (#722)

Captured on 2026-12-24. **These are Apple's simulators and local renders, not physical devices.**

## Simulator, before and after

Start screen of the unsigned app, iOS 26.5. Left before, right after.

| Picture | Simulator | New Campaign before | New Campaign after |
| --- | --- | --- | --- |
| [iphone.jpg](iphone.jpg) | iPhone 17 Pro, 402x874 points | about 118x19 points | about 355x58 points |
| [ipad.jpg](ipad.jpg) | iPad Pro 13-inch (M5), 1032x1376 points | about 288x46 points | about 354x57 points |

- Before: `a2ea09895691719df0285427b147cef0690b5167`, run 51545148079.
- After: `89b15c21e27d3beffe741d3e4795756d802c77f9`, run 51729924137.
- The sizes are measured in the pictures. The new button artwork comes from #769, not from this change; run 51715552773 at `513b4d4` showed about 357x59 and 357x58 points with the old artwork.
- The workflow photographs the start screen only.

## Other screens, rendered locally

[iphone-screens-rendered.jpg](iphone-screens-rendered.jpg) and [ipad-screens-rendered.jpg](ipad-screens-rendered.jpg) come from Godot on Windows with the same screen size, density and safe area, at the content of `9b6e231`. The black bar (iPhone) and the white bar are drawn in to show the Dynamic Island and the home indicator.

From left to right: start screen, setup, map, menu; hero, city, map, tutorial. The seventh was meant to show the crown relics dialog, which this method does not capture, so that dialog is not shown here.

## Repeat

`gh workflow run ios.yml --ref <branch> -f distribution=none`, then open the artifact `ios-evidence`. `tests/ios_points_acceptance.gd` checks button sizes and the safe area on every test run.
