# IP Clinic — Progress

## Status
- **Current state:** Full runnable app skeleton built end-to-end (Android, macOS, Windows targets scaffolded; iOS omitted). Ready for local preview testing, GitHub Actions builds, and physical Android device testing with a `.litertlm` model.
- **Test phone:** Nothing Phone (3a) Pro, 8 GB RAM, Android 17, 7 GB free storage.
- **Dev machine:** MacBook Air M2, 8 GB RAM, VS Code (`8.5 GiB` free before `pub add` / native lib cache).
- **Bonus test machine:** Windows laptop (Ryzen 5, integrated Radeon, 1 TB HDD, 8 GB RAM).

## Dependencies added (minimal set)
- `flutter_edge_ai` (`2.9.6`) + `flutter_edge_ai_litertlm` (`1.25.2`): Dart/FFI LiteRT-LM bindings for `.litertlm` on-device inference (used strictly with `.fromFile()`, never `.fromNetwork()`).
- `path_provider`: locates the OS app support directory for local state storage.
- `crypto`: SHA-256 checksum verification support for downloaded model files.
- `material_ui`: Flutter 3.50's standard Material 3 UI library (replaces deprecated `package:flutter/material.dart`).

## Done
- Initialized `git` repository and minimal Android + Flutter CLI toolchain (`Flutter 3.50.1`, `Dart 3.14.0`, `Temurin JDK 17`, `Android SDK 36.0.0`, `adb 37.0.3`).
- Scaffolded Flutter app (`android`, `macos`, `windows`; `minSdk = 30`, `arm64-v8a`, `proguard-rules.pro` keeping `com.google.ai.edge.litertlm.**`).
- Built core modules:
  - `lib/core/egress/egress_gate.dart`: single network gate enforcing **Local only** (default), **Search**, and **Cloud assist**, plus readable audit log.
  - `lib/core/llm/`: `LlmEngine` interface, `LiteRtLmEngine` (`.fromFile()` only), `FakeLlmEngine` (simulated preview & tests), `ModelCatalog` (`Light` + `Standard` tiers).
  - `lib/core/guardrails/guardrails.dart`: JSON extraction, retry-once, unsupported figure scrubber (preserves `3(k)` and `SDG 9`), unverified citation stripping, Section 3 default `"unclear"`, document chunker, deterministic patent-search URL builder, mandatory disclaimer.
  - `lib/core/storage/app_store.dart`: local persistence seam with `deleteEverything()` (ready to swap in encrypted SQLite + OS keystore).
- Built editable JSON assets:
  - `assets/config/follow_up_questions.json` (all 6 idea kinds).
  - `assets/academy/academy_modules.json` (6 offline modules marked `"needs expert review"`, quizzes, glossary).
- Built all 5 app screens with persistent privacy-mode chip in AppBar:
  - `Intake` (idea form, dynamic follow-ups, disclosure dates, close work, intake sheet fields, sample-idea loader).
  - `Analyze` (8-stage pipeline runner, Light-tier heads-up, JSON edit, re-run, guardrail warnings, deterministic patent links).
  - `Report` (mandatory disclaimer + Markdown report/intake sheet + copy to clipboard).
  - `Academy` (6 modules, quizzes, completion badge, glossary).
  - `Settings` (privacy modes, Light/Standard model picker, local `.litertlm` loader with GPU/CPU toggle, `EgressGate` audit log, `Delete everything`).
- Added `.github/workflows/ci.yml` (single-egress check, `flutter analyze`, `flutter test`, and Android APK / macOS / Windows release build jobs).
- Verified:
  - `flutter analyze`: **0 issues**
  - `flutter test`: **12 / 12 passed** (`egress_gate_test.dart`, `guardrails_test.dart`, `widget_test.dart`)
  - Single-egress grep check: **passed**

## Not yet built / not yet tested
- Not yet built or run on a physical Android phone (`Nothing Phone (3a) Pro` not yet connected to `adb`).
- Real `gemma-4-E2B-it.litertlm` model has not been downloaded or benchmarked yet.
- Encrypted SQLite + OS keystore key storage (currently JSON-file-backed `AppStore` seam).
- DOCX / text PDF document import and PDF / DOCX report export (currently Markdown copy-to-clipboard).
- Online outbox + OpenAlex/Crossref adapters (Search mode) and user API key storage (Cloud assist).
- Mentor directory and case submission (later phase).
- macOS / Windows release builds not yet run in GitHub Actions.

## Open problems
- First `flutter build apk --debug --target-platform android-arm64` downloaded `ndk/28.2.13676358` (2.8 GB), `platforms/android-35`, and checksum-verified `litertlm-android_arm64.tar.gz` (90 MB), then hit `No space left on device` during `:app:compileFlutterBuildDebug` (**1.0 GiB free** on `/`).
- Freeing ~1.5–2 GB (or building in GitHub Actions via `.github/workflows/ci.yml`) will complete the APK build immediately since all Gradle/NDK/LiteRT-LM downloads are already cached.

## Next
1. Connect Nothing Phone (3a) Pro via USB debugging and test building/installing the APK (`flutter build apk --debug --target-platform android-arm64`).
2. Push `gemma-4-E2B-it.litertlm` (after explicit confirmation) and record real load time, tokens/sec, peak memory, valid-JSON rate, and output quality on the 5 sample ideas.
3. Add encrypted SQLite + OS keystore, DOCX/PDF import & export, and OpenAlex/Crossref outbox.
4. Push repo to GitHub to run `.github/workflows/ci.yml` for Android, macOS, and Windows artifacts.
