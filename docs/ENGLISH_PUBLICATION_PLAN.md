# Evidence needed for an English research submission

Working question: how do model-free adaptive control, model-free adaptive
predictive control, and enhanced fixed-model MPC trade tracking, steady
accuracy, command movement, and constraint behavior under matched uncertainty
in a hydropower unit?

## Work before submission

1. Build a verified literature matrix of hydropower active-power controllers,
   model assumptions, disturbance treatment, constraints, validation, and
   limitations. State a defensible contribution relative to those studies;
   existing MPC/MFAC algorithms and a large simulation count alone are not
   a new control method.
2. Finish component ablations and report null effects and adverse tradeoffs.
   The frozen eight-case protocol in `MPC_ABLATION.md` is complete: 40/40
   corrected runs succeeded, with observer/trim and filtering benefits,
   soft-penalty tradeoffs, and no incremental saturation-antiwindup benefit.
   Additional targeted
   tests may be needed if a component never activates; document new tests
   separately rather than selecting cases to favor a conclusion.
3. Audit comparison fairness: physical actuator limits, measurement access,
   tuning budget, update rate, and identical evaluation windows. Compute
   actuator movement from comparable physical signals in addition to command
   total variation. Consider an equally tuned PID/governor baseline and a
   relevant recent controller when justified by the literature.
4. Freeze all settings before an independent validation sample; use matched
   case inputs and seeds, paired effect sizes and confidence intervals, and
   explicit attempted/successful/unsettled denominators. Choose sample size
   for precision. The current 50-case result does not imply zero field risk.
5. Document model equations, provenance, units, solver tolerances, hydraulic,
   electrical and actuator assumptions. Extend uncertainty beyond actuator
   parameters when supported by the plant model. Seek independent published
   benchmark, measured data, or real-time/HIL validation. Acknowledge what
   cannot be validated; do not invent plant data or parameter provenance.
6. Measure per-update optimization time (median, P95, maximum), solver
   convergence and residuals, and fallback behavior against the 0.05 s update
   interval. Full simulation wall time is not per-step controller timing.
7. Derive the prediction model, objective, observer/trim, filter, constraints,
   and solver explicitly. Any feasibility/stability claims need their own
   assumptions and support; bounded input alone is not a stability proof.
8. Prepare English manuscript, vector figures, parameter tables, algorithm
   description, verified references, supplement and reproducible release.
   Complete author contributions, affiliations, funding, data/code availability,
   cover letter, and journal-specific declarations, including accurate AI-use
   disclosure where required. Authors must verify and own the scientific claims.

## Journal fit

Electric Power Systems Research includes comparative and application studies,
but its stated scope requires technical relevance to wider power-system
operation. A unit-level tracking study needs a justified system connection:
for example a modeled regulation service with appropriate frequency/power
metrics. Do not describe set-point tracking alone as demonstrated frequency
regulation.

IEEE Transactions on Energy Conversion expects clear novelty and appropriate
validation for research papers; its application-paper guidance states that
mere simulation/calculation is insufficient. It is not an immediate target
for the present simulation-only evidence bundle.

Final journal choice follows the strength and scope of the completed evidence;
no acceptance likelihood, ranking, or review time is assumed.

Official guidance checked for this plan:

- [EPSR author guide](https://www.sciencedirect.com/journal/electric-power-systems-research/publish/guide-for-authors)
- [IEEE TEC scope and paper categories](https://ieee-pes.org/publications/transactions-on-energy-conversion/)
- [Elsevier generative-AI policy](https://www.elsevier.com/en-gb/about/policies-and-standards/generative-ai-policies-for-journals)
