# Frozen-parameter MPC component ablation

## Protocol

Run only in MATLAB R2023a. Five controller variants share the plant,
reference, noise seeds, solver settings, control interval, and frozen MPC
parameters. Each intervention removes one component without retuning:

| Variant | Intervention |
|---|---|
| `abl_full` | All phase-2.3 functions enabled |
| `abl_no_offset` | Disable both target-trim integration and additive-output disturbance estimation |
| `abl_no_filter` | Bypass the complete measurement filter, including its fast transient setting; retain reference filtering |
| `abl_no_soft` | Set output soft-penalty weight to zero, including its contribution to the gradient step size; retain hard input/move projection |
| `abl_no_aw` | Bypass saturation-triggered integration gating/unwinding; retain ordinary error gating, bounded integral trim, and reference-change resets |

The no-offset arm evaluates the combined correction subsystem, not the
disturbance observer in isolation. The no-antiwindup arm isolates the added
saturation branch, not every bounded/reset feature of the integrator. Removing
the soft term changes both its gradient and the solver curvature bound; this
is a component removal, not a fixed-step optimizer comparison.

Eight cases were selected before reviewing ablation outcomes: baseline,
actuator gain +20%, measurement noise 0.005 pu (seed 203), rejection of 3 MW,
actuator rate limit 0.05, measurement delay 0.05 s, high-output profile, and
a request of 1.2 pu at 20 s followed by return to 0.6 pu at 35 s. All runs
last 50 s. The exact case table and case metrics are retained in MAT files.
The analyzer checks equality of all 13 case-design columns across variants.
It also checks all-on IAE, ITAE, two overshoots, steady error/fluctuation,
and command variation against the existing seven screening records with
absolute tolerance 1e-9.

The seven ordinary cases and the intentionally infeasible stress request
are summarized separately. Ordinary both-step acceptance requires the
existing steady error/fluctuation and command limits plus <5% overshoot
at both 20 s and 35 s. The stress case is evaluated by physical-output
soft-bound excess, duration outside [0.35,1.0] pu over 20–50 s, recovery
IAE over 35–50 s, final steady error, and command variation. The soft
bound is a penalty, not a hard physical safety guarantee. Command limits
are evaluated from the logged command; they are not a mechanical wear model.
No aggregate stress/ordinary pass rate is used.

## Reproduction

From the repository root:

```matlab
addpath('scripts')
run_mpc_ablation
analyze_mpc_ablation
```

Optional worker groups `run_mpc_ablation(1)` and `run_mpc_ablation(2)`
cover the first three and last two variants. Completed variants are retained.
The common runner saves per-case checkpoints and local trajectory files;
raw trajectories (`*_trace.mat`) are excluded from Git. The published PNG
and CSV/MAT metrics provide the lightweight result bundle. Recomputing
trajectory-based summaries requires those local traces or fresh simulation.
For a fresh clone containing checkpoints but no local traces, use
`run_mpc_ablation(0,true)` to rerun all arms and regenerate trajectories;
this explicitly replaces the generated checkpoints. Preserve a copy if
you need to compare separate executions.

## Results

All 40 corrected simulations completed successfully with zero recorded hard
command or move violations. The all-on implementation reproduced all 49
checked metrics from the seven existing screening cases exactly (maximum
absolute difference zero).

| Variant | Ordinary both-step pass | Ordinary mean IAE | Ordinary mean steady error (pu) | Stress recovery IAE |
|---|---:|---:|---:|---:|
| Full | 7/7 | 0.6590 | 0.000301 | 1.0107 |
| No offset correction | 0/7 | 0.6965 | 0.004448 | 1.0274 |
| No measurement filter | 6/7 | 0.6536 | 0.000268 | 0.9480 |
| No output soft penalty | 6/7 | 0.6520 | 0.000317 | 1.2444 |
| No saturation antiwindup branch | 7/7 | 0.6590 | 0.000301 | 1.0107 |

Removing the combined observer/target correction worsened steady error in
all seven ordinary cases and made all seven miss acceptance. In noise case
`noise_005`, filtering reduced physical-output fluctuation from 0.012710 to
0.005578 pu and command variation from 2.51936 to 1.26378. It did not minimize
mean IAE or mean steady error over these seven ordinary cases.

In the stress case, the soft penalty reduced time outside the soft output
band from 10.462 to 5.392 s and recovery IAE from 1.2444 to 1.0107. It increased
peak excess from 0.023030 to 0.027355 pu, command variation from 2.0515 to
3.0277, and final error from 0.00000448 to 0.000317 pu. Its benefit is selective,
not a uniform reduction of every constraint or performance metric.

The no-antiwindup arm matched all seven compared metrics in all eight cases
exactly. This protocol therefore provides **no demonstrated incremental
benefit** for the added saturation branch. Reference resets, ordinary error
gating, and trim bounds remain active in both arms. Additional near-boundary,
small-error persistent saturation tests with integrator diagnostics are needed
before claiming an antiwindup improvement. This null result must remain in
the manuscript.

See [paired outcomes](../results/mpc_ablation_paired.csv),
[summary](../results/mpc_ablation_summary.csv), and the
[figure](../figures/mpc_ablation.png). Raw per-variant CSV/MAT checkpoints
retain all ordinary and stress case results.

## Interpretation limits

This is a deterministic leave-one-component-out study on a finite synthetic
model. It measures the contribution of each component in the implemented
controller with the remaining components fixed. It does not establish a
globally optimal tuning, independent component effects under interactions,
field failure probabilities, stability proofs, or a real-time guarantee.
An inactive component may produce no measurable change; such an outcome
must be retained rather than described as evidence of improvement.

## Infrastructure incident retained for audit

An initial concurrent no-filter attempt failed during compilation with
`Fixed or VBR abbrev record with size > MaxChunkData` in all eight cases.
No valid closed-loop trajectories were produced. Its original CSV is retained
as `results/setup_attempt_abl_no_filter_ablation_results.csv`. The runner now
isolates each ablation variant's generated code/cache directories under the
system temporary directory. The corrected run is reported separately from
this infrastructure attempt; the incident is not counted as a closed-loop
control failure or silently discarded.
