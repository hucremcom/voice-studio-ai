# Voice Studio AI

**Voice Studio AI** (`com.hucrem.clone`) is a Flutter mobile application for offline neural text-to-speech (TTS), powered by **Piper VITS ONNX** models running locally on-device via [`sherpa_onnx`](https://github.com/k2-fsa/sherpa-onnx) and [`espeak-ng`](https://github.com/espeak-ng/espeak-ng).

## Privacy Summary

- **100% On-Device Speech Synthesis**: Text-to-speech synthesis runs completely offline inside a local background isolate using bundled ONNX models and `espeak-ng-data`. **No text you synthesize or generated audio leaves your device.**
- Generated WAV audio files are saved locally in the app's private storage and are only shared when you explicitly use the system Share button.
- Optional AdMob and Google Play Billing integrations default to Google's public test AdMob IDs and disabled server purchase callbacks in this open-source tree unless configured at build time.

## Bundled Offline Voices

- **Fahrettin (`tr_TR`)** — Turkish (CC0 / Public Domain)
- **LJSpeech (`en_US`)** — English US (Public Domain / CC0)
- **Alba (`en_GB`)** — English UK (CC BY 4.0 — University of Edinburgh)
- **Thorsten (`de_DE`)** — German (CC0 / Public Domain)

See [`VOICES_LICENSES.md`](./VOICES_LICENSES.md) and [`NOTICE.md`](./NOTICE.md) for complete attributions and license details.

## Building from Source

### Prerequisites

- Flutter SDK (Dart SDK `^3.11.5`)
- Android SDK (`compileSdk 36`, `minSdk 24`) & JDK 17

### 1. Install Dependencies & Run Tests

```bash
flutter pub get
flutter analyze
flutter test
```

### 2. Build an Android App Bundle (AAB)

Without a release keystore, the release build automatically falls back to Android debug signing:

```bash
flutter build appbundle --release
```

### 3. Supplying Release Signing (`android/key.properties`)

To sign a release build with your own keystore, create `android/key.properties` (this file is excluded by `.gitignore` and must never be committed):

```properties
storeFile=../your-keystore.jks
keyAlias=your_key_alias
# Set your keystore and key passphrases:
storePassword=YOUR_STORE_PASS
keyPassword=YOUR_KEY_PASS
```

`android/app/build.gradle.kts` loads `android/key.properties` automatically when present and falls back to debug signing otherwise.

### 4. Optional Build-Time Configuration (`--dart-define`)

- **Purchase webhook / receipt verification HMAC secret**:
  By default `PURCHASE_HMAC_SECRET` is empty, and `PurchaseNotifyService` / `PurchaseVerifyService` skip remote calls. To enable them at build time:

  ```bash
  flutter build appbundle --release --dart-define=PURCHASE_HMAC_SECRET=your_secret
  ```

- **AdMob Unit IDs**:
  By default `lib/config/ad_ids.dart` and `android/app/src/main/AndroidManifest.xml` use Google's official public test IDs (`ca-app-pub-3940256099942544...`). You may override ad unit IDs via `--dart-define=ADMOB_APP_ID=...`, `ADMOB_INTERSTITIAL_ID`, `ADMOB_REWARDED_ID`, `ADMOB_REWARDED_INTERSTITIAL_ID`, and `ADMOB_APP_OPEN_ID`.

## License

This project statically links **eSpeak NG** (GPL-3.0+) via `sherpa_onnx`. Accordingly, **Voice Studio AI** is licensed under the **GNU General Public License v3.0 or later (`GPL-3.0-or-later`)**.

See [`LICENSE`](./LICENSE) for the full GPL-3.0 license text and [`NOTICE.md`](./NOTICE.md) for third-party notices.
