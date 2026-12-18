# RaBe Radio App

The mobile and desktop app for [Radio Bern RaBe](https://rabe.ch), built with [Flutter](https://flutter.dev) for Android, iOS and Linux.

It plays the live stream with now playing info and lets you browse the program, the archive and playlists, or cast to UPnP speakers. The UI is available in German, French and English.

## Development

```bash
flutter pub get
flutter run
```

CI runs the following checks on every pull request and every push to `main`:

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```

It also lints the workflows themselves with [zizmor](https://docs.zizmor.sh). GitHub Actions are pinned to commit SHAs and kept up to date by Dependabot.

Translations live in `lib/l10n/*.arb`. Architecture, design and accessibility conventions are documented in [AGENTS.md](./AGENTS.md).

### Flatpak

The Linux build is packaged as a Flatpak using [flatpak-flutter](https://github.com/TheAppgineer/flatpak-flutter). Regenerate the offline manifest `ch.rabe.app.yml` whenever dependencies or the Flutter version in `flatpak-flutter.yml` change, then build and install it locally. The manifest fetches the app source from this GitHub repo at a pinned commit, so push your changes before regenerating. `flatpak/foreign.json` provides the prebuilt SQLite library for the `sqlite3` package and is pinned to its version: when `sqlite3` changes in `pubspec.lock`, update the release tag, hashes and `download-<first 8 hash characters>` directories from the package's `lib/src/hook/asset_hashes.dart`.

```bash
cd flatpak
flatpak-flutter flatpak-flutter.yml
flatpak-builder --repo=repo --force-clean --sandbox --user --install \
  --install-deps-from=flathub build ch.rabe.app.yml
```

## Release Management

Create a git tag like `v1.2.3` and push it to this repo. The GitHub Action in [.github/workflows/release.yml](./.github/workflows/release.yml) first runs the CI checks, then builds a signed Android APK and attaches it together with a `SHA256SUMS` file to a GitHub release. The tag sets the app version. Nothing is published to an app store for now.

Signing needs a keystore in the `release` GitHub environment. Set it up once:

```bash
keytool -genkeypair -keystore release.jks -storetype PKCS12 -alias rabe \
  -keyalg RSA -keysize 4096 -validity 10000
gh api -X PUT repos/{owner}/{repo}/environments/release
base64 -w0 release.jks | gh secret set ANDROID_KEYSTORE_BASE64 --env release
gh secret set ANDROID_KEYSTORE_PASSWORD --env release
gh secret set ANDROID_KEY_ALIAS --env release --body rabe
```

Keep `release.jks` backed up outside the repo. Updates only install over a version signed with the same key, so losing it means everyone has to reinstall.
