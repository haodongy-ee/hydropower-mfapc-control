# Frozen independent validation protocol

This protocol is fixed before the new validation runs. Controllers are the
existing frozen MFAC, tuned MFAPC, and full phase-2.3 MPC. Targeted antiwindup
results are diagnostic only and will not be used to retune these controllers.

Use **50 IID joint-uncertainty cases, seed 3501**, distinct from development
seeds 2401 and 2402. All three controllers use exactly the same full-precision
MAT case table and per-case measurement-noise seed. Compared with the earlier
stratified designs, this new sample uses independent uniform draws for actuator
gain [0.8,1.2], time constant [0.056,0.084] s, noise SD [0,0.005] pu, load
magnitude [1.5,6] MW, rate limit [0.05,0.1], and delay [0,0.05] s. Profile is
independently low/nominal/high with probability 1/3 each, and load addition or
rejection has probability 1/2 each. Profile and load counts need not balance.
These are assumed synthetic distributions, not measured field distributions.

Primary endpoint: paired difference in 20–50 s IAE, MPC minus MFAPC.
Secondary exploratory endpoints: MPC minus MFAC IAE and other tracking,
overshoot, settling, final-window and command-variation metrics. Report mean,
median, P95; paired bootstrap percentile 95% intervals for mean differences
(10000 resamples, fixed seed 93501); Wilson 95% intervals for both-step pass
rates; all attempted/successful/failed/unsettled counts. Secondary intervals
are unadjusted exploratory intervals, not multiple-testing evidence of
universal superiority. Continuous paired statistics condition on successful
finite outcomes in both arms and state their N; failed simulations remain
in acceptance/failure denominators. No field reliability claim is made.

```matlab
addpath('scripts')
run_mpc_robustness_tests('independent','mfac',50,3501)
run_mpc_robustness_tests('independent','mfapc',50,3501)
run_mpc_robustness_tests('independent','mpc23',50,3501)
analyze_independent_validation
```

Each run checkpoints after every case and can resume. Inspect errors before
any retry; original failures must be retained in the reported attempted run.

The local `finish_independent_validation.ps1` supervisor waits for all 150
attempts, runs the R2023a analysis, produces the results report and interval
figures, and commits/pushes only the named validation outputs. It records
progress and any error in `results/independent_n50_seed3501_job_status.json`.
It stops on analysis failure, missing outputs, unrelated staged changes,
or upload failure. The temporary status/log/trace files are not published.
