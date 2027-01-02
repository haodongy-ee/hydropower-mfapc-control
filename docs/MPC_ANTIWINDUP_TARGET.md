# Targeted saturation-antiwindup verification

This is a follow-up to the null antiwindup result in `MPC_ABLATION.md`.
MATLAB R2023a compares the frozen phase-2.3 controller with its saturation
unwind/gating branch enabled and disabled. Ordinary error gating, integral
bounds, reference-change resets, observer, filtering, soft penalty, and
hard input/move projection remain active in both arms. There is no retuning.

Six cases were fixed before reviewing the new results. Each lasts 50 s,
changes reference at 20 and 35 s, and uses nominal plant/noise/load settings
unless indicated:

| Case | Reference sequence (pu) | Additional factor |
|---|---|---|
| baseline | 0.50, 0.75, 0.90 | Published baseline consistency check |
| near_upper | 0.50, 1.01, 0.60 | Small-error request near soft upper bound 1.0 |
| near_lower | 0.50, 0.34, 0.60 | Small-error request near soft lower bound 0.35 |
| input_ceiling | 0.50, 0.91, 0.60 | Command upper bound tightened to 0.89 in both arms |
| stress_recovery | 0.50, 1.20, 0.60 | Repeat earlier large-error null test |
| upper_noise | 0.50, 1.01, 0.60 | Noise standard deviation 0.001, seed 8201 |

Instrumentation adds a separate diagnostic output to a copy of the frozen
MATLAB Function controller. It logs target integral trim, disturbance estimate,
tracking error, the combined pushing-against-limit predicate, gate counter,
filtered measurement, held command, and enable flag. Held diagnostic values
are preserved between optimizer updates. Diagnostics do not feed the plant.
The analyzer checks the instrumented all-on baseline against earlier IAE,
steady error, and control variation to absolute tolerance 1e-9.

The pushing predicate is logged in both arms, so its duration means a
saturation condition was detected, not that an unwind action necessarily
changed a nonzero integrator. The small-error overlap additionally requires
absolute error <=0.02. Durations and maximum trim use 20 <= t < 35 s.
Recovery IAE integrates physical-output error over 35–50 s. Reference changes
reset trim in both arms; this limits what recovery differences can imply.
Actual command-bound violations are checked against each case's parameter
vector, including the tightened ceiling, rather than only the ordinary
screen's generic +/-1.15 bounds.

```matlab
addpath('scripts')
run_mpc_robustness_tests('awtarget','awdiag_on')
run_mpc_robustness_tests('awtarget','awdiag_off')
analyze_mpc_aw_target
```

Per-arm CSV/MAT results and diagnostic-summary CSV/MAT are published. Full
local traces are excluded by `.gitignore`; add final argument `true` to the
runner (after the sample count/seed arguments) to explicitly regenerate them.
These selected cases diagnose a mechanism; they do not estimate field risk.

## Observed outcome

All 12 simulations completed successfully. The instrumented enabled baseline
matched the published IAE, steady error, and control variation exactly.
No command-bound violations were recorded, including the tightened ceiling.

In `input_ceiling`, the enabled branch detected pushing against a limit for
13.645 s over 20–35 s, including 10.545 s with error inside the integral gate.
Its integral trim remained zero. With the branch disabled, pushing lasted
9.2 s (6.1 s inside the error gate); trim reached 0.004905 pu and was 0.004582
pu immediately before the reference return. The predicate includes commands
within one allowed move of an input bound, not only exact clipping.

| Input-ceiling metric | Enabled | Disabled |
|---|---:|---:|
| Recovery IAE, 35–50 s | 0.586198 | 0.599197 |
| Total IAE, 20–50 s | 1.580743 | 1.562662 |
| Final steady error (pu) | 0.000285 | 0.000152 |
| Command total variation | 1.442394 | 1.451149 |

The branch therefore prevented trim accumulation and lowered recovery IAE
by approximately 2.17% in this selected case, with slightly higher total IAE
and final error. This is conditional mechanism evidence, not universal
superiority. Reference-change resets apply in both arms.

The other five cases reproduced the same performance metrics in both arms.
The three near-soft-bound cases did not trigger the pushing predicate and
their trim reached its +/-0.03 pu bound. The large-error stress case triggered
the predicate for 4.95 s, but never overlapped the small-error integration
gate and had zero trim in both arms. These logs explain why the earlier
eight-case study saw no incremental antiwindup benefit. They also identify
a limitation of using measured-output rather than prediction-based soft-bound
conditions. No controller logic or parameters were changed after these results.

See [diagnostic summary](../results/mpc_aw_target_summary.csv) and
[output/integrator plots](../figures/mpc_aw_target.png).
