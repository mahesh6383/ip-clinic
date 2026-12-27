# IP Clinic — Progress

## Status
- **Current state:** Android-focused full app build ready for GitHub Actions APK generation (`macOS` and `Windows` paused for later per user request). Includes one-tap sandboxed model download & auto-setup, progressive/adaptive questioning, OpenAlex + Crossref keyword-only research client, first-draft IP manuscript generator, pure-Dart PDF export, and redesigned Material 3 UI.
- **Test phone:** Nothing Phone (3a) Pro, 8 GB RAM, Android 17, 7 GB free storage.
- **GitHub repo:** `https://github.com/mahesh6383/ip-clinic` (CI builds Android arm64 release APK).

## Dependencies added
- `flutter_edge_ai` (`2.9.6`) + `flutter_edge_ai_litertlm` (`1.25.2`): Dart/FFI LiteRT-LM bindings (strictly `.fromFile()`, never `.fromNetwork()`).
- `path_provider`: app-private sandbox storage for models, state, and exported PDFs.
- `crypto`: SHA-256 verification of downloaded `.litertlm` files.
- `pdf` (`3.14.0`): pure-Dart PDF export for the IP report, first-draft manuscript, and intake sheet.
- `material_ui`: Flutter 3.50's Material 3 UI library.

## Done
- **Upgraded UX & pipeline to match `ip-clinic-cf` web reference:**
  - **Brand & theme:** Electric Violet (`#6B52E6`), Royal Indigo (`#2D49D6`), Soft Lavender (`#F6F3FF`) Material 3 theme matching the web prototype.
  - **Automated pause-and-resume 8-step pipeline (`lib/app/app_controller.dart`, `lib/features/pipeline/pipeline_screen.dart`):** Step 1 (`clarify`) runs automatically → pauses with targeted progressive follow-up questions generated from `clarity_flags` + idea kind and an explicit **Submit & Continue Steps 2–8** (plus **Skip**) button → automatically runs Steps 2–8 (auto-fetching real OpenAlex papers on Step 2 and checking Crossref DOIs on Step 7 when Search mode is enabled) → opens the live Report!
  - **Live human-readable Report (`lib/features/report/report_screen.dart`):** 3 tabs (**Brief** with all 7 rendered cards & Section 3 checklist, **Intake Sheet** with per-field Copy buttons, **Manuscript** first draft) + **Save PDF**.
  - **Gamified IP Academy mini-LMS (`assets/academy/academy_modules.json`, `lib/features/academy/academy_screen.dart`):** Ported all 6 full modules from `academy-data.js` with progress ring, XP counter, lesson slides (+10 XP), interactive activities (`classify`, `order`, Boolean `builder`, +20 XP), 4-question quizzes (3/4 pass, instant feedback, bonus XP), and **IP Foundations Badge & Certificate** screen.
  - **Verified locally:** `flutter analyze` (0 issues), `flutter test` (15/15 passed), single-`EgressGate` import check passed.
- **Confirmed on device:** One-tap `Qwen3 0.6B` download and local model loading worked smoothly on the Nothing Phone (3a) Pro.
- **Fixed release APK `INTERNET` permission** (`android/app/src/main/AndroidManifest.xml`) so `EgressGate` can perform confirmed one-time model downloads and Search-mode OpenAlex/Crossref requests in release builds (was causing `SocketException: Failed host lookup: 'huggingface.co'` on device). Also updated app launcher label to `IP Clinic`.
- **One-tap local model download & auto-setup:**
  - `lib/core/egress/egress_gate.dart`: added `downloadToFile()` with HTTP Range resume, pause/cancel, explicit confirmation, and audit logging.
  - `lib/core/llm/model_downloader.dart`: downloads directly into `<appSupport>/models/`, verifies SHA-256 when pinned, promotes `.part` → final file, and clears models on `Delete everything`.
  - `lib/core/llm/model_manifest.dart`: updated `ModelCatalog` with `Qwen3 0.6B (Light)` (~614 MB, ungated Apache 2.0, one-tap no login), `Gemma 4 E2B (Standard)` (~2.58 GB, SHA-256 pinned, requires free HF read token), and `Gemma 3 1B (Light)` (~557 MB, requires free HF read token).
  - `lib/features/onboarding/model_setup_panel.dart`: reusable onboarding & settings download/setup card with size disclosure, progress bar, pause/resume, and auto-load.
- **Safe online research (keywords & DOIs only):**
  - `lib/core/research/research_client.dart`: OpenAlex keyword search and Crossref DOI verification strictly gated through `EgressGate` (zero idea text leaves the device).
- **Progressive questioning & IP manuscript drafting:**
  - `lib/features/intake/intake_screen.dart`: streamlined to just the 4 core fields + category chips + disclosure toggle.
  - `lib/features/pipeline/pipeline_screen.dart`: human-readable stage cards, Section 3 status pills, dynamic adaptive follow-up questions surfaced *after* Stage 1 (`clarify`), and retrieved literature card with Crossref verification button.
  - `lib/features/report/manuscript_formatter.dart` + `lib/features/report/pdf_exporter.dart` + `lib/features/report/report_screen.dart`: 3-tab Report workspace (**Manuscript**, **Full Report**, **Intake Sheet**) with pure-Dart **Save PDF** export.
- **Verified locally:**
  - `flutter analyze`: **0 issues**
  - `flutter test`: **15 / 15 passed** (`egress_gate_test.dart`, `guardrails_test.dart`, `research_and_manuscript_test.dart`, `widget_test.dart`)
  - Single-`EgressGate` grep check: **passed**

## Not yet built / not yet tested
- Not yet tested with a real `.litertlm` model on the Nothing Phone (3a) Pro (test both `Qwen3 0.6B` one-tap and `Gemma 4 E2B`).
- Encrypted SQLite + OS keystore key storage (currently JSON-file-backed `AppStore` seam).
- DOCX / text PDF input document import & DOCX report export.
- Android `share_plus` / system save-as picker for exported PDFs (currently saved to app documents directory with full path shown).
- Cloud assist user API keys (Groq, etc.) and mentor/case submission.
- macOS and Windows release builds (deferred until Android is ready).

## Next
1. Download the new Android APK from GitHub Actions (`https://github.com/mahesh6383/ip-clinic/actions`).
2. Test one-tap `Qwen3 0.6B` download & auto-setup on the Nothing Phone (3a) Pro, run the full 8-stage pipeline, fetch real OpenAlex papers, verify DOIs, and export a PDF manuscript draft.
3. Add encrypted SQLite + OS keystore, DOCX/PDF import & share sheet, then benchmark `Gemma 4 E2B` quality vs `Qwen3 0.6B`.
