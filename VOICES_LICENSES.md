# Voice Studio AI - Voice Model Licenses & Audit

This document details the license compliance and suitability audit for all voice models considered and bundled for the offline TTS engine (`sherpa_onnx` + Piper VITS ONNX models).

## License Audit & Selection Criteria

**Rule**: Any voice model whose dataset license or model card forbids commercial redistribution (e.g. Non-Commercial `NC` clauses, research-only restrictions, or proprietary "All Rights Reserved" copyrights) **MUST BE DROPPED**. Only models with permissive open-source licenses allowing commercial redistribution (e.g., CC0, CC BY 4.0, CC BY-SA 4.0, Public Domain) are accepted.

---

## 1. Bundled Voices (Approved & Permissive)

| Language | Voice Name | Gender / Quality | Model Type | Dataset & Source | License | Commercial Redistribution |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: |
| **Turkish (tr_TR)** | `fahrettin` | Male / Medium | VITS INT8 ONNX | [NabuCasa voice-datasets](https://github.com/NabuCasa/voice-datasets) | **CC0 (Public Domain)** | **ALLOWED** |
| **English (US, en_US)** | `ljspeech` | Female / Medium | VITS INT8 ONNX | [Keith Ito LJ-Speech Dataset](https://keithito.com/LJ-Speech-Dataset/) | **Public Domain (CC0)** | **ALLOWED** |
| **English (UK, en_GB)** | `alba` | Female / Medium | VITS INT8 ONNX | [Edinburgh DataShare (CSTR)](https://datashare.ed.ac.uk/handle/10283/3270) | **CC BY 4.0** | **ALLOWED** |
| **German (de_DE)** | `thorsten` | Male / Low | VITS INT8 ONNX | [Thorsten Mueller German TTS](https://github.com/thorstenMueller/Thorsten-Voice) | **CC0 (Public Domain)** | **ALLOWED** |

### Bundled Model Sizes & Budget Compliance
- `espeak-ng-data.zip` (shared phonetic data): **~3.2 MB compressed** (~17.2 MB uncompressed)
- `tr_TR-fahrettin-medium.onnx` + `tokens.txt`: **17.8 MB**
- `en_US-ljspeech-medium.onnx` + `tokens.txt`: **17.8 MB**
- `en_GB-alba-medium.onnx` + `tokens.txt`: **17.8 MB**
- `de_DE-thorsten-low.onnx` + `tokens.txt`: **17.8 MB**

**Total Bundled Size:** **~74.5 MB**  
**Budget Limit:** **<= 120 MB**  
**Status:** **PASSED (Well within budget)**

---

## 2. Audited & Dropped Voices (Rejected due to Restrictive Licenses)

| Language | Voice Name | Quality | License in MODEL_CARD / Source | Reason for Rejection |
| :--- | :--- | :--- | :--- | :--- |
| **Turkish (tr_TR)** | `dfki` | Medium | CC BY-NC-SA 4.0 | **NC (Non-Commercial)**: Forbids commercial redistribution. |
| **English (US)** | `lessac` | Low / Medium | Blizzard 2013 Research Agreement | **Research Only**: Non-commercial research license only. |
| **English (US)** | `ryan` | Low / Medium | CC BY-NC-SA 4.0 (RyanSpeech Kaggle) | **NC (Non-Commercial)**: Forbids commercial redistribution. |
| **English (UK)** | `alan` | Low / Medium | Mycroft Mimic3 (`apope_low`) | **Proprietary**: "All Rights Reserved" copyright. |
| **Arabic (ar_JO)** | `kareem` | Low / Medium | Derived from Lessac; [AliMokhammad/arabicttstrain](https://github.com/AliMokhammad/arabicttstrain) | **No open license & Lessac derived**: Blizzard research-only restriction applies. |
| **Arabic (ar_JO)** | `SA_dii` | High / Medium | CC BY-NC-SA 4.0 | **NC (Non-Commercial)**: Explicitly states commercial use not allowed. |
| **Arabic (ar_JO)** | `SA_miro` | High / Medium | CC BY-NC-SA 4.0 | **NC (Non-Commercial)**: Forbids commercial redistribution. |

---

## 3. License Attribution Notices

### Turkish Voice: Fahrettin (tr_TR)
- Dataset: Nabu Casa voice-datasets (Fahrettin)
- License: Creative Commons Zero v1.0 Universal (CC0)
- Notice: The work is dedicated to the public domain.

### US English Voice: LJSpeech (en_US)
- Dataset: The LJ Speech Dataset by Keith Ito and Linda Johnson
- License: Public Domain
- Notice: Dedicated to the public domain; unrestricted use and redistribution.

### British English Voice: Alba (en_GB)
- Dataset: CSTR Alba Dataset (Edinburgh DataShare)
- License: Creative Commons Attribution 4.0 International (CC BY 4.0)
- Attribution: "Audio recordings and text copyright (c) The University of Edinburgh and contributors, licensed under CC BY 4.0."

### German Voice: Thorsten (de_DE)
- Dataset: Thorsten-Voice Open Source German TTS Dataset by Thorsten Müller
- License: Creative Commons Zero v1.0 Universal (CC0)
- Notice: The work is dedicated to the public domain.

### eSpeak NG Phoneme Data & Library
- Package: eSpeak NG phonetic library and dictionary data
- License: GNU General Public License v3.0 (GPL-3.0+)
- Notice: Statically linked into `libsherpa-onnx-c-api.so` for phonemizing text inputs into phoneme IDs.

---

## 4. espeak-ng licence risk for a closed-source commercial app

1. **Static Linking in Native Binaries:** `sherpa_onnx 1.13.8` statically links `libespeak-ng` directly into its native binaries (`libsherpa-onnx-c-api.so`). While sherpa_onnx itself is distributed under the Apache 2.0 license, static inclusion of `espeak-ng` introduces GPL-3.0 code into the compiled `.so` library.
2. **Copyleft & Commercial Proprietary Risk:** The GNU General Public License v3.0 (GPL-3.0) contains strong copyleft requirements. Distributing a closed-source commercial Android APK/AAB containing statically linked GPL-3.0 binaries constitutes distribution of a "combined work", requiring the entire application source code to be released under GPL-3.0.
3. **Phonetic Data Bundling:** The bundled `espeak-ng-data.zip` runtime asset is also subject to GPL-3.0, further enforcing copyleft terms on distributed packages.
4. **Conclusion for Proprietary Apps:** Shipping `com.hucrem.clone` as a closed-source commercial app with Piper TTS via `sherpa_onnx 1.13.8` carries a serious GPL compliance risk. Closed-source commercial vendors must either open-source their app under GPL-3.0, negotiate a commercial dual-license, or migrate to a non-GPL TTS pipeline.

### Alternative sherpa-onnx TTS Model Families (No espeak-ng) & Turkish Support

- **Meta MMS TTS (`vits-mms-tur`):**
  - Architecture: VITS character-level model (reads `tokens.txt` directly without any phonemizer or espeak-ng).
  - Turkish Support: Yes (`tur` checkpoint trained on Turkish Bible/Common Voice).
  - Commercial Redistribution: **NOT ALLOWED** (Licensed under **CC BY-NC 4.0** - Non-Commercial restriction).
- **Coqui-TTS (Turkish VITS / Glow-TTS models):**
  - Architecture: VITS with character tokenization.
  - Turkish Support: Community checkpoints exist on Coqui/HuggingFace.
  - Commercial Redistribution: **unverified** (Most Turkish community checkpoints use CC BY-NC-SA or lack clear commercial dataset clearance; runtime conversion to sherpa-onnx is unverified).
- **F5-TTS / E2-TTS (Diffusion-based zero-shot):**
  - Architecture: Non-autoregressive flow-matching without phonemizers.
  - Turkish Support: Multilingual checkpoints, but heavy footprint (>300 MB) and no verified Turkish-focused lightweight INT8 ONNX checkpoint for mobile.
  - Commercial Redistribution: **unverified**.
- **Kokoro-TTS:**
  - Architecture: StyleTTS2-derived ONNX.
  - Turkish Support: No official Turkish voice model available; uses Misaki/espeak phonemizer for non-English languages.
  - Commercial Redistribution: Apache 2.0, but **unverified** / unavailable for Turkish.
- **Summary:** Currently, there is **no verified**, commercially-redistributable, non-GPL pre-trained model for Turkish supported in sherpa-onnx that avoids espeak-ng. Any commercial vendor wishing to remain fully closed-source must train a custom character-based VITS/Matcha model from scratch on CC0/public domain Turkish audio data.
