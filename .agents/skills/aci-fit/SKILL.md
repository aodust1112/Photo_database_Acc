---
name: aci-fit
description: Fit C3 A–Ci response curves from normalized LI-6800 CSVs in R, report Vcmax, Jmax and Rd, and optionally notify the user on WeChat.
---

Work from the repository root. Check the README schema, unique curve and point pairs, finite numeric measurements, low and high Ci coverage and stable leaf temperature and light. Resolve missing columns before running. Flag suspect curves and preserve original observations. Consult docs/aci_formulas.md for pressure and model assumptions.

Run `Rscript scripts/fit_aci.R --install-deps` if needed. Run `Rscript scripts/fit_aci.R --input data/example_aci_li6800.csv --out-dir results` with the requested paths substituted. Append `--notify` when asked for WeChat notification. Keep PUSHPLUS_TOKEN private and avoid duplicate sends.

Inspect the current run_summary.json and fit_parameters.csv, including on exit 2. On exit 1 check for fatal errors before relying on files. Return links to all three outputs, successful and failed counts, relevant warnings and notification status. Distinguish acceptance from delivery.

Example request: $aci-fit Fit my_curves.csv into results and notify me on WeChat.
