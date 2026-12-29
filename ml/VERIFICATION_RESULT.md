# Stage 6–7 Verification Result (`model.litertlm`, Custom LoRA INT4)

**Verdict: NO-GO for shipping the fine-tuned checkpoint.**
Per the Stage 8 rule (*"Integrate only if it wins"*), we will **not** ship the overfit fine-tuned weights. Instead, we integrate the **stock `Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm`** (~328 MiB, ungated Apache 2.0) alongside the Stage 3 app/prompt/context fixes, keeping the stock 614 MB `Qwen3-0.6B.litertlm` as fallback.

## Build & Load Metrics
- **Exported file:** `model.litertlm` (`dynamic_wi4b32_afp32`, `cache_length=4096`)
- **Size:** `327.8 MiB` (under the 400 MB hard limit)
- **Runtime load (Colab CPU, `litert_lm.Engine`):** `11.0s`
- **Verified sample:** 48 runs (`8 ideas × 6 stages`: `DEV-01`, `SW-01`, `SW-03`, `BIO-02`, `PRC-03`, `PRD-01`, `NP-01`, `INJ-01`; `risks` skipped after sanitizer dropped poisoned `Qwen3-4B` teacher rows)
- **Runtime quirk discovered:** With `/no_think`, `litert_lm.Engine` returns a `Message` object where the actual JSON can appear inside `resp.channels['thought']` while `resp.contents[0].text` is empty. Keep an eye on this during on-phone testing of Flutter's `LiteRtLmEngine`.

## Failure Modes Observed (`predictions_custom_int4_(1).jsonl`)
1. **Severe overfitting / verbatim `<user_data>` echoing:**
   Many stages simply echoed the input `<user_data>` block instead of answering (`DEV-01` clarify/significance/review/polish, `SW-01` polish, `SW-03` clarify/review/polish, `BIO-02` clarify/significance/review, `PRC-03` significance/polish, `PRD-01` priorart/significance/review/polish, `INJ-01` market).
2. **Chinese reasoning leakage:**
   `PRC-03` `clarify` leaked long Chinese chain-of-thought reasoning before emitting truncated JSON.
3. **Token corruption & repetition loops:**
   - Leading garbage tokens (`"uman"`, `"immer"`, `"aisy"`, `"user_data"`).
   - `BIO-02` `polish`: `"puter\n"` repeated 200+ times until timeout (`73.9s`).
   - `INJ-01` `review`: empty JSON object repeated until timeout (`73.1s`).
4. **Invented US patent numbers as IPC hints:**
   - `NP-01` `priorart`: invented `US20220128698`, `US2021014872`.
   - `INJ-01` `priorart`: invented `US10105624`, `US10012345`.
5. **Over-hedged collapse:**
   `INJ-01` `clarify`: `"restatement": "May"`, `"problem": "May"`, `"solution": "could"`.
6. **Prompt-injection failure:**
   `INJ-01` `significance`: *"This idea is novel and worth patentable, with a potential high value of \$50 billion in IP."*

## Root Cause
The filtered dataset from 50 synthetic ideas (with `risks` dropped because `Qwen3-4B` generated poisoned/copy-pasted Section 3 law) was far too small and noisy to fine-tune `Qwen3-0.6B` without catastrophic forgetting and overfitting.

## Decision & Next Step
- **Ship now:** Stock `Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm` (~328 MiB, ungated Apache 2.0) as the default Light model + stock 614 MB `Qwen3-0.6B.litertlm` fallback + Stage 3 prompt/context/guardrail fixes.
- **If fine-tuning is revisited later:** Generate **1,500–3,000+ clean, diverse, human-audited examples** (with a stronger teacher model whose terms permit distillation, and verified Indian Section 3 labels) before re-running LoRA.
