# On-Phone Verification Checklist (Nothing Phone (3a) Pro)

Run this **only after** `predictions_custom_int4.jsonl` beats the baseline in `ml/eval/score.py` and you have the exported `.litertlm` file (~328 MiB, <= 400 MB) and its SHA-256 checksum.

1. **Install & load**
   - Install the APK built from GitHub Actions.
   - Open **Privacy** → select the custom int4 model (or load locally via path).
   - Record: **file size**, **SHA-256 match (yes/no)**, **cold load time (s)**, **warm load time (s)**.
2. **Backend check**
   - Test **GPU** first, then **CPU** fallback if GPU crashes or stalls.
   - Record **OOM / crash? (yes/no)** and device warmth.
3. **Memory measurement (optional via USB + `adb`)**
   ```bash
   adb shell dumpsys meminfo app.ipclinic.ip_clinic
   ```
   - Record **TOTAL PSS (MB)** idle vs. during Stage 6 (`risks`).
4. **5-Idea real-device smoke test**
   - Run the full automated 8-step pipeline on 5 invented ideas (Device, Software/AI, Bio/Chem, Process, Product/Design).
   - Confirm:
     - Step 1 pauses cleanly with targeted follow-up questions & **Submit & Continue Steps 2–8** button.
     - Step 2 fetches real OpenAlex papers **with abstracts** (in Search mode, keywords only in `EgressGate` audit log).
     - Step 7 checks DOIs via Crossref and receives upstream Stage 1–6 summary.
     - **Report** renders all 7 Brief cards, polished **Intake Sheet**, **Manuscript** draft, and saves a valid **PDF**.
     - Zero `<think>` tags leak into outputs.
5. **Decision gate**
   - Integrate as default Light model in `ModelCatalog` (with pinned SHA-256 and stock fallback) **only if** it beats stock `Qwen3-0.6B` on valid JSON, Section 3 agreement, and zero hallucinations/injection failures.
