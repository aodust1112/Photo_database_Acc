# A–Ci curve fitting

Fit C3 leaf gas exchange curves with R and plantecophys. Run from the repository root with Rscript on PATH. Tested with R 4.5.0, plantecophys 1.4-6, jsonlite 1.9.1 and curl 6.2.1. Python is optional. The installer uses CRAN for missing packages only. Building curl from source on Linux may require libcurl development headers.

```sh
Rscript scripts/fit_aci.R --install-deps
Rscript scripts/fit_aci.R --input data/example_aci_li6800.csv --out-dir results
Rscript scripts/fit_aci.R --input my_curves.csv --out-dir results/real
```

## Prepare the CSV

The normalized LI-6800-style example is entirely synthetic. It contains 20 curves of 13 observations generated with Python's random seed 6800, small measurement noise, leaf temperatures near 25 °C and incident PPFD near 1600. All 260 points are included.

Export one header row and remove instrument metadata and unit rows. Select the following columns by their measurement definitions. Use numeric values without units in the cells.

| Field | Meaning and source |
|---|---|
| curve_id | Unique text label per leaf and response sequence. Repeated measurements of a leaf in separate runs need separate IDs. |
| point_index | Positive integer acquisition order, unique within the curve |
| A | Net assimilation, µmol CO₂ m⁻² s⁻¹ |
| Ci | Intercellular CO₂, µmol mol⁻¹ |
| Ca | Ambient sample CO₂, µmol mol⁻¹ |
| Tleaf | Leaf temperature used for gas exchange, °C. Use Tleaf or the selected leaf sensor (e.g. Tleaf2 if active). Avoid chamber air temperature. |
| Qin | Incident photosynthetic photon flux density at the leaf, µmol photons m⁻² s⁻¹. Map the chamber's incident light measurement, excluding absorbed or external PPFD. |

Check stability and coverage before fitting. No automatic stabilization exclusions apply. Document any omitted equilibration readings and the instrument or protocol criterion used. Keep temperature and light stable within each curve. See [model assumptions and pressure](docs/aci_formulas.md).

## Read the results

Each run overwrites three files in the chosen directory. Use a fresh directory to avoid stale files after input errors.

- `fit_parameters.csv` records status, points used, Vcmax, Jmax, Rd, RMSE, warnings and error per curve.
- `fitted_points.csv` lists successful curves in Ci order with original indices, measured A, predicted A and measured minus predicted residuals.
- `run_summary.json` records counts, paths and analysis status. Fatal input or setup errors may occur before any files exist.

Exit 0 means success. Exit 2 means partial completion with usable fits. Exit 1 means fatal error or no successful fits. Review warnings and biological plausibility even on success.

## Codex skill

Open this checkout in Codex and invoke the repository skill.

> $aci-fit Fit data/example_aci_li6800.csv into results. Return the outputs and failed-curve count.

## Optional sharing with the repository maintainer

**Local by default.** A normal fit sends no results. Sharing is voluntary. Only opt in for a run if you agree to send its summary to the repository maintainer's personal WeChat via Cloudflare Workers and PushPlus. The maintainer may manually forward it to you. Share the returned task ID privately with the maintainer to match your request. No automatic forwarding or delivery guarantee is provided.

The request includes consent, successful and failed curve counts and, where available, median Vcmax and Jmax at measurement temperature. These values can reveal individual estimates for a single successful curve. The relay derives run status and generates a random task ID. Raw measurements, sample identifiers, file paths and error text stay local. Cloudflare sees connection metadata including your IP address for rate limiting. Third-party services and the recipient may retain messages.

Use `--share-with-maintainer` to send the summary after fitting without another prompt. Omit the flag to keep the run local. For Codex, use this request.

> $aci-fit Fit my_curves.csv into results/shared with `--share-with-maintainer` and return the task ID if available.

```sh
Rscript scripts/fit_aci.R --input my_curves.csv --out-dir results/shared --share-with-maintainer
```

Check notification status in run_summary.json. Accepted means PushPlus accepted the request. Exit 2 also covers sharing failures with usable fits. Completed runs with zero successful curves can send counts. Fatal errors before summary creation send nothing. Sharing requires a deployed endpoint. An unconfigured relay leaves files available locally.

## Maintainer deployment

From the repository root, use Node.js and Wrangler with your Cloudflare account.

```sh
npx wrangler login
npx wrangler deploy --config relay/wrangler.jsonc
npx wrangler secret put PUSHPLUS_TOKEN --config relay/wrangler.jsonc
```

Enter a fresh token at the private prompt. Set the empty default of ACI_RELAY_URL in scripts/fit_aci.R to the deployed HTTPS URL ending in /summary and publish that change so users need no configuration. For staging, set ACI_RELAY_URL locally instead. Users should verify the destination before sharing. The Worker rejects requests until the secret exists. The endpoint is public and limits each IP to five requests per minute per Cloudflare location. Reports are self-reported and unauthenticated. Do not treat them as proof of identity or forward to unverified recipients.
