# Masrouf

Budget tracker for Lebanon: monthly and quarterly budgets with projections, AI-read receipt photos (USD/LBP), purchases grouped into weeks inside months, and phone reminders before each week closes.

One source file, three platforms:

| Platform | What gets built | Where it comes from |
|---|---|---|
| Android | `Masrouf-vX.Y.Z.W.apk` | GitHub Actions → `Android build`, attached to each release |
| iOS | `Masrouf-vX.Y.Z.W-unsigned.ipa` | GitHub Actions → `iOS build`, attached to each release |
| Web | https://malekw96.github.io/masrouf/ | GitHub Pages, served from `docs/` on `main` |

```
masrouf.html            ← the whole app (edit only this)
scripts/sync-web.sh     ← checks versions, copies the page into the apps + docs/, writes docs/update.json
android/                ← Kotlin WebView shell
ios/                    ← Swift WKWebView shell (XcodeGen: project.yml)
docs/                   ← web version + in-app update feed (update.json, masrouf.html)
```

## One-time setup

1. **Create the repo** `MalekW96/masrouf` on GitHub and push this folder to `main`.
   If you use another name or account, change `UPDATE_URL` and `RELEASES_PAGE` at the top of `masrouf.html`.
2. **Turn on GitHub Pages**: Settings → Pages → Deploy from a branch → `main` / `/docs`.
3. **Create an Android signing key.** Keep it safe: every future APK must be signed with the same key, or phones can't update in place.
   ```bash
   keytool -genkeypair -v -keystore masrouf-release.jks -alias masrouf -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 masrouf-release.jks   # on macOS: base64 -i masrouf-release.jks
   ```
   Add these repository secrets (Settings → Secrets and variables → Actions):
   `ANDROID_KEYSTORE_B64` (the base64 output), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` (`masrouf`), `ANDROID_KEY_PASSWORD`.
4. **Publish release `v1.0.0.0`** (target `main`, title `Masrouf 1.0.0.0`, notes from `CHANGELOG.md`). Publishing starts both builds, which attach the APK and the IPA to the release.

### Installing
- **Android:** download the APK from the release and open it (allow "Install unknown apps" once).
- **iPhone:** the `.ipa` is unsigned. Install it with a sideloading tool (AltStore or Sideloadly) using your Apple ID, or open `ios/` in Xcode (`brew install xcodegen && cd ios && xcodegen`), choose your team and run it on your phone. Publishing to the App Store needs an Apple Developer account ($99/year).

## How updates work

**Most updates** only change the app page. Phones get these from the in-app button:
Settings → **Check for updates** → **Install update**. The app also checks quietly on launch and shows a banner on the Overview.

- The phone downloads `docs/masrouf.html`, checks its SHA-256 against `docs/update.json`, saves it and restarts the page. Your data is untouched.
- If an update fails to start twice in a row, the phone goes back to the built-in version by itself. Settings also has **Undo last update**.
- When the built-in version inside a newer APK/IPA is higher, that version takes over.

**Native updates** change Android/iOS code (new permissions, new bridge commands). For these, raise `MIN_SHELL` in `masrouf.html` to the new version. Older phones then see **Download the new app**, which opens the releases page.

### Releasing a new version (e.g. 1.0.0.1)
1. Edit `masrouf.html`: set `APP_VERSION`, and update `RELEASE_NOTES` (2–3 short points).
2. Use the same version in `android/app/build.gradle.kts` (`versionName`; `versionCode` +1) and in `ios/project.yml` (`MARKETING_VERSION` = first three parts, `CURRENT_PROJECT_VERSION` = fourth part).
3. Add a `## 1.0.0.1` entry at the top of `CHANGELOG.md`.
4. Run `bash scripts/sync-web.sh`. It refuses to run if any version doesn't match.
5. Commit and push to `main`. Pages redeploys and phones can install the update right away.
6. Publish GitHub release `v1.0.0.1` to get the matching APK and IPA.

## AI receipt reading
- **Inside Claude** (the published artifact), Claude reads the photos directly. No key is needed.
- **Phone apps and web version:** paste a Claude API key from console.anthropic.com under Settings → AI receipt reading. It's stored in the Android app's private storage, the iOS Keychain, or the browser, and is only sent to `api.anthropic.com`. The model is set by `AI_MODEL` in `masrouf.html`.
- Before sharing the app with other people, put a small server between the app and Anthropic so your key isn't on their phones.

## Where data lives
- **Phone apps:** `data.json` and a `photos/` folder in the app's private storage. Use Settings → **Save a backup** before uninstalling or changing phones.
- **Web version:** the browser's local storage.
- **Inside Claude:** your private Claude artifact storage.
