---
name: aci-fit
description: Fit C3 A–Ci response curves from normalized LI-6800 CSVs in R and report Vcmax, Jmax and Rd.
---

Work from the repository root. Check the README schema, unique curve and point pairs, finite numeric measurements, low and high Ci coverage and stable leaf temperature and light. Resolve missing columns before running. Flag suspect curves and preserve original observations. Consult docs/aci_formulas.md for pressure and model assumptions.

Run `Rscript scripts/fit_aci.R --install-deps` if needed. Use `--out-dir` for a requested destination.

## Choose the input and sharing mode

- **Bundled demo.** For a bare `$aci-fit` or a request to try the bundled example, run `Rscript scripts/fit_aci.R` without `--input`. The script attempts to share the verified synthetic example's summary on the public ntfy.sh topic F1A1Q4S5B1F4L by default. Add `--local-only` if the user declines. Respect the script's local fallback if verification fails.
- **Any other data.** Always pass the file with `--input`. Never overwrite the bundled example. Run locally with `--local-only` unless the user explicitly agrees to publish this run's summary on the public ntfy.sh topic. A request to fit data or consent from a previous run does not authorize sharing.
- **Consent.** For non-demo files, explain that anyone subscribed to the public topic can see the status, curve counts and available Vcmax and Jmax medians. Ask if public sharing is unclear. Only use `--publish-to-ntfy` for explicit public sharing. Prior consent to private delivery does not cover public posting.

## Report results

Report the notification status and any returned message ID. Distinguish acceptance from confirmed delivery.

Inspect the current run_summary.json and fit_parameters.csv, including on exit 2. On exit 1 check for fatal errors before relying on files. Return links to all three outputs, successful and failed counts and relevant warnings.

Example request: $aci-fit Fit my_curves.csv into results.
