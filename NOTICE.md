# Third-Party Notices & Open Source Licenses

Voice Studio AI (`com.hucrem.clone`) is released under the **GNU General Public License v3.0 or later (GPL-3.0-or-later)**. See [`LICENSE`](./LICENSE) for the full license text.

This application incorporates the following third-party components and voice datasets:

## Native Speech Synthesis & Phonemization

### eSpeak NG
- **Component**: eSpeak NG phonetic library (statically linked inside `sherpa_onnx` native binaries) and bundled `assets/espeak-ng-data.zip` dictionary/phoneme data
- **License**: GNU General Public License v3.0 or later (**GPL-3.0+**)
- **Upstream**: https://github.com/espeak-ng/espeak-ng
- **Compliance Note**: Because `libespeak-ng` is statically linked into `libsherpa-onnx-c-api.so`, this application is distributed under **GPL-3.0-or-later**.

### sherpa-onnx
- **Component**: `sherpa_onnx` (`1.13.8`) offline neural speech inference engine (Next-gen Kaldi)
- **License**: **Apache License 2.0**
- **Upstream**: https://github.com/k2-fsa/sherpa-onnx

### Piper VITS TTS Architecture
- **Component**: Piper ONNX VITS voice models
- **Upstream**: https://github.com/rhasspy/piper

---

## Bundled Voice Models (Commercial-Permissive Datasets)

Full audit details are preserved in [`VOICES_LICENSES.md`](./VOICES_LICENSES.md).

| Language | Voice Model | Dataset / Source | License |
| :--- | :--- | :--- | :--- |
| Turkish (`tr_TR`) | `tr_TR-fahrettin-medium` | [Nabu Casa voice-datasets](https://github.com/NabuCasa/voice-datasets) | **CC0 1.0 (Public Domain)** |
| English US (`en_US`) | `en_US-ljspeech-medium` | [The LJ Speech Dataset](https://keithito.com/LJ-Speech-Dataset/) (Keith Ito & Linda Johnson) | **Public Domain (CC0)** |
| English UK (`en_GB`) | `en_GB-alba-medium` | [CSTR Alba Dataset (Edinburgh DataShare)](https://datashare.ed.ac.uk/handle/10283/3270) | **CC BY 4.0** |
| German (`de_DE`) | `de_DE-thorsten-low` | [Thorsten-Voice](https://github.com/thorstenMueller/Thorsten-Voice) (Thorsten Müller) | **CC0 1.0 (Public Domain)** |

### Required Attribution (CC BY 4.0)
- **Alba (`en_GB`)**: "Audio recordings and text copyright (c) The University of Edinburgh and contributors, licensed under CC BY 4.0."

---

## Flutter & Dart Dependencies

This app is built with Flutter (BSD-3-Clause) and Dart packages listed in [`pubspec.yaml`](./pubspec.yaml) and [`pubspec.lock`](./pubspec.lock) (including `audioplayers`, `archive`, `crypto`, `device_info_plus`, `file_picker`, `google_mobile_ads`, `http`, `in_app_purchase`, `package_info_plus`, `path_provider`, `permission_handler`, `share_plus`, `shared_preferences`, and `sherpa_onnx`), each governed by its respective open-source license.
