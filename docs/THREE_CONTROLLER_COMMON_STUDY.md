# Matched three-controller robustness comparison

## What was already compared

The earlier `three_controller_offsetfree_comparison.csv` compares MFAC,
MFAPC, and the frozen phase-1 offset-free MPC under six shared reference
profiles. It does not apply the phase-2 joint-uncertainty harness, and its
MPC row is not the phase-2.3 upgraded controller. The phase-2 Monte Carlo
study compares two MPC versions, not all three controller families.

## Common design fixed before this run

This study compares the frozen MFAC, tuned MFAPC, and phase-2.3 MPC on the
same 50 cases from seed `2402`. The exact case table is the `cases` variable
in `results/mpc_23_montecarlo_n50_seed2402_results.mat`; its CSV rendering
is for inspection only because it rounds some floating-point inputs. Each
case uses the same reference profile, actuator gain and time constant,
measurement-noise amplitude and seed, load addition or rejection, actuator
rate limit, measurement delay, and 50 s duration. None of the three
controllers is retuned for these cases. The two older controllers are copied
to separate robustness models; their source models remain unchanged.

The existing six-profile nominal case was rerun through the new MFAC and
MFAPC harnesses. IAE, ITAE, and final-step overshoot matched the old records
exactly for both controllers, which checks the copies and output logging at
the unperturbed operating point.

The common runner calculates IAE and ITAE from 20–50 s, directional
overshoot at both reference changes, settling time after 35 s, final
steady error and fluctuation over 45–50 s, and total variation of the logged
controller command. Physical output and controller command can have
different native logging sample counts; total variation uses consecutive
command samples. The acceptance rule uses zero recorded command bound and
move violations, steady error below 0.001 pu, final-step overshoot below
5%, and final fluctuation below 0.008 pu. These thresholds were originally
chosen for the MPC screening and are reported as a common evaluation rule,
not as identical design requirements inside all three controllers. The
summary counts cases with any command violation, so controllers with
different native logging rates remain comparable at the case level.
The additional `BothStepPass` column requires the same conditions **and**
directional overshoot below 5% at the 20 s step. It is the relevant pass
count when discussing `MaximumOvershootPct`, which is the maximum of the
20 s and 35 s directional overshoot values. Both pass rates divide by all
attempted cases, including simulation failures.

## Observed results

All three controllers finished 50/50 simulations, for 150 successful
controller-case runs and zero simulation failures. No case had a recorded
input or move violation. The original final-step-only pass counts were
26/50 MFAC, 49/50 MFAPC, and 50/50 MPC 2.3. The more complete both-step
counts were **0/50, 19/50, and 50/50**, respectively. The 20 s overshoot
threshold was missed in 50 MFAC cases and 31 MFAPC cases; MPC 2.3 missed
it in none. These figures explain why a 49/50 final-step pass for MFAPC
does not mean 49/50 cases stayed below 5% *maximum* overshoot.

| Mean metric, lower is better | MFAC | MFAPC | MPC 2.3 |
|---|---:|---:|---:|
| IAE | 1.4033 | 0.7593 | 0.5846 |
| ITAE | 9.3953 | 4.8156 | 3.3455 |
| Maximum directional overshoot | 26.43% | 9.95% | 2.73% |
| Final steady error (pu) | 0.000289 | 0.000089 | 0.000298 |
| Final fluctuation (pu) | 0.004997 | 0.004279 | 0.004794 |
| Settling time after 35 s (s) | 3.719 | 2.493 | 1.895 |
| Control total variation | 4.854 | 2.044 | 1.110 |

MPC 2.3 gave the best mean tracking, overshoot, settling, and command
variation in this fixed sample. MFAPC gave the best mean final steady
error and fluctuation. The [summary CSV](../results/three_controller_common_n50_seed2402_summary.csv)
contains exact values and threshold-miss counts; the
[paired CSV](../results/three_controller_common_n50_seed2402_paired.csv)
and [metric statistics](../results/three_controller_common_n50_seed2402_metric_stats.csv)
retain case-level results and mean, median, and 95th percentile. The
[boxplots](../figures/three_controller_common_n50_seed2402_boxplots.png)
and [shared-case load response](../figures/three_controller_common_n50_seed2402_disturbance_response.png)
make the distributions and one representative trajectory visible.

Run in MATLAB R2023a from the repository root:

```matlab
addpath('scripts')
build_common_robustness_model('mfapc')
build_common_robustness_model('mfac')
run_mpc_robustness_tests('montecarlo','mfapc',50,2402)
run_mpc_robustness_tests('montecarlo','mfac',50,2402)
analyze_three_controller_common(50,2402)
```

Each controller run checkpoints CSV/MAT after every case and skips completed
cases on restart. `analyze_three_controller_common` requires all three
completed runs, checks equality of the exact MAT case tables, then produces
paired case results, summary and metric-statistics CSV/MAT files, a four-metric
boxplot, and a shared-case load-response plot when the local first-case trace
files are available. The plotted load-response PNG is included in the
repository; trace MAT files are local run artifacts excluded by `.gitignore`.
Failed simulations remain in
the attempted-case denominator; continuous-metric means, medians, and 95th
percentiles use successful finite observations and report their `N`.

## Interpretation boundary

This is a matched *synthetic* uncertainty comparison, not a field failure
probability or hardware validation. The new MFAC/MFAPC wrappers apply the
same external plant and sensor perturbations as the MPC harness while
preserving each controller's own internal logic and update rate. Results
should be read alongside the older six-reference comparison, not pooled
with it as if they were the same experiment.
