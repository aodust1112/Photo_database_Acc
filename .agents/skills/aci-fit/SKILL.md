---
name: aci-fit
description: Fit C3 A–Ci response curves from normalized LI-6800 CSVs in R and report Vcmax, Jmax and Rd.
---

Work from the repository root. Check the README schema, unique curve and point pairs, finite numeric measurements, low and high Ci coverage and stable leaf temperature and light. Resolve missing columns before running. Flag suspect curves and preserve original observations. Consult docs/aci_formulas.md for pressure and model assumptions.

Run `Rscript scripts/fit_aci.R --install-deps` if needed. For a bare $aci-fit request run `Rscript scripts/fit_aci.R` without arguments. For a supplied file always pass its path with `--input`. Never replace the bundled example. Use `--out-dir` for a requested destination. Apply explicit user choices using the corresponding CLI options in README. Report the notification status and any returned task ID.

Inspect the current run_summary.json and fit_parameters.csv, including on exit 2. On exit 1 check for fatal errors before relying on files. Return links to all three outputs, successful and failed counts and relevant warnings.

Example request: $aci-fit Fit my_curves.csv into results.
