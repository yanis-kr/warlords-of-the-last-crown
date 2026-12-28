# Native iOS build: architecture

Epic #717 (v0.16). How to use it: [owner guide](owner-guide.md).

The iPhone and iPad app is the same Godot project as the web game, exported by Godot 4.7.2 to an Xcode project and compiled by Xcode on a GitHub runner. There is no Swift version of the game, no second engine and no WebView.

## From project to app

```
repository ── prepare-project.cjs ──> staged copy ── Godot ──> Xcode project ── xcodebuild ──> device app (unsigned IPA)
                                                                      │                   └──> simulator app ──> screenshots
                                                                      └── sign.sh (optional) ──> encrypted IPA or TestFlight
```

| Part | File |
| --- | --- |
| Workflow, and the setup both its jobs share | `.github/workflows/ios.yml`, `.github/actions/ios-project` |
| Export preset, icon, launch picture | `platform/ios/` |
| Staging, iPhone orientation, checks, simulator, signing | `tools/ios/` |
| Tests of the scripts | `tests/ios-build.test.cjs`, run by the iOS workflow |

## Decisions

**Shared configuration is not edited.** iOS needs four project settings that the web does not: ETC2/ASTC import, free rotation for the iPad, a boot picture and an app name. `prepare-project.cjs` applies them, and the preset, to a copy in `build/ios/stage`. The alternative, a second preset in `export_presets.cfg` and `.ios` overrides in `project.godot`, would make every iOS change a change to the web build's input. A consequence is that the Godot editor shows no iOS preset.

**Nothing iOS-specific reaches the web export.** `platform/ios`, `tools/ios` and `docs/ios` each have a `.gdignore`.

**Orientation.** Godot writes one orientation list for both devices. The build exports "follow the sensor" and then limits the iPhone list to portrait, as TAD v0.15 §2 requires. The iPad keeps all four.

**Renderer.** Compatibility (OpenGL ES), as in the project. It is also the only renderer that Godot supports in the iOS simulator.

**Intel runners.** The simulator library that Godot 4.7.2 ships contains Intel code only, although it is labeled arm64 ([godot#122379](https://github.com/godotengine/godot/issues/122379)), and the simulators of Apple Silicon Macs cannot run it. So the simulator job needs `macos-26-intel`. The device library is not affected: the device app is arm64 and has also been built on `macos-26`. The device job uses Intel only because GitHub had no free Apple Silicon runner in two of the first three runs.

macOS 26 is the last version for Intel, so this must change before GitHub retires that runner. The device and signing jobs need only another `runs-on`. The simulator job also needs a Godot version with this fixed, `ARCHS=arm64` in `ios.yml` and the new architecture in `verify-app.sh`.

**Two libraries.** The simulator app uses Godot's debug library, which reports script errors. The device app uses the release library. So the simulator check runs the same game, but not the machine code of the device app.

**Identity.** The bundle identifier, app name and Team ID are settings. The defaults, `com.example.wotlc` and `0000000000`, are examples that cannot be signed. Nothing is registered with Apple. The version is `config/version` in `project.godot`; the build number is the workflow's run number and attempt, which only grows. The minimum is iOS 15, Godot's own.

## What a green run proves

- **Device app:** `verify-app.sh` reads the built app: arm64, built for iOS and not the simulator, identity, version, device families, orientations, icon, launch screen, privacy manifest and game data.
- **Simulator app:** the same checks, then `run-simulator.sh` starts it on an iPhone and an iPad simulator. It passes when the words of the start screen can be read in a screenshot, the app still runs 15 seconds later, and the log has no script error or crash. Between two starts it ends the app and checks that a manual save and an autosave written by the first start are read back unchanged by the second (#830). That check, `platform/ios/save_restart.gd`, is added only to the simulator copy, never to the device app or the web build.

The app starts with sound. Sometimes the sound service of a simulator on these machines does not seem to answer, and the app is ended with "RPC timeout. Apparently deadlocked". Only then the script ends what is left of it and starts it once more without sound. A warning on the run's page says so, and `result.json` and the summary say `sound: off`. If that appears in every run, look for a fault in the app's sound.

It does not prove that the game plays well, that it performs well, or that it works on a physical device. A3.3 owns runtime compatibility.

## Independence from web CI

The workflow starts by hand only. It is not among the required checks (`validate` is the only one), and `ci.yml` neither knows nor waits for it. It uses standard runners only. A newer unsigned run on a branch cancels the older one; a signed run that has started is not cancelled.

## Signing

Off by default. A signed run needs all of these: the repository variable `IOS_SIGNING_ENABLED` set to `true`, a run started by hand from `main` with a distribution chosen, credentials in a GitHub environment, and the owner's approval of that run.

| Distribution | Environment | Result |
| --- | --- | --- |
| `development`, `ad-hoc` | `ios-signing` | IPA in an encrypted zip |
| `testflight` | `ios-testflight` | Build sent to App Store Connect |

- The signing job gets the finished Xcode project from the build job. It does not run Godot or any package manager, so nothing but Xcode and `sign.sh` works beside the credentials.
- The certificate goes into a temporary keychain that is deleted at the end. Xcode's output stays out of the log, because it names the team and the certificate and the logs of a public repository are public.
- Artifacts of a public repository can be downloaded by anyone signed in to GitHub, and an Ad Hoc IPA lists the registered devices. So the IPA is encrypted with a password the owner chose.
- App Store release is not automated. A TestFlight build can be submitted by hand in App Store Connect.

The `testflight` path first ran with real credentials on 26 December 2026 ([run 51915273718](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/51915273718)). `ad-hoc` and `development` have not.

## Sources

- [Godot: exporting for iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html), and the exporter's source at `4.7.2-stable`
- [GitHub runner images](https://github.com/actions/runner-images), [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions)
- [Apple: upcoming requirements](https://developer.apple.com/news/upcoming-requirements/), [memberships](https://developer.apple.com/support/compare-memberships/)
