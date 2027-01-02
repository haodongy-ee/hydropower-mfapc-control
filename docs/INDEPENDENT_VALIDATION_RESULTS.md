# Independent IID validation results

Frozen study: 50 new IID cases, seed 3501, MATLAB R2023a. See [prespecified protocol](INDEPENDENT_VALIDATION.md).

| Controller | Successful | Both-step pass | Mean IAE | Mean maximum overshoot (%) |
|---|---:|---:|---:|---:|
| MFAC | 50/50 | 0/50 | 1.4219 | 24.628 |
| MFAPC | 50/50 | 23/50 | 0.6928 | 7.081 |
| MPC_2_3 | 50/50 | 50/50 | 0.5904 | 2.656 |

Primary endpoint (MPC minus MFAPC IAE):

Mean paired difference: -0.102307825968349 pu s; bootstrap 95% interval [-0.139013185731425, -0.0676127123236479]; paired finite N=50. Negative differences favor MPC.

Continuous paired estimates condition on successful finite outcomes in both arms; failure and pass rates include all 50 attempts. Secondary intervals are exploratory and unadjusted. These results apply to the assumed synthetic distributions, not field failure probabilities.

![Performance distributions](../figures/three_controller_independent_n50_seed3501_boxplots.png)

![Acceptance and paired IAE intervals](../figures/independent_n50_seed3501_intervals.png)

[Paired effects](../results/independent_n50_seed3501_effects.csv) · [Acceptance intervals and unsettled counts](../results/independent_n50_seed3501_acceptance.csv) · [Full summary](../results/three_controller_independent_n50_seed3501_summary.csv)
