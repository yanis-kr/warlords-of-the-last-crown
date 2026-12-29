# iOS builds: owner guide

How it works inside: [architecture](architecture.md).

**Without an Apple Developer Program membership** you can build the app and see it run on simulators. **To install it on your iPhone** you need the membership, 99 USD a year. No step needs a Mac.

## Start a build

1. On GitHub open **Actions**, then **iOS build**, then **Run workflow**.
2. Leave the branch on `main` and the signed build on `none`.
3. Press **Run workflow**. It takes 25 to 45 minutes, and longer when GitHub's Macs are slow.

Or in a terminal: `gh workflow run ios.yml -R yanis-kr/warlords-of-the-last-crown`

This never delays pull requests or the web deployment.

## Look at the result

Open the finished run. The summary shows the commit, the versions and the simulators on which the start screen appeared. The files are at the bottom, under **Artifacts**:

| Artifact | Content | Kept |
| --- | --- | --- |
| `ios-evidence` | Screenshots and logs of the simulator check, and `build.json` with commit, Godot, Xcode and app versions | 30 days |
| `ios-unsigned-ipa` | The iPhone and iPad app, unsigned. An iPhone does not accept it as it is | 14 days |
| `ios-device-logs` | Logs, checks and `build.json` of that app | 30 days |
| `ios-simulator-app` | The app for the simulator of a Mac | 7 days |

**Screenshots** are in `ios-evidence`, in `evidence/iphone` and `evidence/ipad`. `screen.png` is the start screen and `launch.png` is what appeared first. They come from a simulator, not from a real device.

**If a run is red**, open the step with the red cross. Its last lines say what failed. If it says that the job "was not acquired by Runner", GitHub had no free Mac: press **Re-run jobs** later.

## Install on your iPhone

The simplest way is TestFlight, Apple's app for test versions. You install it from the App Store, and new builds appear in it. Nothing has to be connected to a computer.

### 1. Join and register, once

1. Join the [Apple Developer Program](https://developer.apple.com/programs/enroll/) (99 USD a year).
2. Choose a bundle identifier, such as `com.yourname.lastcrown`. It cannot be changed after the first upload.
3. In [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources), under Identifiers, register that identifier as an App ID.
4. In [App Store Connect](https://appstoreconnect.apple.com), create a new iOS app with it. The name must be free in the App Store; the game's title has no trademark clearance yet, so use a provisional name.

### 2. Make the certificate, once a year

Open **Windows Terminal** and type `& 'C:\Program Files\Git\bin\bash.exe' -l` to start Git Bash in it. The separate Git Bash window can hang when a program asks for a password. Go to a new folder outside the repository. Choose one new password and give it every time OpenSSL asks.

```sh
MSYS_NO_PATHCONV=1 openssl req -new -newkey rsa:2048 -keyout ios.key -out ios.csr -subj "/CN=iOS Distribution"
```

Under Certificates, create an **Apple Distribution** certificate, upload `ios.csr` and save the result in the folder as `distribution.cer`. Then:

```sh
openssl x509 -inform DER -in distribution.cer -out ios.pem
openssl pkcs12 -export -legacy -inkey ios.key -in ios.pem -out ios.p12
```

Under Profiles, create an **App Store Connect** profile for your App ID and that certificate. Save it in the folder as `profile.mobileprovision`.

In App Store Connect, under Users and Access, Integrations, create a **team API key** with the role App Manager. Save it in the folder as `AuthKey.p8`; Apple offers it only once. Note the key ID and the issuer ID.

### 3. Give them to GitHub

Never put these files or values into the repository, an issue or a chat. In the same window (run `gh auth login` first if you have not used `gh` before):

```sh
R=yanis-kr/warlords-of-the-last-crown
E=ios-testflight
base64 -w0 ios.p12 > 1.txt && gh secret set IOS_CERTIFICATE_P12_BASE64 -R $R --env $E < 1.txt
base64 -w0 profile.mobileprovision > 2.txt && gh secret set IOS_PROVISIONING_PROFILE_BASE64 -R $R --env $E < 2.txt
base64 -w0 AuthKey.p8 > 3.txt && gh secret set ASC_API_KEY_P8_BASE64 -R $R --env $E < 3.txt
rm -f 1.txt 2.txt 3.txt
gh variable set IOS_BUNDLE_ID -R $R --body com.yourname.lastcrown
gh variable set IOS_SIGNING_ENABLED -R $R --body true
```

Then these, **one at a time**, because each asks for its value:

```sh
gh secret set IOS_CERTIFICATE_PASSWORD -R $R --env $E
gh secret set IOS_TEAM_ID -R $R --env $E
gh secret set ASC_API_KEY_ID -R $R --env $E
gh secret set ASC_API_ISSUER_ID -R $R --env $E
```

`IOS_CERTIFICATE_PASSWORD` is the password you chose in step 2. The Team ID is the 10 characters under Membership details in your Apple account. The key ID has 10 characters, the issuer ID 36; count the stars that `gh` shows, because the two are easily swapped. Keep `ios.key`, `ios.p12` and the `.p8` file somewhere safe and private.

### 4. Send a build

1. Start the workflow on `main` with the signed build on `testflight`.
2. Once the device and simulator checks pass, the agent asks for [approval in chat](#agent-approval-in-chat). Reply within three days. You can also open the run in GitHub, choose **Review deployments**, select **ios-testflight** and click **Approve and deploy**.
3. After Apple has processed the build, it says **Ready to Submit**. That is enough for internal testers, who need no review by Apple. In App Store Connect, under TestFlight, create a group next to **Internal Testing** and add yourself to it.
4. Open the invitation on the iPhone and install.

A TestFlight build works for 90 days.

#### Agent approval in chat

1. For a requested TestFlight release, track the exact `iOS build` workflow run in `yanis-kr/warlords-of-the-last-crown` on `main`. Verify the unsigned device and simulator jobs passed and `Signed build` is waiting for `ios-testflight`. Read the app version from `project.godot` at the run SHA. The build number is the run number followed by a dot and the attempt number.
2. Link the run and ask the owner in the release chat, for example, **“Approve signing and uploading vX.Y.Z (build N.A, commit abc1234) to TestFlight?”** Wait for an explicit affirmative reply to that question. Silence, ambiguity, refusal or withdrawal leaves the gate untouched. Consent covers one attempt only.
3. Immediately before approval, recheck the repository, workflow, branch, run ID, full SHA, attempt, successful checks and pending environment ID against the original request. Use `gh api repos/{owner}/{repo}/actions/runs/{run_id}/pending_deployments`. Require the owner's authorized GitHub account and `current_user_can_approve`. If the run changes or is retried, start again with fresh consent. If already approved manually, just monitor. If permissions are missing, give the owner the run link and manual steps above.
4. With consent, POST to that same endpoint with only the verified `ios-testflight` ID in `environment_ids`, state `approved` and a comment recording the build and owner consent in chat. Keep private chat text out of GitHub. If the response is uncertain, check the status before taking further action.
5. Monitor signing and upload through completion. Report the version, build, run link and result or failure. Apple processing and availability to testers are separate from a successful upload.

## The other way: an IPA file

`ad-hoc` and `development` make a signed IPA for devices whose identifiers (UDID) you registered with Apple. Set the same secrets in the environment `ios-signing`, with these differences:

- `ad-hoc` needs an Apple Distribution certificate and an Ad Hoc profile. `development` needs an Apple Development certificate and an iOS App Development profile, and Developer Mode switched on in the iPhone's settings.
- Add `IOS_IPA_PASSWORD`, a long password of your choice. The repository is public, so its artifacts are too, and the IPA is stored encrypted. Open the zip with 7-Zip; the Windows Explorer cannot.
- The App Store Connect secrets are not needed.

Putting an IPA on an iPhone from Windows takes a third-party tool, because Apple's own installers, Xcode and Apple Configurator, run on a Mac. That is why TestFlight is recommended.

## App Store later

The build that reaches TestFlight can also be submitted for the App Store, by hand in App Store Connect. That needs a cleared title, a privacy policy, screenshots and Apple's review. The workflow never publishes to the App Store.

## Costs

| | |
| --- | --- |
| GitHub builds | Free while the repository is public. In a private repository a macOS minute costs 0.062 USD beyond the included amount |
| Apple Developer Program | 99 USD a year, only for signed builds |
| Mac | Not needed |

## Limits

- On 26 December 2026 the owner installed version 0.15.0 (16.1) from TestFlight on an iPhone and it worked. A detailed test on a device has not been recorded, and no physical iPad has been tried.
- The `ad-hoc` and `development` ways have never run with real credentials.
- The simulator check opens the start screen. It does not play the game.
- The approval protects against other people, not against a program that uses your own GitHub login, such as an agent on your computer. The only delegated approval is the per-attempt TestFlight procedure above. Agents must never approve development or ad hoc signing, change protection rules or publish to the App Store.
- Apple [requires](https://developer.apple.com/app-store/submitting/) the iOS 26 SDK for uploads today and the iOS 27 SDK from April 2027. The runner in `ios.yml` must be updated by then ([#823](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/823)). Until then Apple sends the warning ITMS-90725 after an upload; the build still works.
