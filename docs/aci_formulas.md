# Interpreting a C3 A–Ci fit

Use a common CO₂ basis for C, Γ* (compensation point without day respiration) and K (effective Rubisco Michaelis constant). Here C is intercellular Ci in µmol mol⁻¹ at 100 kPa. K = Kc(1 + O/Ko), with oxygen concentration O and its Michaelis constant Ko in matching units. Kc is the CO₂ Michaelis constant. The package accounts for temperature in the kinetic terms.

Gross rates and the conceptual net rate follow the two-limitation model.

- Rubisco limitation at low C gives Ac = Vcmax (C − Γ*) / (C + K).
- RuBP regeneration limitation gives Aj = J (C − Γ*) / [4(C + 2Γ*)].
- A = min(Ac, Aj) − Rd. Positive Rd represents respiratory loss in the light. Subtract it once.

A, Ac, Aj, maximum carboxylation capacity Vcmax and Rd are in µmol CO₂ m⁻² s⁻¹. Electron transport J and its capacity Jmax are in µmol electrons m⁻² s⁻¹. With incident Qin in µmol photons m⁻² s⁻¹, let I = α Qin. The smaller root of θJ² − (I + Jmax)J + I Jmax = 0 gives the non-rectangular hyperbola

J = [I + Jmax − √((I + Jmax)² − 4θ I Jmax)] / (2θ).

The light response uses α = 0.24 electrons per incident photon and curvature θ = 0.85. This curvature is separate from the smooth co-limitation transition. The default nonlinear fit uses a smooth approximation to the minimum near the Ac/Aj crossover. Predictions come from the package's Amodel, so evaluating the sharp minimum by hand can differ near crossover.

| Choice | Script | Interpretation and alternatives |
|---|---|---|
| Transition | default method, no specified Ci | Sample both limitations. A specified crossover for a bilinear fit requires independent evidence for the partition. |
| TPU | fitTPU = FALSE | A high-Ci plateau or decline beyond the electron-limited region with enough replicated stable points may support estimating triose phosphate utilization. A plateau alone is ambiguous. |
| Respiration | useRd = FALSE, estimated | Low-Ci points constrain Rd. Fixing an independently measured light respiration reduces covariance but propagates measurement bias into capacities. |
| Temperature | Tcorrect = FALSE | Capacities describe measurement conditions. Comparing across temperatures at 25 °C requires a justified temperature response and correction. |
| Mesophyll conductance | omitted | Ci approximates chloroplastic CO₂. Capacities are apparent Ci-based values and can reflect internal diffusion resistance. |
| Pressure | Patm = 100 kPa | For measurements at substantially different pressure, especially at altitude, replace Patm with actual chamber pressure in kPa and run pressure groups separately. Pressure changes CO₂ and O₂ partial pressures. |

RMSE = √mean((A observed − A predicted)²) over matched observations in each successful fit, in the same units as A. The script checks Ci and measured A after sorting before calculating residuals.

## References

- [LI-COR, Using the LI-6800 manual](https://www.licor.com/support/LI-6800/home.html), gas exchange variables and measurement procedures.
- [plantecophys fitaci reference](https://remkoduursma.github.io/plantecophys/reference/fitaci.html), fitting methods and arguments.
- [Farquhar, von Caemmerer and Berry (1980)](https://doi.org/10.1007/BF00386231), A biochemical model of photosynthetic CO₂ assimilation in leaves of C3 species.
- [Duursma (2015)](https://doi.org/10.1371/journal.pone.0143346), Plantecophys — An R Package for Analysing and Modelling Leaf Gas Exchange Data.
