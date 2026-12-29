# IP Clinic — On-Device ML (`ml/`)

Goal: Make **Qwen3 0.6B** measurably better and smaller (**~328 MiB**, hard limit 400 MB) for IP Clinic's 8-stage on-device pipeline — without sending any user data off the device.

## Constraints
- **No model or ML library downloads on the dev Mac** (very tight disk). All training and `litert-torch` export run in a free Colab GPU notebook.
- **Test phone:** Nothing Phone (3a) Pro, 8 GB RAM, Android 17.
- **Bundled runtime:** `flutter_edge_ai_litertlm 1.25.2` → `litertlm_dart 0.21.0+2` (`native-v0.21.0`). Because `0.21.0 >= 0.19.0`, the `dynamic_wi4b32_afp32` int4 GPU path (328 MiB, 4,096 context) is supported by our bundled runtime.
- **Privacy:** Zero real user ideas in any dataset. Never print or commit tokens.
- **Large files:** Ignored by `ml/.gitignore`.

## Plan (one stage at a time, adapted to this repo)
1. **Task spec** (`STAGE1_TASK_SPEC.md`) — *done, awaiting approval*
2. **Evaluation set & scorer** — 30–50 invented ideas + automated scoring script (leaving human/expert columns)
3. **App & prompt fixes + baseline** — fix the code-level quality bottlenecks first, then score stock `Qwen3-0.6B.litertlm` vs `Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm` (328 MiB)
4. **Targeted dataset** — only for stages that still score poorly after prompt/context/schema fixes
5. **Colab LoRA training** — Qwen3 0.6B with thinking disabled, Drive checkpoints, resumable
6. **Colab export** — `litert-torch export_hf --quantization_recipe=dynamic_wi4b32_afp32` (cache 4096)
7. **Verification** — score the *exported* int4 `.litertlm` model vs baseline, stage by stage, then phone test steps
8. **Integration (only if it wins)** — add to `ModelCatalog` with pinned SHA-256, keep stock fallback, run CI

## Status
- **Stage 1 complete** — [STAGE1_TASK_SPEC.md](STAGE1_TASK_SPEC.md)
- **Stage 2 complete** — 37 invented eval ideas ([eval/ideas.json](eval/ideas.json)) & pure-stdlib scorer ([eval/score.py](eval/score.py))
- **Stage 3 complete** — real T4 GPU baseline run on all 259 prompts analyzed in [BASELINE_FINDINGS.md](BASELINE_FINDINGS.md). Top fine-tuning priorities: `risks` (was outputting only `3(k)`!), `polish` (unsafe `"novel and patentable"` + empty `fill_before_filing`), `market` (malformed JSON/loops), `clarify` (keyword queries vs questions), plus injection resistance.
- **Stage 4 ready** — targeted dataset generator notebook ([notebooks/00_build_dataset.ipynb](notebooks/00_build_dataset.ipynb)) using Apache-2.0 `Qwen/Qwen3-4B` in 4-bit on Colab T4 with strict Python quality gates (all 12 Section 3 clauses, no `"novel and patentable"`, no fake URLs/percentages, keyword-only queries, zero eval overlap) + `sample_30_review.jsonl` export.
- **Stages 5–7 ready (Colab-first, zero Mac disk bloat):**
  - Section 3 dataset & caution rules: [SECTION3_RULES.md](SECTION3_RULES.md)
  - LoRA training notebook (Unsloth, resumable Drive checkpoints, leakage check): [notebooks/02_train_lora_qwen3.ipynb](notebooks/02_train_lora_qwen3.ipynb)
  - INT4 `.litertlm` export & exported-model verification notebook: [notebooks/03_export_and_verify_litertlm.ipynb](notebooks/03_export_and_verify_litertlm.ipynb)
  - On-phone test checklist: [PHONE_TEST_CHECKLIST.md](PHONE_TEST_CHECKLIST.md)
- **Stages 6–7 complete (NO-GO for fine-tuned checkpoint):** Exported custom `model.litertlm` (`327.8 MiB`) loaded in `11.0s` on CPU via `litert_lm.Engine`, but 48 verified runs showed severe overfitting (`<user_data>` echoing, Chinese leak, `"puter"` loop, invented US patent numbers, `INJ-01` `$50 billion` leak). See [VERIFICATION_RESULT.md](VERIFICATION_RESULT.md).
- **Stage 8 decision:** Do **not** ship the fine-tuned weights. Integrated **stock `Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm`** (~328 MiB, ungated Apache 2.0) as the default Light model (keeping 614 MB `Qwen3-0.6B.litertlm` as fallback) alongside all Stage 3 app/prompt/context fixes.
- **Next:** Commit & push to `main` → grab the release APK from GitHub Actions → test stock `Qwen3-0.6B INT4` on the Nothing Phone (3a) Pro (and verify `/no_think` output is non-empty in Flutter's `LiteRtLmEngine`).
