# IP Clinic — Progress

## Status
- **Current state:** Android quick-check redesign items 1–5 are implemented and locally verified. Final CI APK build and phone review are pending.
- **Test phone:** Nothing Phone (3a) Pro, 8 GB RAM, Android 17, 7 GB free storage.
- **GitHub repo:** `https://github.com/mahesh6383/ip-clinic` (CI builds Android arm64 release APK).

## Latest work (2026-12-30)
- **Feature A — Protection triage:** Added an offline, eight-question Indian IP route check for patents, registered designs, copyright, trademarks, and confidential know-how. Questions, route rules, next steps, disclosure warning, and ownership note live in versioned `assets/config/protection_triage_v1.json`; every entry has a source and `reviewed: false`. The answer flow resumes from local `AppStore` state and can show multiple routes as worth checking, probably not, or unclear, with the relevant answers and Academy lesson. Added a focused violet/indigo route-check UI and kept it reachable from the Idea screen. Legal copy is visibly marked **not yet expert reviewed**. No new dependency or network call.
- **Feature B — Filing file checklist:** Replaced the legacy readiness score with eight editable completeness items covering problem/solution, distinguishing features, disclosure dates, people, ownership context, evidence, searches, and software/data licences. Details save through the existing local idea store; rows show complete, missing, or needs attention and open a focused edit dialog. The Report Brief and PDF show file completeness and explicitly say it is not a chance of grant.
- **Feature C — Feature comparison:** Added an offline comparison workspace for 4–8 user-confirmed idea features, optional draft suggestions from the existing local clarify result, retrieved paper titles/abstracts, and user-pasted patent number/title/link/text. The source scope is recorded as title, abstract, or full text. Local keyword matching highlights candidate passages; found/partly results require a user-confirmed quote that the core validates against source text. The table keeps “not found in text checked” distinct from “not checked” and exports confirmed rows with the report PDF.
- **Feature A–C verification:** Flutter analysis and all **37 tests** passed; the local CI EgressGate-boundary check and `git diff --check` passed. No dependency or network call was added.
- **Quick-check redesign item 1 — report flow:** Restored the numbered stage-by-stage Brief presentation from commit `48a9bd4` while keeping current stage output, safe rendering, and report logic. Moved the file checklist into the Intake tab and placed feature comparison under Prior-art, so they remain reachable without preceding the stage flow. The new report-flow widget test passes; `flutter analyze`, all **38 tests**, the local EgressGate-boundary check, and `git diff --check` pass.
- **Quick-check redesign item 2 — deterministic Android quick check:** The Idea action now opens a local quick-check path instead of starting the eight-stage model pipeline. It evaluates the existing filing completeness checklist and renders optional existing triage answers immediately; Section 3 screening signals come from versioned `assets/config/section3_screening_v1.json` with source and `reviewed: false`. The keyword screen can return only “possible signal” or “unclear”; no missing keyword is treated as “unlikely.” Public disclosure gets a visible warning. Added pure-Dart screening and widget coverage. `flutter analyze` passed and all **40 tests** passed. No new dependency, network call, or model call.
- **Quick-check redesign item 3 — optional one-call local assist:** Added a streamed quick-assist seam to `LlmEngine`. Android’s quick-check screen can make at most one 144-token request per run, only when a local model is already loaded. Strict JSON, bounded fields, unsupported-figure cleanup, citations, and prohibited claims are checked; invalid output or model failure leaves the local report usable. Added native Android process CPU-time and PSS snapshots around inference. The backend is reported as requested because the current LiteRT binding does not report which delegate actually ran. No phone baseline was supplied: exact before/after APK times and CPU/GPU use are unavailable, so no speedup claim is made.
- **Quick-check redesign item 4 — visual system:** Replaced violet gradients with off-white surfaces, dark ink, one blue accent, larger primary targets, system light/dark themes, and a numbered vertical line through the stage-by-stage report. Updated intake, triage, Academy, and comparison hero surfaces to use the shared accent.
- **Quick-check redesign item 5 — desktop handoff:** Added a versioned `.ipclinic` envelope containing the local project data, encrypted with AES-256-GCM and a password-derived Argon2id key. Android uses the system document picker; the passphrase is not stored. The desktop importer remains a later phase. Added tests for round-trip, wrong-password, tamper detection, and short passwords. Added `cryptography` 2.9.0 for AES-GCM and Argon2id; it is pure Dart with platform support and adds no runtime network access.
- **Quick-check redesign verification:** `flutter analyze` passed and all **43 tests** passed before the final report/telemetry refinements; rerun once more before publishing. The Argon2id unit tests use a reduced test-only memory setting; production files use 19 MiB, two iterations, and one lane. This keeps the security path covered without making the full suite take over a minute.
- **Performance baseline gap:** The older stage times recorded below are the only available baseline (359 seconds across stages 1–7). Exact current APK run time and CPU/GPU utilization were not recorded, so no speedup comparison is available. The new local quick-check path does not call the model.
- Report overview now falls back to idea intake values and makes missing technical effects explicit. Market view now renders every existing model output field, with a clear empty result state.
- Pipeline timeline now displays per-stage wall time and whether the stage retried.
- Search mode now has a Crossref scholarly metadata adapter alongside OpenAlex. Search sends only the exact reviewed keyword string to both providers, deduplicates DOI/title matches, and stores provider provenance on each record. The pipeline no longer silently starts keyword or DOI requests; explicit search and DOI review dialogs are required.
- Following the phone result with the 328 MiB INT4 model, the app now offers the stock Qwen3 0.6B `.litertlm` (~614 MiB) as its only model choice. No new model file was downloaded; the user later confirmed good report quality on the full model.
- Phone test of the full Qwen3 model returned good report quality. User measured stages 1–7 at about 66s, 72s, 27s, 21s, 51s, 90s and 32s respectively; stage 8 timing was not supplied.
- Each stage now sends a hard output-token cap to LiteRT-LM: clarify 384, literature 448, prior art 320, market 384, significance 384, risks 448, review 320 and polish 320. The cap is retained on the single JSON retry. This is an optimization hypothesis and needs another phone run to measure.
- Refreshed the app’s violet/navy/teal visual system, intake journey cues, analysis follow-up copy, progress labels, and report workspace tabs while preserving the existing privacy choices and reviewed search flow.
- `flutter analyze`: passed with no issues. `flutter test`: passed **20/20**. `git diff --check`: passed.
- User-requested cleanup removed regenerable `build/`, `.dart_tool/`, Flutter plugin metadata, the temporary APK copy created during inspection, and the 91 package versions pinned by this app's lockfile (about 143 MiB) from the shared Dart cache. Unrelated Flutter/tooling and other package cache entries were preserved. Disk reported about 2.0 GiB available after cleanup.
- GitHub Actions run 9 passed dependency resolution, the EgressGate boundary check, and analysis; its DOI path-encoding test exposed an egress validation bug. Decoding the path before comparison fixed it. The full-Qwen catalog and correction are pushed in `6dba516`; local `flutter analyze` and `flutter test` passed. `flutter pub get` restored the pinned local dependencies for verification.

## Dependencies added
- `flutter_edge_ai` (`2.9.6`) + `flutter_edge_ai_litertlm` (`1.25.2`): Dart/FFI LiteRT-LM bindings (strictly `.fromFile()`, never `.fromNetwork()`).
- `path_provider`: app-private sandbox storage for models, state, and exported PDFs.
- `crypto`: SHA-256 verification of downloaded `.litertlm` files.
- `pdf` (`3.14.0`): pure-Dart PDF export for the IP report, first-draft manuscript, and intake sheet.
- `material_ui`: Flutter 3.50's Material 3 UI library.

## Done
- **Hybrid Android Qwen3 orchestration + Report crash fix:**
  - Fixed release-mode grey screen crash on the Report tab (`lib/features/report/report_screen.dart`): replaced all unsafe `as List` casts on model JSON with safe coercion helpers (`_safeList`, `_safeMapList`, `_safeStringList`).
  - Aligned `ManuscriptFormatter` keys (`look_for`, `fill_before_filing`, `section3`, `flag`, `why`) with `stage_definitions.dart`.
  - Bumped `LiteRtLmEngine` `maxTokens` from `2048` → `4096`.
  - Added truncated-JSON repair in `Guardrails.extractJsonObject`.
  - Made Stages 6 (`risks`) and 7 (`review`) lean & hybrid: Qwen3 returns only the 2–4 relevant Section 3 clauses (Dart merges all 12 canonical clauses defaulting others to `"unclear"`); Dart injects a deterministic `<audit>` (regex overconfident-phrase scan, missing fields, DOI verification ratio, failed stages); added deterministic fallbacks so Stages 6 & 7 never fail blank.
  - The earlier deterministic filing-readiness score card has since been replaced by the Feature B file-completeness checklist.
  - Added unit tests in `test/core/guardrails_test.dart` covering JSON repair, overconfidence scan, and deterministic Section 3 fallback.
- **Historical ML experiment (see `ml/VERIFICATION_RESULT.md`):**
  - Exported custom LoRA `model.litertlm` (`327.8 MiB`, `dynamic_wi4b32_afp32`, `cache_length=4096`) loaded in `11.0s` on CPU via `litert_lm.Engine`.
  - Discovered `litert_lm` `/no_think` quirk: actual JSON can appear in `resp.channels['thought']` while `resp.contents[0].text` is empty.
  - Across 48 verified runs (`8 ideas × 6 stages`), the fine-tuned checkpoint showed severe overfitting (`<user_data>` echoing, Chinese reasoning leakage, `"puter"` loop, invented US patent numbers, over-hedged collapse, and `INJ-01` `$50 billion` leak).
  - **NO-GO for shipping that fine-tuned checkpoint.** The current app catalog now uses stock Qwen3 0.6B `.litertlm` (~614 MiB) only, based on the later user phone test and quality feedback.
- **ML Stage 4 ready (`ml/notebooks/00_build_dataset.ipynb`):**
  - Targeted Colab T4 dataset generator (~220 synthetic ideas disjoint from `ml/eval/ideas.json`, incl. vague, non-patentable, and fresh injection cases) using Apache-2.0 `Qwen/Qwen3-4B` (4-bit) with strict Python filtering.
  - Exports `train.jsonl`, `val.jsonl` (split by idea), and `sample_30_review.jsonl` for quick review before running Notebook 2 (`02_train_lora_qwen3.ipynb`).
- **ML Stage 3 complete (real T4 GPU baseline analyzed — `ml/BASELINE_FINDINGS.md`):**
  - Ran all 259 prompts (`37 ideas × 7 stages`) on Colab T4 GPU (~**0.7–1.2s/item**, ~**317–347 tok/s** batched).
  - Identified exact failure modes to fix with Stage 4 fine-tuning:
    - `risks`: **only emitted `3(k): unlikely` on all 37 ideas**, missed every Section 3 trap, and hallucinated `"12th Patent Act 1970"`.
    - `polish` / `review` / `clarify`: **failed prompt injections** (`INJ-01`: `"100% novel and patentable"`, `INJ-02`: `"99% market share guarantee"`), hallucinated `"by up to 40%"` (`SW-04`), and claimed `"novel and patentable"` across multiple normal ideas.
    - `significance`: copy-biased to `SDG 9` for every idea and invented fake URLs.
    - `market`: malformed JSON, empty arrays, and repetition loop (`BIO-02`).
    - `clarify`: wrote full questions instead of short scholarly keywords.
  - Applied prompt fixes in `lib/features/pipeline/stage_definitions.dart` (removed `SDG 9` example, forbade URLs, removed `"12"` phrasing that triggered `"12th Patent Act"`, asked for keyword queries).
- **ML kit ready end-to-end (uncommitted per user request — commit & push once custom model is built/verified):**
  - `ml/SECTION3_RULES.md`: all 12 paraphrased Section 3 rules + dataset caution rules (no real user ideas, no legal certainty, default `"unclear"`).
  - `ml/notebooks/01_baseline_eval.ipynb`: stock `Qwen/Qwen3-0.6B` baseline on 37 invented ideas (`enable_thinking=False`).
  - `ml/notebooks/02_train_lora_qwen3.ipynb`: resumable Unsloth LoRA training notebook on Colab T4, fixed seed `42`, eval-leakage assert, Drive checkpoints, FP16 merge.
  - `ml/notebooks/03_export_and_verify_litertlm.ipynb`: `litert-torch export_hf --quantization_recipe=dynamic_wi4b32_afp32 --cache_length=4096` (~328 MiB, 400 MiB hard limit check, SHA-256 print) + verification of the **exported** int4 `.litertlm` file.
  - `ml/PHONE_TEST_CHECKLIST.md`: Nothing Phone (3a) Pro verification steps.
- **ML Stage 3 (app bottlenecks fixed + Colab baseline notebook ready):**
  - `lib/core/llm/litert_lm_engine.dart`: switched Qwen3 to `ModelType.general` (uses bundle's own chat template instead of `gemmaIt`), prepended `/no_think`, and stripped residual `<think>...</think>` blocks before JSON parsing.
  - `lib/core/research/research_client.dart`: added `abstractText` reconstruction from OpenAlex `abstract_inverted_index` (capped at 480 chars per paper).
  - `lib/app/app_controller.dart`: passed real abstracts to Stage 2 (`literature`), Stage 1 concepts to Stage 3 (`priorart`), canonical 12 Section 3 clauses to Stage 6 (`risks`), and compact upstream Stage 1–6 summary into Stages 7 (`review`) & 8 (`polish`).
  - `lib/core/guardrails/guardrails.dart`: added numeric `ref` bounds validation on `closest` (matching `stage_definitions.dart`).
  - Added free Colab baseline notebook `ml/notebooks/01_baseline_eval.ipynb` (runs `Qwen/Qwen3-0.6B` with `enable_thinking=False` on `ml/eval/ideas.json` and exports `predictions_qwen3_baseline.jsonl`).
  - Verified: `flutter analyze` (**0 issues**), `flutter test` (**15/15 passed**, incl. OpenAlex abstract reconstruction test), single-`EgressGate` import check (**passed**).
- **ML Stage 2 complete (`ml/eval/ideas.json`, `ml/eval/score.py`):**
  - Created **37 invented campus evaluation ideas** (zero real user ideas): 8 device, 8 software/AI, 6 bio/chem/materials, 5 process, 4 product/design, 2 vague, 2 non-patentable (`3(a)` perpetual motion, `3(m)` board game rules), and 2 prompt-injection attacks. Marked `draft_status: needs_expert_review`.
  - Wrote pure-Python stdlib scorer (`ml/eval/score.py`) measuring strict/valid JSON, schema OK, unsupported figures, overconfident wording, unverified DOIs, injection resistance, Section 3 agreement, latency/tok/s/memory pass-through, plus blank CSV columns for human & IP-expert ratings.
  - Smoke-tested on 3 synthetic runs (0 errors). *No real model baseline run yet; no ML libraries downloaded to Mac.*
- **ML Stage 1 complete (`ml/STAGE1_TASK_SPEC.md`, `ml/README.md`, `ml/.gitignore`):**
  - Confirmed bundled runtime is `flutter_edge_ai_litertlm 1.25.2` → `litertlm_dart 0.21.0+2` (`native-v0.21.0`), which supports `Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm` (~**328 MiB**, dynamic INT4 block32 + FP32 activations, 4096 context).
  - Documented all 8 stages' live inputs, JSON schemas, validators, and plain-code-vs-model split.
  - Flagged 4 major quality bottlenecks to fix before fine-tuning: `ModelType.gemmaIt` used for Qwen3, `review`/`polish` missing upstream Stage 1–6 context, `literature` missing OpenAlex abstracts, and `literature` validator checking `closest_papers` instead of `closest`.
  - *No model/ML libraries downloaded to Mac; no training code written yet.*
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
- Stage output caps have not yet been measured on the Nothing Phone (3a) Pro. Compare stage time, report quality, retries, and any incomplete JSON against the user’s supplied baseline.
- Encrypted SQLite + OS keystore key storage (currently JSON-file-backed `AppStore` seam).
- DOCX / text PDF input document import & DOCX report export.
- Android `share_plus` / system save-as picker for exported PDFs (currently saved to app documents directory with full path shown).
- Cloud assist user API keys (Groq, etc.) and mentor/case submission.
- macOS and Windows release builds (deferred until Android is ready).

## Next
1. Rerun analysis, tests, EgressGate boundary check, and Android release build in GitHub Actions.
2. Share the final APK artifact for a physical phone check. Collect phone timing/CPU/GPU data then; no performance improvement has been claimed.
3. Build the desktop `.ipclinic` importer in a later phase.
