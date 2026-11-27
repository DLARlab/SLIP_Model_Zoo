# Shared periodic-solution correction contract

Audit revision: 2026-11-06. This document specifies the service contract and
separates it from historical execution evidence. Source-epoch tests and
removed launchers cited below are historical references; only retained live
tests actually executed in the current campaign provide a current test
result. The [theorem-assumption ledger](Theorem_Assumption_Ledger_v3.md)
records additional hypotheses needed for mathematical claims.

`[solution, report] = PeriodicSolutionSolver_v3(seed, options)` uses `RootSolver_v3`, the physical mode chart, and `EnergyFamilyResidual_v3`. An empty solution means acceptance was not established. `report.final_candidate` and the numerical exit remain available after failure. The solver does not prescribe legacy contact times.

## Model and relative periodicity

The continuous state is `z=(x,vx,y,vy,phi,dphi,alpha_BL,dalpha_BL,alpha_BR,dalpha_BR,alpha_FL,dalpha_FL,alpha_FR,dalpha_FR)`, with contact mode `q=(BL,BR,FL,FR)`. The ten parameters are `[k_l_b,k_l_f,k_s_b,k_s_f,l_l_b,l_l_f,rsla_b,rsla_f,j_pitch,l_com]`. Gravity and body mass are nondimensionalized to one. `ContinuousDynamics_v3`, `GuardFunctions_v3`, `ResetMap_v3`, and `ModeTransition_v3` are the implemented model specification; source conversion does not alter these laws.

For hip offset `s_i`, absolute leg angle `theta_i=phi+alpha_i`, hip height `h_i=y+s_i sin(phi)`, and stance length `L_i=h_i/cos(theta_i)`, stance force is `k_i(l_i-L_i)(-sin(theta_i),cos(theta_i))`. Body acceleration is the summed force minus gravity; pitch torque is `sum s_i k_i(l_i-L_i) cos(alpha_i)`. Swing angular acceleration is the existing infinitesimal-leg Lagrangian expression in `ContinuousDynamics_v3.swingLegAcceleration`, including torso acceleration and torsional restoring force. It is not replaced by a separately prescribed contact oscillator.

Each stance leg has reconstructed anchor `a_i=x+s_i cos(phi)+h_i tan(theta_i)` and constraint `d(a_i)/dt=0`. Its angular rate is dependent: `dalpha_i=-dphi-[vx-s_i sin(phi)dphi+(vy+s_i cos(phi)dphi)tan(theta_i)]/[h_i sec(theta_i)^2]`. The retraction enforces this expression rather than treating a constrained stance rate as an independent Newton variable. On a regular mode, the manifold dimension is `14-n_stance`; removal of horizontal translation and apex phase gives `d=12-n_stance`. Symmetry restrictions reduce this further through an explicit lift, with matched parameters and modes checked before the synchronized-pronk restriction is admitted.

The guard is `g_i=h_i-l_i cos(theta_i)`. A swing leg enables the downward crossing for touchdown; a stance leg enables the upward crossing for liftoff. The first eligible directed root owns the contact. Body state is continuous; the affected angular rate is projected to zero horizontal foot velocity and the mode flips. Coincident admissible contacts form one physical batch with deterministic leg ordering for internal reset rows and post-reset/right-continuous ownership. Zero-duration intermediate rows remain in the event log but are not physical contact phases. Commuting resets alone do not establish differentiability of the return.

Mechanical energy on the finite-inertia physical manifold is `H=0.5(vx^2+vy^2+j_pitch*dphi^2)+y+sum_stance 0.5*k_i*(l_i-L_i)^2`. Fixed anchors imply `dH/dt=0`; the infinitesimal swing-leg states do not add finite mechanical energy. At contact roots the entering/leaving spring compression is zero and body velocity is unchanged, so this same H is continuous under the reset. `QuadrupedEnergy_v3` exposes the gradient, flow identity residual, and constraint report. Infinite inertia requires a separately justified restriction; this service refuses a generic energy family there.

A relative periodic solution obeys `Phi_T(z0,q0)=T_Delta(z0,q0)`: every continuous component except x closes, the discrete mode closes, and the translated reconstructed stance anchors close because their formula changes by exactly Delta when x changes by Delta and the other coordinates close. The full physical event history and event-side ownership are retained. No leg relabeling is permitted by the acceptance test. The ideal physical model has no added memory; the implemented finite-tolerance detector does carry explicit per-channel arming/reentry context through resets and sections. State/mode closure suffices for that context only on a verified regular section with every enabled guard farther than ArmingTolerance inside its proper domain, so its future-relevant flags are canonically armed. Near a protected surface, memory closure requires an additional demonstration. Fresh-start determinism does not prove arbitrary restart-memory closure. Live contexts remain ephemeral and are never serialized in evidence or checkpoints.

The swing equation's finite `k_s/l0^2` term is compatible with vanishing leg
energy only under an explicit scaling: `m_leg=epsilon*m` and physical
`K_s=epsilon*m*k_s`. Dividing the angular Euler--Lagrange equation by the
vanishing leg mass before taking its limit yields the implemented equation;
the unscaled limiting body energy contains no finite swing spring energy.
The [theory derivation](Periodic_Orbit_and_Bifurcation_Theory_v3.md) gives
the hip-acceleration and torsional terms. This defines the existing model,
not a parameter homotopy or permission to alter the principal vector.

## Section selection before closure

The principal section uses `vy=0`, downward orientation, and the BL mark implemented by `BLMarkedApexReturnPolicy_v3`. The initial apex must be the last downward apex strictly before the next BL touchdown: a lookahead to the next apex must contain that BL touchdown strictly between the two apices. Return after the declared number of BL touchdown occurrences to an apex whose next BL touchdown has the same strict mark and whose right-continuous mode closes. The policy counts BL events, handles intervening apices, and selects the occurrence before inspecting continuous closure. A BL touchdown coincident with the apex is outside this strict-before chart; it is not silently phase relabeled. The report stores initial/return marks, separating margins, return multiplicity, and event signatures.

Saved event-cycle orbits retain their explicitly selected event-cycle policy when supplied as orbit seeds. New state structs default to the BL-marked policy. Changing from an event-cycle section to the marked section is an explicit seed/rephase operation in the research catalog, not implicit selection by smallest residual. Event-cycle occurrence greater than one requires an explicit policy object; the BL policy directly supports a positive integer `occurrence`. The report preserves the literal `seed.return_policy` and separately records the constructed correction map's actual configured policy object in `correction_return_policy`, including delegated maps.

## Equations and rank

Let u denote independent physical section coordinates and P their declared return. In the full family chart choose energy pivot j at which `abs(dH/du_j)>=EnergyGradientTolerance`. The fixed-energy residual is `F(u,E)=[(P(u)-u)_{i!=j}; H(u)-E]`. It has d equations for d unknowns. If the local return preserves H, both points lie in the same regular chart, the pivot remains nonzero on their connecting neighborhood, and the other d-1 closure coordinates vanish, the conservation equation locally determines the omitted coordinate. This is a local rank argument, not an unconditional guarantee from a small reduced norm. Every physical closure component, including the omitted coordinate and all reconstructed stance rates, is verified after correction. A pivot losing regularity produces an explicit chart-boundary failure; a new chart must be constructed instead of silently changing equations mid-correction.

`FamilyConstraint='arclength'`, `'amplitude'`, or `'fixed-observable'` adds E as an unknown and appends `normal'*(w-reference)-target=0`, where `w=(u,E)`. Thus d+1 unknowns have d+1 equations. Pseudo-arclength uses a declared tangent/normal and reference; signed switching uses a declared projection normal with a zero energy component and signed target. A constrained correction is not by itself evidence of daughter ancestry. Orthogonality or sphere formulations requiring additional equations must introduce corresponding independent unknowns/rank reductions; this service deliberately rejects an extra constraint on fixed-energy d-unknown systems. It does not unconstrained-correct then post-check a requested distance.

The existing GUI second-seed sphere uses `SphereFamilyResidual_v3`: eliminate energy as `E=H(u)`, retain the d-1 independent closure equations, and append `norm((u-u_origin)./scale)-radius=0`. This gives d equations for d unknowns, with the sphere inside the nonlinear corrector. `FixedParameterContinuation_v3.secondSeed` delegates this residual to the same public service, including fresh replay and primitive-period acceptance. Its original radius/distance/scale report fields remain available to the GUI; a post-hoc distance check does not replace the sphere equation.

`ActiveCoordinateIndices` selects independent **full-state indices** in the symmetry chart, including its energy pivot. Frozen coordinates retain the seed values. Matching independent closure equations plus energy are solved; all frozen physical closure components remain mandatory acceptance conditions. Such a coordinate restriction is a numerical formulation unless an invariant-subspace argument is separately established. `ResidualScale` divides the equations; `CoordinateScale` scales the nonlinear unknowns. Both physical and scaled residuals are reported.

## Evaluation, numerical exit, and acceptance

Finite, physically admissible nonperiodic trial states return their nonzero objective. Guard, integration, chart, section, and discrete-mode failures remain invalid objective evaluations. Continuous periodicity is not a prerequisite for Newton or derivative evaluation.

`RootSolver_v3` now preserves `primaryConverged`, `primaryMessage`, `primaryErrorIdentifier`, `primaryExitflag`, iterations, invalid trials, map counts, and finite-difference column diagnostics separately from `finalizationMessage` and `finalizationErrorIdentifier`. It constructs an orbit only after numerical convergence and its full-closure check. An unconverged solve therefore retains its primary reason rather than throwing a secondary `EnergyFamilyResidual_v3:FullClosure` exception as if that explained the numerical failure.

Version 3-2 adds distinct failure statuses and actual evaluated/accepted iterate journals, with separate last accepted, last finite evaluated, and original-seed fallback diagnostics. Touchdown observations identify an outward post-reset radial rate at the contact while preserving the original failure stage and physical laws. See [Root and touchdown diagnostics](Root_and_Touchdown_Diagnostics_v3.md) for fields and runnable controls.

The shared service registers reduced acceptance at most `min(FullClosureTolerance,EnergyTolerance)/100` (default 1e-10), with a still tighter Newton function threshold. This prevents the old default 1e-7 initial-residual shortcut from accepting a candidate that fails the fixed 1e-8 full closure gate. A candidate failing full closure is explicitly unsuccessful; no threshold is loosened to admit it. `MaxWallSeconds` prevents new map evaluations after the correction budget expires and preserves the last candidate; the evaluation cap includes derivative samples. The correction-local wall limit remains cooperative between objective calls. With a shared NumericalRunContext, its own deadline is additionally checked inside native ODE flow callbacks and the bounded interior-guard probe/reintegration path; this does not turn the local root timer into a separate hard operating-system deadline. Topology-compatible Broyden updates reuse a finite Jacobian, with a fresh derivative every five accepted steps by default. A measured correction that exhausted 180 seconds after four accepted steps was retried with this reuse and a registered 240-second slice, reaching full acceptance in eleven accepted steps; the saved failed trial remains evidence.

The root cache is local to one immutable residual/map, parameter and mode. Context-dependent evaluations bypass it, including overridden derivative integration settings. Acceptance constructs a **new** simulator and map with independently tighter top-level RelTol, AbsTol, event value/time tolerances and maximum step. It performs two fresh returns and records their difference to check deterministic ownership. Neither is a cached objective.

An optional `NumericalRunContext_v3` is resolved from `RunContext`,
`SolverOptions.RunContext`, and a delegated `Residual.Map.RunContext` before
any physical map. Nonempty slots must contain the same handle; conflicting
owners are rejected without replacing the installed map owner. A context
provided in only one slot is inherited by setup, correction, independent
replay and failure diagnostics. Its clock is never reset. Reports retain
plain source-slot metadata and snapshots, with the live handles omitted.
Resource refusals skip supplemental failure propagation. A legitimate
`SourceTrialTrace_v3` uses the same owner in its ODE output hook and sample
audit, reports incomplete diagnostics when interrupted, and records the
original user output hook rather than the temporary deadline wrapper.

### BG/BE campaign formulation and stored branches

The November BG/BE campaigns use the public fixed-parameter and
pseudo-arclength services with independent PeriodicSolutionSolver admission.
Their bilateral flight chart has eight raw physical section coordinates.
A fixed-energy correction solves those eight coordinates at a known energy.
An arclength, amplitude or other independent selector frees energy and gives
nine coupled unknowns and equations. Autonomous guard detection supplies contact and return
times as outputs. Those times are not imported from the v2 schedule or added
as prescribed event-time unknowns. The executed solver algorithm and Broyden/
finite-difference settings are recorded per invocation; the campaign's
historical `Algorithm='newton'` setting is distinct from the explicit
`root-newton` algorithm described below and from selecting MATLAB `fsolve`.
The current strict-model round explicitly registers `root-newton` in both
the seed and corrector profiles; the public preparation regression checks
that the actual algorithm agrees with that configuration.

An at-most-one-iteration qualification is a literal-source replay only when
the returned full state, mode and physical parameters remain exactly equal
to the input. A changed admitted state is a corrected candidate, even when
the change is small. Preserve its actual Root progress and qualify that state
separately. Neither operation requalifies an old ordinary edge. Continuation increments solve their
declared hyperplane/locality problem and earn adjacency separately. Every
accepted physical result remains recorded even if an additional gait, phase,
word or saved-feature check prevents credit for the requested BG1/BE1 label.
Two-flight outcomes use their actual count for independent fine replay; that
count alone does not end the historical-family search.

The directly stored P1 BG1/BE1 files are partial sampled graphs. Their
ordered components and earned edges support only the stored local paths;
disconnected components are not joined by file order. The master graph also
retains other actual posture labels and separate typed attachment evidence.
Thin native storage requires fresh trajectory replay for propagation and
does not certify a continuous mathematical branch or the full legacy range.

The measured primitive flight count and the BL touchdown multiplicity are
separate. `ContinuePeriodicBranch_v3` currently requires its recorded BL1
policy; `AllowedFlightCounts=[1 2]` changes the permitted measured count,
without changing that policy. BL2 predictors can instead use the generic
public pseudo-arclength service with their complete recorded BL2 policy and
the same independent PSS admission. No period halving or leg permutation is
implied.

### Reading the energy coordinate from saved evidence

| Formulation | Solved coordinates | Energy authority |
|---|---|---|
| Built-in fixed-energy bilateral correction | `u8` | The known scalar `options.Energy`. |
| Generic PAL fixed-energy initializer | `u8` | The actual source point's known `p(11)`; delegated reports can have an empty `options.Energy`. |
| Augmented bilateral PAL or amplitude corrector | `[u8; E]` | The literal solved coordinate 9, bound to the actual residual and report. |
| Flight-stationarity corrector | `[u8; E; tCritical]` | Solved coordinate 9; parameter 11 is the clearance target. |

`family_conditions.requested_energy` records all target declarations and their
origins. It can contain two equal entries for one known target. It is not an
unknown vector and must not be appended as a scalar coordinate. Check the
declared scalar authority against every recorded target. Retain solved E
separately from derived `H(raw_state)`; their numerical agreement is a check,
not permission to replace one with the other.

Some retained Root journal formats derive `energy_is_free` only from the
outer wrapper's `Augmented` property. An outer wrapper can add no unknown
while its inner constrained residual already owns solved E. In that format,
a literal `false` does not override the actual nine-coordinate equations,
`final_coordinates`, inner residual or recorded `free_energy`. Keep old
flags unchanged and state their scope. The v2 timing coordinate `E(9)=tAPEX`
is a different quantity; its per-call input role and outer-solve role must
also be distinguished.

### Direct Newton equation solving

Set `SolverOptions.Algorithm='root-newton'` for direct root solving. This mode requires a finite real square system, even if generic `RequireSquare=false`. It solves `J*step=-F` directly. It never dispatches to fsolve, the historical `newton` LM implementation, least-squares regularization, a pseudoinverse, or gradient-optimality acceptance. Historical modes remain available for compatibility; the current C1 research task explicitly selects `root-newton`.

The full finite, physically valid Newton trial is accepted even when its residual increases. Only an invalid or nonfinite trial opens the fixed fractions `1/2,...,1/2^11`; the first valid trial is used without comparing objective values. Convergence requires the residual infinity norm to meet `min(FunctionTolerance,ResidualAcceptanceTolerance)`, including the initial shortcut. A representable tiny step may therefore solve a root. A tiny evaluated trial whose residual remains outside tolerance returns stagnation failure. `RootNewtonMinimumRcond` defaults to `1e-14`; a Jacobian failing that numerical condition guard, or its direct linear backward-error check, is refused. Such refusal is not a proof that the mathematical Jacobian is singular or that another root does not exist.

`output.iterationDiagnostics` retains actual trial fractions, validity, residual observations, conditioning, linear backward error, and Jacobian refresh reasons. Existing topology-triggered refreshes and optional root-secant Broyden updates remain active. A finite acquisition Jacobian does not become a derivative certificate. All ordinary PSS physical closure, energy, primitive, independent-replay and other admission gates remain unchanged.

The historical `Root_Only_Native_Validation_20261024.json` reported 21
passed cases on its separately recorded source epoch. Those two old JSON
locators are absent after retention cleanup; they are not current test
artifacts. The reported coverage included a coupled root, valid residual
growth, domain-only halving, nonsquare/complex refusal, singular and
stationary nonroots, tiny exact roots, stagnation, topology refresh, invalid
options and callback-error propagation. Consult the
[retained-evidence inventory](../Audits_v3/Scientific_Evidence/README.md)
and current live tests for reproducible checks. Historical algebraic controls
do not establish a periodic orbit or gait bifurcation.

`SolverOptions.ReuseJacobian=true` with `InitialJacobian` now uses a finite matrix of the correct equation/unknown dimensions on the first Newton iteration. Previously the refresh test at zero accepted iterations always rebuilt it immediately. Caller provenance must establish matching physical parameters, mode, chart, equations, energy/constraint and scaling; dimensional checks alone do not establish that compatibility. Later refreshes, including the default five accepted-update interval, non-Broyden operation and invalidation after changed raw topology, remain active. `report.solver.output.initialJacobianUsed` records actual use; an already closed initial state does not count as using a derivative.

Default acceptance requires full non-gauge closure <=1e-8, energy variation <=1e-8, physical stance constraints <=1e-8, constraint residual <=1e-8, discrete closure, model-owned compression/nonpenetration inequalities, and no multiple cover detected within the declared bound. The exact correction policy and its BL occurrence are preserved when constructing the new replay map; orbit names alone do not reconstruct policy configuration. Positive-duration flight counts are reported separately from section-return multiplicity. `PrimitiveCycleCheck_v3` compares full state/contact histories without leg permutations for integer covers through MaxCover=8 and exposes inconclusive cover witnesses. In addition, every proper event-located apex of the fresh return is checked for full state/mode recurrence; a close witness is independently replayed with its declared apex occurrence. A shorter closed return rejects a repeated cycle even if uniform interpolation misses the cover. This is numerical primitive-period evidence within the declared return chart and bound, not proof of global primitivity. Failure produces an empty accepted solution with its candidate, residuals, partial trace where available, primary/finalization/replay failures, chart, event signatures and effective settings.

Residual evaluation metadata declares `energy_is_free` as a scalar logical, or `[]` when unknown. Root journals copy this declaration rather than infer it from an outer wrapper's `Augmented` property or from parameter index11. Invalid evaluations that throw before returning metadata remain unknown. A finite `free_energy` column alone does not establish a free unknown: fixed-energy residuals may also report their known energy as `augmented_energy`. Historical journal flags remain literal.

`energy_parameter_index` declares the residual's input parameter carrying known energy, or `[]` when energy is owned internally or eliminated. `EnergyFamilyResidual_v3` declares known energy at11; a fixed `ConstrainedEnergyResidual_v3` preserves that declaration, while its augmented form owns E. Flight-guard, speed, twisted and opposed families own their energy coordinate; sphere correction eliminates E as H(u). A continuation wrapper marks E free and records its actual unpacked value only when it frees the declared energy parameter. It preserves an already-owned inner E and clears the parameter declaration after capturing its own reference parameters. Nonphysical clearance at11 is never reinterpreted as energy. These fields affect diagnostics only; residuals, requested-energy origins and admission gates are unchanged.

## Interior flight-guard continuation

`FlightGuardConstrainedEnergyResidual_v3` composes the existing physical
energy family and native autonomous map with an interior stationary-guard
selector. For `d` section coordinates, its unknowns are
`[u; energy; tCritical]`; the parameters are the unchanged physical ten-entry
vector followed by a nonphysical clearance target. Its `d+2` rows are the
original `d` energy-family rows, `g(tCritical)-clearance`, and
`Dg F(tCritical)`. Energy and critical time remain coupled solve variables;
touchdown/liftoff times remain outputs of native first-root execution.

The additional short flow inherits the same invocation context.
`FlightSelection='last-post-event'` preserves the default final positive
post-event flight, with its actual entry state and optional entry-event
identity. The explicit `FlightSelection='initial-all-swing'` chart starts at
the literal native section state and uses the first actual touchdown as its
upper bound. It requires an all-swing initial mode and an empty
`ExpectedEntryGuardID`; a section is not a fabricated physical event. Critical
time remains measured from the section. No modulo-period substitution,
rephasing, contact suppression or prescribed touchdown is used.
Stationarity alone does not establish a minimum;
`FlightGuardStationaryAudit_v3` can independently classify detected extrema
and keep ordinary endpoint guard zeros separate. Its finite derivative scan
does not certify that every stationary point was found.

Positive-clearance points use the existing PSS contract, including its
unscaled equations and all nine gates; the wrapper supplies its solved
energy explicitly so parameter 11 is never treated as physical or as that
energy. The ordinary parameter-continuation module can vary clearance at
index 11. A zero-clearance result deliberately refuses `createOrbit` and
remains an unadmitted boundary diagnostic. Neither stationarity nor such a
diagnostic establishes a physical branch endpoint. An EventCycle acquisition
requires separately recorded BL-marked qualification for that chart's credit;
an invertible phase transport is not assumed.

## MATLAB interface

Minimal seed fields are `state` (14), `mode` (4), `parameter` (10), `return_policy` (policy object or supported name), `occurrence`, and `provenance`. A `HybridOrbit_v3` or converted struct using `initial_state`, `initial_mode`, and `physical_parameter` is accepted. The parameter vector remains ten dimensional in every returned orbit; `[physical_parameter;energy]` is internal to family correction.

Options include `Symmetry` (`none`, `left-right`, `pronk`), `Energy`, `FamilyConstraint`, `Constraint`, `ActiveCoordinateIndices`, `ResidualScale`, `CoordinateScale`, `Integration`, `ReplayIntegration`, `SolverOptions`, `Acceptance`, `MaxWallSeconds`, and return limits. Existing square continuation residuals delegate through `Residual`, `Coordinates`, and `AugmentedParameter`; they must expose `Map`, `fullState`, `evaluateWithInfo`, and `createOrbit`. The service derives fresh acceptance replay from the resulting ten-parameter candidate orbit.

The experimental `TwistedReturnFamilyResidual_v3` and `OpposedSpreadFamilyResidual_v3` use this existing delegation seam: actual BL1 twisted equations drive correction, but exposed `Map`, orbit finalization and independent shared acceptance use actual physical BL2 returns. The front-only experiment remains unaccepted; the separately registered exact paired restriction passed predictor admission and meaningful nonlinear correction. Their rank, symmetry/marking scope, source epochs, classification limitations and raw evidence are documented in `Twisted_Return_Corrector_v3.md` and `Opposed_Spread_Corrector_v3.md`.

Historical focused outputs were stored in `Research_v3/next_round/solver/`.
The former `RunPeriodicSolverValidation_v3`/`ValidateMarkedOccurrence_v3`
campaign covered known PIP/PK replay, meaningful perturbation, fixed-energy
and augmented correction, invalid imported seeds, reduced/full gaps and
repeated covers. Its reported occurrence-two PIP closure was approximately
6.12e-11 and admission rejected the multiple cover. The corresponding
launcher/exporter names are historical; cleanup did not retain that complete
rerun workspace. Consult the retained Scientific_Evidence inventory and the
current `Tests_v3` suite instead of treating these removed commands as live.
Current-engine controls and hashes must be executed and recorded afresh.

Numerical point validity, a recovered rejection, scientific coverage,
terminal boundary and interrupted execution are distinct outcomes. The
nine shared gates establish numerical admission of an individual orbit;
they do not establish adjacency, attachment, a bifurcation or target-range
completion. A continuation hyperplane must include a scaled locality check;
a sphere must satisfy its actual sphere equation. Event-word or pivot
failure requires a changed admissible chart and fresh derivative provenance,
rather than retaining an inapplicable derivative certificate. In particular,
`EventOrderChartJacobian_v3` has a restricted flight-to-flight contact-cohort
contract; leaving it is not evidence that the physical component ends.

The 7 November 2026 public-PAL regression additionally checks the boundary
between the corrector wrapper and this service. The wrapper's supplied
locality was previously discarded by an argument-count guard (`nargin<9`
in an eight-input method). The repaired guard is `nargin<8`. Per-trial
domain restriction and the final accepted-point adjacency check are separate
requirements: the latter does not prove that the former ran. Existing
qualified campaign PAL points retain their recorded final adjacency and
physical admission evidence; their old trial-locality provenance is not
retroactively upgraded.

[PublicPALLocalityForwardingRegression_v3](Retained_Evidence_v3.md#f38)
exercises the actual public PAL route. It observes the nonempty forwarded
frame and verifies that an out-of-frame probe is refused before entering
any physical map. The known B source separately passes fresh shared
admission and both plain fine returns; the deliberately invalid test matrix
is never a derivative certificate or a newly admitted candidate. The
[native result](Retained_Evidence_v3.md#f39)
and its exact executed source archives retain the 24 completed map entries.
