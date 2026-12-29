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

AI agents should include `--notify` by default when running a fit in a privately configured environment unless the user opts out.
