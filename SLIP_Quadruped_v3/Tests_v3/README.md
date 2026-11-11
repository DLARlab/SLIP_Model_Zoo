# Hybrid event continuation regressions

Run from the `SLIP_Model_Zoo` repository root in native MATLAB:

```matlab
v3 = fullfile(pwd, 'SLIP_Quadruped_v3');
addpath(v3);
V3AddPaths_v3(v3);
addpath(fullfile(v3, 'Tests_v3'));

HybridEventRestartRegression_v3();
HybridEventLifecycleRegression_v3();
HybridEventRestartConfigurationRegression_v3();
HybridEventAuxiliaryAnchorRegression_v3();
```

The four commands assert 53 cases: 29 restart cases, seven simulator/Poincare lifecycle cases, eleven detector configuration variants, and six earliest-root cases. Each configuration variant checks all four context preparation/restoration paths. `HybridEventStopFixture_v3` supplies the necessary identity-distinct handle objects for the wrapped stop condition test.

The regressions exercise real simulator/detector/PoincareMap interfaces and the native independent-leg reset policy. They cover close distinct touchdown/liftoff roots, full simultaneous batches, consumed/new/re-enabled channels, descriptor reordering, section-phase and rejected-candidate continuation, reset geometry diagnostics, stop identity isolation, and exact earliest-root ownership.

Two narrow nonmonotone reentry fixtures explicitly use `MaxStep=1e-7` to resolve their interior excursions. The retained coarse-step failures are not reclassified as a history fix. Explicitly labelled native `ode45` adapters change terminal flags to report genuine future roots; one also reverses the raw time/state/index row order. Every adapter root is checked against the unchanged callback values and directions. These adapters exercise solver-return ordering, not default native solver behavior.

This suite does not establish periodicity, gait ancestry, branch completion, or fresh nine-gate admission for stored quadruped orbits. Those require their separate numerical evidence. All-trajectory-row diagnostic metrics also differ from the PSS physical audit, which excludes virtual intermediate batch rows.

`ContinuationAdmissionRegression_v3()` exercises the production defaults,
rejection of callbacks without a physical lift at parameter/PAL/switch entry
points, the explicit diagnostic status of a bare doubled-map callback, an
analytic solution-set fold, the registered PAL hyperplane/locality contract,
and interrupted/restarted continuation. The fold uses explicitly selected
algebraic mode and does not certify a quadruped bifurcation. Native PK/B
physical controls remain separate service/campaign evidence.

Physical continuation defaults now use `PeriodicSolutionSolver_v3` through
`PhysicalContinuationCorrection_v3`. A delegated physical residual must
provide `Map`, `fullState`, `evaluateWithInfo`, and `createOrbit`. A generic
callback requires explicit `UsePeriodicSolutionSolver=false`; its outputs
have `independently_admitted=false`. Existing `branch.mode` arrays retain
their contact-mode meaning; `branch.admission_mode` records this distinction.

`ExampleSharedAdmissionRegression_v3()` checks the advertised example and
diagnostic study boundary. Zero-map controls cover default callback refusal,
explicit algebraic parameter/PAL operation and honest cached-study scope.
The live admitted-B control verifies all nine shared gates, the exact
declared marked policy, inherited replay ownership, context-free saved
reports and the absence of admission/convergence claims for Refine=false.
Its native receipt is `Evidence/ExampleSharedAdmissionRegression_v3.mat`.

`PhysicalContinuationEntryRegression_v3()` freshly admits the principal
generic B control through parameter and PAL entry points, then changes the
regular energy pivot and freshly admits it again. Its native MAT evidence
retains full service reports and an identity coordinate-overlap record.
`EnergyPivotTransition_v3` is restricted to the same mode/section/physical
coordinates with two regular pivots. It supplies no dimension-changing
mode/section rephasing theorem, and `spectral_conjugacy_claim` remains false.
The physical regression also perturbs B's section velocity by `1e-4`. If
the strict hybrid differentiator refuses a correction matrix, it retains
that causal failure and executes `PerturbedContinuationRecoveryRegression_v3`.
The bounded valid-sided matrix is acquisition only, with no derivative or
Floquet certificate; fresh shared-service admission remains mandatory.
Native evidence retains final admitted trajectories once per entry and
omits redundant trajectory copies from trial journals while preserving
their residual vectors, event histories, progress, margins and options.

`FixedParameterEntryRegression_v3()` separately exercises the preserved
`FixedParameterContinuation_v3.run` public adapter with the known principal B
control. The live receipt retains all nine gates, unchanged physical
parameters, one shared owner for 12 completed maps, and context-free MAT
save/readback. Its one-point execution completion is explicitly separate
from scientific target completion. This does not qualify a new branch or a
paper candidate.

Continuation stores point validity, finite-request execution completion,
scientific target completion, physical terminal-boundary evidence, and
interruption separately. `branch.success` aliases scientific target
completion, which the numerical engine does not infer from point limits,
optimizer exits, derivative failure, or an empty rejection list. A registered
campaign must supply and verify its coverage/attachment predicates.

`PseudoArclengthContinuation_v3('PredictorMode','secant',...)` uses a supplied
initial direction and then accepted point-to-point chords. It enforces the
same scaled hyperplane, locality and shared admission. The predictor reports
`use_for_predictor=true` and `reliable=false`, with no classical derivative
or Floquet certificate; `tangentRestartData` refuses it as derivative
evidence. The analytic fold conformance test verifies this distinction.

## Continuation context contract

Event callbacks are pure. Arming changes are committed after an ODE solve returns. A physical/section batch is anchored only by a physical or stop root at the actual earliest solver time. Auxiliary interior-entry roots cannot anchor physical batches. Only machine-coincident auxiliary roots acquire ownership at that accepted instant; physical simultaneity tests retain their configured value, time and transversality rules.

Independent fresh calls retain their original initialization and zero-surface protection. Continuation history is explicit. A simulator caller that continues through a stopping-section boundary may use the optional third output and final context input:

```matlab
[part1, result1, context] = simulator.simulate( ...
    system, x0, q0, p, [t0, tf], struct('StopCondition', stop1));
assert(result1.success && result1.stop_occurred && ...
    result1.final_time < tf && ~isempty(context));
[part2, result2] = simulator.simulate( ...
    system, result1.final_state, result1.final_mode, p, ...
    [result1.final_time, tf], struct('StopCondition', stop2), context);
```

The explicit handoff retains physical guard ownership at the identical system, parameter, time, state and mode. It initializes the newly supplied stop namespace independently. `PoincareMap_v3` performs this handoff locally through all three section phases and rejected return candidates, and starts with fresh context on each new `evaluate` call.

Direct detector users receive the opaque context as the third `integrate` output. After an actual model-owned reset, call `prepareRestart` with the actual processed guard/stop IDs, then pass the ready context as the optional final `integrate` input. `prepareContinuousRestart` is reserved for a proven no-reset continuation with the exact accepted state/mode. Processing any physical guard, including a numerically identity reset, requires the strict reset path.

For unaffected channels across physical resets, stable IDs alone do not prove identical guard geometry. A descriptor can declare its complete state dependencies in `metadata.restart_arming`:

```matlab
descriptor.metadata.restart_arming = struct( ...
    'schema', 'state-parameter-guard-geometry-v1', ...
    'definition', 'my-stable-guard-definition-v1', ...
    'state_dependencies', [3, 5, 7], ...
    'mode_independent', true);
```

The declaration is a model contract: the state dependency set must be complete, and changing its surface requires changing its definition. The complete parameter vector is bound separately. Native quadruped guards declare their position dependencies; the built-in apex section declares `dy` only while its exact built-in value function remains installed. An overridden value function conservatively depends on the full state.

The detector diagnoses an ambiguous persistent armed channel near or across a reset-affected surface rather than inventing a crossing. Consumed guards and newly activated opposite guards remain protected until the required interior excursion. A pure section stop with no processed physical guard can carry physical history without a reset-geometry declaration.

Contexts bind the exact normalized eleven-field `EventDetector.Options` structure. A changed detector configuration is rejected. Per-call nested `ODEOptions` remain explicit separate integration inputs and are recorded in segment diagnostics. Do not describe different effective integration profiles as identical merely because they share a context policy.

Contexts contain live collaborators and must remain local, ephemeral values. Never place them in ordinary reports, trajectories, branch MAT files, checkpoints, or a global/object cache. Public restart diagnostics contain only plain IDs, flags and reasons.

## Numerical core conformance

`RunNumericalCoreRegression_v3()` runs and retains compact native MAT/JSON
evidence under `Tests_v3/Evidence`. It exercises seven analytic fold/corank cases,
native `fsolve` failure after finite progress, and the shared deadline/map
recorder. For a short algebraic/context run, use
`RunNumericalCoreRegression_v3([],false)`; this explicitly omits physical
admission and must not replace the full control.

`FoldRefinerRegression_v3()` rejects the corank-two counterexample
`F=(u1^2-mu,u2^2-mu)`, accepts the residual solution-set fold
`F=(u2,mu+u1^2)` with `w'*v=0`, localizes that fold from a perturbed seed,
and refuses a quadratic coefficient whose step refinement has not stabilized.
These are floating-point residual-equation tests. They certify neither a
dynamical multiplier crossing nor a hybrid branching theorem. Hybrid fold
classification additionally requires a common classical derivative and
measured effective integration-profile refinement; merely requesting two
profiles or having a small smallest singular value is insufficient.

The near-corank-two start `[0;1e-5]` additionally exposes why derivative
step agreement at one approximate root is insufficient: its residual is
`1e-10`, yet the apparent noncritical singular value `2e-5` disappears at
the exact root. Rank evidence now includes a conditional empirical
root-localization contribution from transverse Jacobian-curvature and
joint state/parameter Newton probes. The nearby genuine fold
`F=(u1^2-mu,u2^2-1e-10)` at the same state remains classified as a fold.
The sampled curvature is not a validated Lipschitz or root-radius bound.
The additional system `F=(1e-4*(u1^2-mu),mu*u2)` at `(u,mu)=([0;0],1e-5)`
checks localization in the active parameter: state-only probes miss its
corank-two critical point at `mu=0`. Its joint Newton correction is
`delta_mu=-1e-5`, and the numerical fold classification is withheld.

`RootProgressRegression_v3()` uses native `fsolve` and an injected derivative
probe failure. The original seed is 1, the last native accepted iterate is
1.5, and the finite evaluated base at failure is approximately 1.41666667.
The failed probe, best valid residual candidate, accepted iterate and seed
remain separate; fallback validation must not replace the failed base.
Acquisition matrices do not gain final-derivative/Floquet certification.

`NumericalRunContextRegression_v3(true)` exercises normal and failed map
cleanup, an actual ODE deadline interruption, expired-deadline status,
rejection of nested deadline replacement, and the principal B.6505 control.
The physical control uses one shared recorder for 12 completed maps,
including BL marking lookahead and fresh independent replays, with zero
unfinished records. All nine gates pass and full closure is approximately
`1.3910650409343361e-11`. Recursive report inspection and a native MAT
save/load round trip verify that no `NumericalRunContext_v3` handle survives
in the evidence. A deadline is an incomplete invocation, never a physical
endpoint or nonexistence result.

`PeriodicContextOwnershipRegression_v3(true)` additionally exercises service
ownership across its direct option, solver options and delegated map. It
rejects conflicting handles, inherits sole owners, refuses expired owners,
and verifies that a root budget refusal cannot start an unbudgeted failure
trace. A short actual B diagnostic interrupts continuous integration through
the shared deadline, restores the user's prior `OutputFcn` in reported
settings, and passes recursive context-free MAT save/readback checks. These
diagnostic checks do not constitute a new periodic-orbit admission.

## Saved research inventories and PAL recovery

`ReportPKBoundingCampaign_v3(folder,struct('InventoryOnly',true))` reads
closed native ledgers and validates metadata JSON without writing GUI
datasets or performing new maps. The retained
`Evidence/ReporterHarvestRegression_20261106.mat` covers saved qualification,
opposite-side, matched-PK, conditional directional and native physical-block
spectrum schemas. This is a selected-ledger inventory, not the final campaign
export or an attachment/coverage certificate. Complex diagnostic values keep
both components and array dimensions in JSON; the native MAT sources retain
the original arrays.

`ReportInventoryQueueRegression_v3()` checks that a single `chart-recovery`
job is counted once and that numeric bracket queues remain valid. Its
source-unchanged, zero-map receipt is
`Evidence/ReportInventoryQueueRegression_20261106.mat`.

`Evidence/GrowingPALRecoveryReceipt_20261106.mat` retains the first closed
small-step growing PAL invocation: four independently admitted local BG1
points, 158 map attempts, 150 completed returns and zero unfinished entries.
The last map ended before its 900-second owner; later compact checkpointing
accounts for the longer total elapsed time. These points have no separately
recorded pair of final plain fine replays.

`Evidence/PALResumeMovedLedgerRed_20261106.mat` and
`Evidence/PALResumeMovedLedgerGreen_20261106.mat` preserve the zero-map
orchestration reproducer and repair. A resumed phase uses its own immutable
registered pair, admitted prefix, scale and last step. An advanced sibling
ledger is logged as observed provenance and does not substitute new seeds.
All numerical-core hashes must remain unchanged across that repair.
`Evidence/GrowingPALResumeReceipt_20261106.mat` and its JSON counterpart
retain the subsequently executed, closed 600-second successor and its
additional admitted local point. Final plain fine replays remain separate.

### Closed research publication intake

`ReportInventoryQueueRegression_v3` checks literal execution-queue categories without fabricated orbit admissions. `ReportClosedSchemasRegression_v3` passed on 33 actual saved artifact records, including the two qualified native observable levels, three BG margin samples, two BE margin samples, five BE PAL nodes and the stored physical-spectrum/bracket schemas. Historical-family covered levels remain zero.

`ReportFinalIntakeRegression_v3` passed on the final 18-record fixture. It binds both immutable non-checkpoint phase markers by exact SHA, retains the qualified negative small-amplitude recovery, distinguishes the freshly admitted known-root B-frame handoff from independent Newton discovery, and qualifies the BE 1e-8 margin candidate only through its new nine-gate/two-fine receipt with zero new Newton corrections. It checks four actual signed energy samples per side without imposing energy symmetry or a common intercept. All three report tests execute zero maps and write no GUI export. Receipts are `Evidence/ReportInventoryQueueRegression_20261106.mat`, `Evidence/ReportClosedSchemasRegression_20261106.mat` and `Evidence/ReportFinalIntakeRegression_20261106.mat`.

`SwingGuardFeatureAudit_v3` was independently checked on native saved-cycle data and an expired owner, with no integrations/maps or retained context handle. Whole-cycle BG/BE feature audits and the reversing-trajectory hypothesis audit retain empirical interpolation uncertainty, paired phase pockets and actual atomic-cohort event-side comparisons. Their numerical agreement is not an endpoint or global reversibility proof. The authoritative reversing readback is `../Audits_v3/Bounding_Reversing_20261106/reversing_hypothesis_v3.mat`; earlier versions remain development evidence with archived source.
